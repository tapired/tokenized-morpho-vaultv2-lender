// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {MorphoVaultV2Lender} from "../Strategy.sol";
import {StrategyFactory} from "../StrategyFactory.sol";
import {IStrategyInterface} from "../interfaces/IStrategyInterface.sol";

contract RealMorphoVaultBaseTest is Test {
    address constant USDC = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address constant VVV = 0xacfE6019Ed1A7Dc6f7B508C02d1b04ec88cC21bf;
    address constant MORPHO_VAULT = 0xcC4e96a59599A121014CB3351eaAc44020ACeD29;
    address constant ROUTER = 0x9Ee35Bf1bd69a03c6F0393582030fCe8Bb93D418;
    address constant USER = address(0xB0B);

    MorphoVaultV2Lender strategy;
    IStrategyInterface tokenizedStrategy;

    function setUp() public {
        string memory rpc = vm.envOr("BASE_RPC_URL", string("https://mainnet.base.org"));
        vm.createSelectFork(rpc, 67_709_465);

        StrategyFactory factory = new StrategyFactory(address(this), address(this), address(this), address(this));
        strategy = MorphoVaultV2Lender(factory.newStrategy(USDC, "Re7 Venice USDC Lender", MORPHO_VAULT, ROUTER));
        tokenizedStrategy = IStrategyInterface(address(strategy));
        tokenizedStrategy.acceptManagement();
        tokenizedStrategy.setOpen(true);
        tokenizedStrategy.setTickSpacing(VVV, USDC, 50);
    }

    function testDeploysAgainstRealVault() public view {
        assertEq(ERC20(MORPHO_VAULT).balanceOf(address(strategy)), 0);
        assertEq(address(strategy.vault()), MORPHO_VAULT);
        assertEq(tokenizedStrategy.asset(), USDC);
        assertEq(tokenizedStrategy.router(), ROUTER);
        assertEq(tokenizedStrategy.tickSpacing(VVV, USDC), 50);
    }

    function testDepositAndPartialWithdrawRealVault() public {
        uint256 amount = 10e6;
        deal(USDC, USER, amount);
        vm.prank(USER);
        ERC20(USDC).approve(address(strategy), amount);

        vm.prank(USER);
        tokenizedStrategy.deposit(amount, USER);

        assertGt(ERC20(MORPHO_VAULT).balanceOf(address(strategy)), 0);
        assertEq(tokenizedStrategy.totalAssets(), amount);

        uint256 withdrawable = tokenizedStrategy.availableWithdrawLimit(USER);
        assertGt(withdrawable, amount / 2);

        vm.prank(USER);
        tokenizedStrategy.withdraw(amount / 2, USER, USER);
        assertEq(ERC20(USDC).balanceOf(USER), amount / 2);
    }

    function testRewardSaleAndReportWithRealVault() public {
        uint256 amount = 100e6;
        deal(USDC, USER, amount);
        vm.prank(USER);
        ERC20(USDC).approve(address(strategy), amount);
        vm.prank(USER);
        tokenizedStrategy.deposit(amount, USER);

        strategy.addRewardToken(VVV);
        strategy.setMinAssetOutPer1e18Reward(VVV, 1);
        deal(VVV, address(strategy), 1e18);
        tokenizedStrategy.report();

        assertEq(ERC20(VVV).balanceOf(address(strategy)), 0);
        assertGt(ERC20(USDC).balanceOf(address(strategy)), 0);
        assertGt(ERC20(MORPHO_VAULT).balanceOf(address(strategy)), 0);
    }
}
