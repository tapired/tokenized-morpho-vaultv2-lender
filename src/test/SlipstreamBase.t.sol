// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC4626} from "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {MorphoVaultV2Lender} from "../Strategy.sol";
import {StrategyFactory} from "../StrategyFactory.sol";
import {IStrategyInterface} from "../interfaces/IStrategyInterface.sol";

contract SlipstreamTestVault is ERC4626 {
    constructor(address asset_) ERC20("Test Vault", "tvUSDC") ERC4626(IERC20(asset_)) {}
}

/// @dev Runs against Base block 67,709,465. BASE_RPC_URL overrides the public RPC.
contract SlipstreamBaseTest is Test {
    address constant VVV = 0xacfE6019Ed1A7Dc6f7B508C02d1b04ec88cC21bf;
    address constant USDC = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address constant ROUTER = 0x9Ee35Bf1bd69a03c6F0393582030fCe8Bb93D418;

    MorphoVaultV2Lender strategy;

    function setUp() public {
        string memory rpc = vm.envOr("BASE_RPC_URL", string("https://mainnet.base.org"));
        vm.createSelectFork(rpc, 67_709_465);
        SlipstreamTestVault vault = new SlipstreamTestVault(USDC);
        StrategyFactory factory = new StrategyFactory(address(this), address(this), address(this), address(this));
        strategy = MorphoVaultV2Lender(factory.newStrategy(USDC, "Base USDC Strategy", address(vault), ROUTER));
        IStrategyInterface(address(strategy)).acceptManagement();
        strategy.setTickSpacing(VVV, USDC, 50);
    }

    function testManualSaleOnBase() public {
        deal(VVV, address(strategy), 1e18);
        strategy.manualSellRewards(VVV, 1e18, 1);

        assertEq(ERC20(VVV).balanceOf(address(strategy)), 0);
        assertGt(ERC20(USDC).balanceOf(address(strategy)), 0);
    }

    function testManualSaleEnforcesMinOut() public {
        deal(VVV, address(strategy), 1e18);
        vm.expectRevert();
        strategy.manualSellRewards(VVV, 1e18, type(uint256).max);
        assertEq(ERC20(VVV).balanceOf(address(strategy)), 1e18);
    }

    function testAutomaticSaleSkipsUntilFloorConfigured() public {
        strategy.addRewardToken(VVV);
        deal(VVV, address(strategy), 1e18);
        strategy.setDoHealthCheck(false);
        IStrategyInterface(address(strategy)).report();

        assertEq(ERC20(VVV).balanceOf(address(strategy)), 1e18);
        assertEq(ERC20(USDC).balanceOf(address(strategy)), 0);
    }

    function testAutomaticSaleOnBase() public {
        strategy.addRewardToken(VVV);
        strategy.setMinAssetOutPer1e18Reward(VVV, 1);
        deal(VVV, address(strategy), 1e18);
        strategy.setDoHealthCheck(false);
        IStrategyInterface(address(strategy)).report();

        assertEq(ERC20(VVV).balanceOf(address(strategy)), 0);
        assertGt(ERC20(USDC).balanceOf(address(strategy)), 0);
    }

    function testAutomaticSaleEnforcesFloor() public {
        strategy.addRewardToken(VVV);
        strategy.setMinAssetOutPer1e18Reward(VVV, 1e12); // 1 million USDC per VVV
        deal(VVV, address(strategy), 1e18);
        strategy.setDoHealthCheck(false);

        vm.expectRevert();
        IStrategyInterface(address(strategy)).report();

        assertEq(ERC20(VVV).balanceOf(address(strategy)), 1e18);
        assertEq(ERC20(USDC).balanceOf(address(strategy)), 0);
    }
}
