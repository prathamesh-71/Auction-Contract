// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13 <0.9.0;

import {Test} from "forge-std/Test.sol";
import {AuctionContract} from "../src/Auction.sol";

contract AuctionContractTest is Test {
    AuctionContract auction;

    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address charlie = makeAddr("charlie");

    function setUp() public {
        auction = new AuctionContract();

        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
        vm.deal(charlie, 100 ether);
    }

    function test_CreateAuction() public {
        uint256 startTime = block.timestamp;

        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.creator, alice);
        assertEq(auctionInfo.itemName, "Laptop");
        assertEq(auctionInfo.startingBid, 1 ether);
        assertEq(auctionInfo.highestBid, 0);
        assertEq(auctionInfo.highestBidder, address(0));
        assertEq(auctionInfo.deadline, startTime + 7 days);
        assertEq(auctionInfo.ended, false);
        assertEq(auctionInfo.finalized, false);
        assertEq(auctionInfo.exists, true);
    }

    function test_CreateAuctionEmitsEvent() public {
        vm.expectEmit(true, true, false, true);

        emit AuctionContract.AuctionCreated(alice, 1, "Laptop");

        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);
    }

    function test_CreateAuctionRevertsWithEmptyItemName() public {
        vm.expectRevert(AuctionContract.EmptyItemName.selector);

        vm.prank(alice);

        auction.createAuction("", 1 ether, 7 days);
    }

    function test_CreateAuctionRevertsWithZeroDuration() public {
        vm.expectRevert(AuctionContract.InvalidDuration.selector);

        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 0 days);
    }

    function test_CreateAuctionRevertsWithZeroStartingBid() public {
        vm.expectRevert(AuctionContract.InvalidStartingBid.selector);

        vm.prank(alice);

        auction.createAuction("Laptop", 0 ether, 7 days);
    }

    function test_PlaceFirstBid() public {
        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.highestBid, 2 ether);
        assertEq(auctionInfo.highestBidder, bob);
    }

    function test_PlaceBidEmitsEvent() public {
        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.expectEmit(true, true, false, true);

        emit AuctionContract.BidPlaced(1, bob, 2 ether);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);
    }

    function test_PlaceBidRevertsForNonexistentAuction() public {
        vm.expectRevert(AuctionContract.AuctionDoesNotExist.selector);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(999);
    }

    function test_PlaceBidRevertsAtDeadline() public {
        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        vm.warp(auctionInfo.deadline);

        vm.expectRevert(AuctionContract.AuctionAlreadyEnded.selector);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);
    }

    function test_PlaceBidRevertsForCreator() public {
        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.expectRevert(AuctionContract.CreatorCannotBid.selector);

        vm.prank(alice);
        auction.placeBid{value: 2 ether}(1);
    }

    function test_PlaceBidRevertsBelowStartingBid() public {
        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.expectRevert(AuctionContract.InvalidBiddingAmount.selector);

        vm.prank(bob);
        auction.placeBid{value: 0.5 ether}(1);
    }

    function test_PlaceBidRevertsWhenBidEqualHighestBid() public {
        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.expectRevert(AuctionContract.InvalidBiddingAmount.selector);

        vm.prank(charlie);
        auction.placeBid{value: 2 ether}(1);
    }

    function test_PlaceHigherBid() public {
        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.prank(charlie);
        auction.placeBid{value: 3 ether}(1);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.highestBid, 3 ether);
        assertEq(auctionInfo.highestBidder, charlie);

        assertEq(auction.getPendingReturn(1, bob), 2 ether);
    }

    function test_PlaceMultipleHigherBid() public {
        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.prank(charlie);
        auction.placeBid{value: 3 ether}(1);

        vm.prank(bob);
        auction.placeBid{value: 4 ether}(1);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.highestBid, 4 ether);
        assertEq(auctionInfo.highestBidder, bob);

        assertEq(auction.getPendingReturn(1, bob), 2 ether);
        assertEq(auction.getPendingReturn(1, charlie), 3 ether);
    }

    function test_PlaceBidAtStartingBid() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 1 ether}(1);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.highestBid, 1 ether);
        assertEq(auctionInfo.highestBidder, bob);
    }

    function test_EndAuctionRevertsForNonCreator() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        vm.warp(auctionInfo.deadline);

        vm.expectRevert(AuctionContract.NotCreator.selector);

        vm.prank(bob);
        auction.endAuction(1);
    }

    function test_EndAuction() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        vm.prank(alice);
        auction.endAuction(1);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.ended, true);
        assertEq(auctionInfo.highestBid, 2 ether);
        assertEq(auctionInfo.highestBidder, bob);
    }

    function test_EndAuctionEmitsEvent() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        vm.expectEmit(true, true, false, true);

        emit AuctionContract.AuctionEnded(1, bob, 2 ether);

        vm.prank(alice);
        auction.endAuction(1);
    }

    function test_EndAuctionRevertsForNonexistentAuction() public {
        vm.prank(alice);

        vm.expectRevert(AuctionContract.AuctionDoesNotExist.selector);

        auction.endAuction(1);
    }

    function test_EndAuctionRevertsBeforeDeadline() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.expectRevert(AuctionContract.AuctionStillActive.selector);

        vm.prank(alice);
        auction.endAuction(1);
    }

    function test_EndAuctionRevertsWhenAlreadyEnded() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        vm.prank(alice);
        auction.endAuction(1);

        vm.expectRevert(AuctionContract.AuctionAlreadyEnded.selector);

        vm.prank(alice);
        auction.endAuction(1);
    }

    function test_ClaimFunds() public {
        vm.deal(alice, 0);

        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        vm.prank(alice);
        auction.endAuction(1);

        uint256 aliceBalanceBefore = alice.balance;

        vm.prank(alice);
        auction.claimFunds(1);

        uint256 aliceBalanceAfter = alice.balance;

        assertEq(aliceBalanceAfter, aliceBalanceBefore + 2 ether);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.finalized, true);
        assertEq(auctionInfo.highestBid, 0);
    }

    function test_ClaimFundsEmitsEvent() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        vm.prank(alice);
        auction.endAuction(1);

        vm.expectEmit(true, true, false, true);

        emit AuctionContract.FundsClaimed(1, alice, 2 ether);

        vm.prank(alice);
        auction.claimFunds(1);
    }

    function test_ClaimFundsRevertsForNonCreator() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        vm.prank(alice);
        auction.endAuction(1);

        vm.expectRevert(AuctionContract.NotCreator.selector);

        vm.prank(bob);
        auction.claimFunds(1);
    }

    function test_ClaimFundsRevertsForNonexistentAuction() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        vm.prank(alice);
        auction.endAuction(1);

        vm.expectRevert(AuctionContract.AuctionDoesNotExist.selector);

        vm.prank(alice);
        auction.claimFunds(23);
    }

    function test_ClaimFundsRevertsWhenAuctionNotEnded() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        vm.prank(alice);

        vm.expectRevert(AuctionContract.AuctionStillActive.selector);

        auction.claimFunds(1);
    }

    function test_ClaimFundsRevertsWithNoFunds() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.warp(block.timestamp + 7 days);

        vm.prank(alice);
        auction.endAuction(1);

        vm.expectRevert(AuctionContract.NoFundsToClaim.selector);

        vm.prank(alice);
        auction.claimFunds(1);
    }

    function test_ClaimFundsRevertsWhenAlreadyClaimed() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        vm.prank(alice);
        auction.endAuction(1);

        vm.prank(alice);
        auction.claimFunds(1);

        vm.prank(alice);

        vm.expectRevert(AuctionContract.FundsAlreadyClaimed.selector);

        auction.claimFunds(1);
    }

    function test_ClaimFundsRevertsWhenTransferFails() public {
        RejectEther rejector = new RejectEther();

        rejector.createAuction(auction, "Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.warp(block.timestamp + 7 days);

        rejector.endAuction(auction, 1);

        vm.expectRevert(AuctionContract.TransferFailed.selector);

        rejector.claimFunds(auction, 1);
    }

    function test_ClaimRefund() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.prank(charlie);
        auction.placeBid{value: 3 ether}(1);

        uint256 bobBalanceBefore = bob.balance;

        vm.prank(bob);
        auction.claimRefund(1);

        uint256 bobBalanceAfter = bob.balance;

        assertEq(bobBalanceAfter, bobBalanceBefore + 2 ether);

        assertEq(auction.getPendingReturn(1, bob), 0);
    }

    function test_ClaimRefundEmitsEvent() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.prank(charlie);
        auction.placeBid{value: 3 ether}(1);

        vm.expectEmit(true, true, false, true);

        emit AuctionContract.RefundIssued(1, bob, 2 ether);

        vm.prank(bob);
        auction.claimRefund(1);
    }

    function test_ClaimRefundRevertsForNonexistentAuction() public {
        vm.prank(bob);

        vm.expectRevert(AuctionContract.AuctionDoesNotExist.selector);

        auction.claimRefund(1);
    }

    function test_ClaimRefundRevertsWithNoFunds() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);

        vm.expectRevert(AuctionContract.NoFundsToClaim.selector);

        auction.claimRefund(1);
    }

    function test_ClaimRefundRevertsForWinner() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.prank(charlie);
        auction.placeBid{value: 3 ether}(1);

        vm.prank(charlie);

        vm.expectRevert(AuctionContract.WinnerCannotClaimRefunds.selector);

        auction.claimRefund(1);
    }

    function test_ClaimRefundRevertsWhenAlreadyRefunded() public {
        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);
        auction.placeBid{value: 2 ether}(1);

        vm.prank(charlie);
        auction.placeBid{value: 3 ether}(1);

        vm.prank(bob);
        auction.claimRefund(1);

        vm.prank(bob);

        vm.expectRevert(AuctionContract.NoFundsToClaim.selector);

        auction.claimRefund(1);
    }

    function test_ClaimRefundRevertsWhenTransferFails() public {
        RejectEther rejector = new RejectEther();

        vm.deal(address(rejector), 2 ether);

        vm.prank(alice);
        auction.createAuction("Laptop", 1 ether, 7 days);

        rejector.placeBid{value: 2 ether}(auction, 1);

        vm.prank(charlie);
        auction.placeBid{value: 3 ether}(1);

        vm.expectRevert(AuctionContract.TransferFailed.selector);

        rejector.claimRefund(auction, 1);
    }

    function test_GetAuctionInfoRevertsForNonexistentAuction() public {
        vm.expectRevert(AuctionContract.AuctionDoesNotExist.selector);

        auction.getAuctionInfo(1);
    }

    function test_GetPendingReturnRevertsForNonexistentAuction() public {
        vm.expectRevert(AuctionContract.AuctionDoesNotExist.selector);

        auction.getPendingReturn(1, bob);
    }

    function testFuzz_CreateAuction(uint256 startingBid, uint256 duration) public {
        startingBid = bound(startingBid, 1 wei, 100 ether);
        duration = bound(duration, 1, 30 days);

        vm.prank(alice);

        auction.createAuction("Laptop", startingBid, duration);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.creator, alice);
        assertEq(auctionInfo.startingBid, startingBid);
        assertEq(auctionInfo.deadline, block.timestamp + duration);
        assertEq(auctionInfo.highestBid, 0);
        assertEq(auctionInfo.highestBidder, address(0));
    }

    function testFuzz_PlaceFirstBid(uint256 bidAmount) public {
        uint256 startingBid = 1 ether;

        bidAmount = bound(bidAmount, startingBid, 100 ether);

        vm.prank(alice);

        auction.createAuction("Laptop", startingBid, 7 days);

        vm.prank(bob);

        auction.placeBid{value: bidAmount}(1);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.highestBid, bidAmount);
        assertEq(auctionInfo.highestBidder, bob);
    }

    function testFuzz_PlaceHigherBid(uint256 firstBid, uint256 secondBid) public {
        firstBid = bound(firstBid, 1 ether, 50 ether);
        secondBid = bound(secondBid, firstBid + 1, 100 ether);

        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);

        auction.placeBid{value: firstBid}(1);

        vm.prank(charlie);

        auction.placeBid{value: secondBid}(1);

        AuctionContract.Auction memory auctionInfo = auction.getAuctionInfo(1);

        assertEq(auctionInfo.highestBid, secondBid);
        assertEq(auctionInfo.highestBidder, charlie);

        assertEq(auction.getPendingReturn(1, bob), firstBid);
    }

    function testFuzz_BidBelowStartingBidReverts(uint256 bidAmount) public {
        uint256 startingBid = 1 ether;

        bidAmount = bound(bidAmount, 0, startingBid - 1);

        vm.prank(alice);

        auction.createAuction("Laptop", startingBid, 7 days);

        vm.prank(bob);

        vm.expectRevert(AuctionContract.InvalidBiddingAmount.selector);

        auction.placeBid{value: bidAmount}(1);
    }

    function testFuzz_BidNotHigherThanHighestReverts(uint256 firstBid, uint256 secondBid) public {
        firstBid = bound(firstBid, 1 ether, 50 ether);
        secondBid = bound(secondBid, 0, firstBid);

        vm.prank(alice);

        auction.createAuction("Laptop", 1 ether, 7 days);

        vm.prank(bob);

        auction.placeBid{value: firstBid}(1);

        vm.prank(charlie);

        vm.expectRevert(AuctionContract.InvalidBiddingAmount.selector);

        auction.placeBid{value: secondBid}(1);
    }
}

contract RejectEther {
    receive() external payable {
        revert();
    }

    function createAuction(AuctionContract auction, string calldata itemName, uint256 startingBid, uint256 duration)
        external
    {
        auction.createAuction(itemName, startingBid, duration);
    }

    function claimFunds(AuctionContract auction, uint256 auctionId) external {
        auction.claimFunds(auctionId);
    }

    function claimRefund(AuctionContract auction, uint256 auctionId) external {
        auction.claimRefund(auctionId);
    }

    function placeBid(AuctionContract auction, uint256 auctionId) external payable {
        auction.placeBid{value: msg.value}(auctionId);
    }

    function endAuction(AuctionContract auction, uint256 auctionId) external {
        auction.endAuction(auctionId);
    }
}
