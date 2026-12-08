// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.18;

import {Script, console2} from "forge-std/Script.sol";

import {StrategyFactory} from "../src/StrategyFactory.sol";

contract Deploy is Script {
    address public constant DEFAULT_ROUTER =
        0x9Ee35Bf1bd69a03c6F0393582030fCe8Bb93D418;

    function run() external returns (StrategyFactory factory) {
        require(block.chainid == 8453, "Base only");
        uint256 privateKey = vm.envUint("PRIVATE_KEY_DEPLOYER");
        address management = vm.envAddress("MANAGEMENT");
        address performanceFeeRecipient = vm.envAddress(
            "PERFORMANCE_FEE_RECIPIENT"
        );
        address keeper = vm.envAddress("KEEPER");
        address emergencyAdmin = vm.envAddress("EMERGENCY_ADMIN");
        require(
            management != address(0) &&
                performanceFeeRecipient != address(0) &&
                keeper != address(0) &&
                emergencyAdmin != address(0),
            "zero role"
        );

        vm.startBroadcast(privateKey);

        factory = new StrategyFactory(
            management,
            performanceFeeRecipient,
            keeper,
            emergencyAdmin
        );
        console2.log("factory", address(factory));
        console2.log("default router", DEFAULT_ROUTER);

        vm.stopBroadcast();
    }
}
