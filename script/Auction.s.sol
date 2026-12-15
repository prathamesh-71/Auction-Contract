// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13 <0.9.0;

import {Script} from "forge-std/Script.sol";
import {AuctionContract} from "../src/Auction.sol";

contract AuctionContractScript is Script {
    function run() external returns (AuctionContract auction) {
        vm.startBroadcast();

        auction = new AuctionContract();

        vm.stopBroadcast();
    }
}
