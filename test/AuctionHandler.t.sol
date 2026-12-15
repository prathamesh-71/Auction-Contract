// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13 <0.9.0;

import {Test} from "forge-std/Test.sol";
import {AuctionContract} from "../src/Auction.sol";

contract AuctionHandler is Test {
    AuctionContract public auction;

    address public alice;
    address public bob;
    address public charlie;

    uint256 public auctionId;

    bool public auctionEnded;

    constructor(AuctionContract _auction, address _alice, address _bob, address _charlie) {
        auction = _auction;

        alice = _alice;
        bob = _bob;
        charlie = _charlie;

        vm.deal(alice, 1000 ether);
        vm.deal(bob, 1000 ether);
        vm.deal(charlie, 1000 ether);

        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        auctionId = 1;
    }

    function placeBid(uint256 bidderSeed, uint256 amountSeed) external {
        if (auctionEnded) {
            return;
        }

        address bidder;

        uint256 bidderChoice = bound(bidderSeed, 0, 1);

        if (bidderChoice == 0) {
            bidder = bob;
        } else {
            bidder = charlie;
        }

        AuctionContract.Auction memory info = auction.getAuctionInfo(auctionId);

        uint256 minimumBid;

        if (info.highestBid == 0) {
            minimumBid = info.startingBid;
        } else {
            minimumBid = info.highestBid + 1;
        }

        uint256 bidAmount = bound(amountSeed, minimumBid, 10 ether);

        vm.prank(bidder);

        auction.placeBid{value: bidAmount}(auctionId);
    }

    function advanceTime(uint256 timeSeed) external {
        if (auctionEnded) {
            return;
        }

        uint256 remaining = auction.getAuctionInfo(auctionId).deadline - block.timestamp;

        if (remaining == 0) {
            return;
        }

        uint256 warpAmount = bound(timeSeed, 1, remaining);

        vm.warp(block.timestamp + warpAmount);
    }

    function endAuction() external {
        if (auctionEnded) {
            return;
        }

        AuctionContract.Auction memory info = auction.getAuctionInfo(auctionId);

        if (block.timestamp < info.deadline) {
            return;
        }

        vm.prank(alice);

        auction.endAuction(auctionId);

        auctionEnded = true;
    }

    function claimFunds() external {
        if (!auctionEnded) {
            return;
        }

        AuctionContract.Auction memory info = auction.getAuctionInfo(auctionId);

        if (info.finalized || info.highestBid == 0) {
            return;
        }

        vm.prank(alice);

        auction.claimFunds(auctionId);
    }

    function claimBobRefund() external {
        uint256 pending = auction.getPendingReturn(auctionId, bob);

        if (pending == 0) {
            return;
        }

        vm.prank(bob);

        auction.claimRefund(auctionId);
    }

    function claimCharlieRefund() external {
        uint256 pending = auction.getPendingReturn(auctionId, charlie);

        if (pending == 0) {
            return;
        }

        vm.prank(charlie);

        auction.claimRefund(auctionId);
    }
}
