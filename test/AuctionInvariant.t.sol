// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13 <0.9.0;

import {Test} from "forge-std/Test.sol";
import {AuctionContract} from "../src/Auction.sol";
import {AuctionHandler} from "./AuctionHandler.t.sol";

contract AuctionInvariantTest is Test {
    AuctionContract public auction;
    AuctionHandler public handler;

    address public alice;
    address public bob;
    address public charlie;

    function setUp() public {
        alice = makeAddr("alice");
        bob = makeAddr("bob");
        charlie = makeAddr("charlie");

        auction = new AuctionContract();

        handler = new AuctionHandler(auction, alice, bob, charlie);

        targetContract(address(handler));
    }

    function invariant_ContractBalanceMatchesOutstandingFunds() public view {
        AuctionContract.Auction memory info = auction.getAuctionInfo(1);

        uint256 expectedBalance =
            info.highestBid + auction.getPendingReturn(1, bob) + auction.getPendingReturn(1, charlie);

        assertEq(address(auction).balance, expectedBalance);
    }

    function invariant_HighestBidderMatchesHighestBid() public view {
        AuctionContract.Auction memory info = auction.getAuctionInfo(1);

        if (info.highestBid == 0 && !info.finalized) {
            assertEq(info.highestBidder, address(0));
        }

        if (info.highestBid > 0) {
            assertTrue(info.highestBidder != address(0));
        }
    }

    function invariant_AuctionExists() public view {
        AuctionContract.Auction memory info = auction.getAuctionInfo(1);

        assertTrue(info.exists);
    }
}
