// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {NanopayCoordinator} from "../src/NanopayCoordinator.sol";

contract DeployNanopayCoordinator is Script {
    function run() external {
        // Read from environment
        address paymentToken = vm.envAddress("PAYMENT_TOKEN");
        address owner = vm.envOr("OWNER_ADDRESS", msg.sender);

        uint256 deployerKey = vm.envUint("PRIVATE_KEY");

        console.log("Deploying NanopayCoordinator...");
        console.log("  Payment token :", paymentToken);
        console.log("  Owner         :", owner);

        vm.startBroadcast(deployerKey);
        NanopayCoordinator coordinator = new NanopayCoordinator(paymentToken, owner);
        vm.stopBroadcast();

        console.log("Deployed at:", address(coordinator));
    }
}
