// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13 <0.9.0;

contract AuctionContract {
    // Struct
    struct Auction {
        address creator;
        string itemName;
        uint256 startingBid;
        uint256 highestBid;
        address highestBidder;
        uint256 deadline;
        bool ended;
        bool finalized;
        bool exists;
    }

    // State Variables
    uint256 public nextAuctionId;
    mapping(uint256 => Auction) private auctions;
    mapping(uint256 => mapping(address => uint256)) private pendingReturns;

    // Event
    event AuctionCreated(address indexed creator, uint256 indexed auctionId, string itemName);
    event BidPlaced(uint256 indexed auctionId, address indexed bidder, uint256 amount);
    event AuctionEnded(uint256 indexed auctionId, address indexed winner, uint256 winningBid);
    event FundsClaimed(uint256 indexed auctionId, address indexed creator, uint256 amount);
    event RefundIssued(uint256 indexed auctionId, address indexed bidder, uint256 amount);

    // Errors
    error EmptyItemName();
    error NotCreator();
    error InvalidStartingBid();
    error InvalidDuration();
    error CreatorCannotBid();
    error AuctionDoesNotExist();
    error InvalidBiddingAmount();
    error AuctionAlreadyEnded();
    error DeadlineNotReached();
    error AuctionStillActive();
    error NoFundsToClaim();
    error TransferFailed();
    error FundsAlreadyClaimed();
    error WinnerCannotClaimRefunds();

    //Modifier
    modifier onlyCreator(uint256 auctionId) {
        if (!auctions[auctionId].exists) {
            revert AuctionDoesNotExist();
        }

        if (msg.sender != auctions[auctionId].creator) {
            revert NotCreator();
        }
        _;
    }

    // Create Auctions
    function createAuction(string calldata itemName, uint256 startingBid, uint256 duration) external {
        if (bytes(itemName).length == 0) {
            revert EmptyItemName();
        }

        if (startingBid == 0) {
            revert InvalidStartingBid();
        }

        if (duration == 0) {
            revert InvalidDuration();
        }

        nextAuctionId++;
        auctions[nextAuctionId] = Auction({
            creator: msg.sender,
            itemName: itemName,
            startingBid: startingBid,
            highestBid: 0,
            highestBidder: address(0),
            deadline: block.timestamp + duration,
            ended: false,
            finalized: false,
            exists: true
        });

        emit AuctionCreated(msg.sender, nextAuctionId, itemName);
    }

    // Place a Bid
    function placeBid(uint256 auctionId) external payable {
        Auction storage auction = auctions[auctionId];

        if (!auction.exists) {
            revert AuctionDoesNotExist();
        }

        if (block.timestamp >= auction.deadline) {
            revert AuctionAlreadyEnded();
        }

        if (msg.sender == auction.creator) {
            revert CreatorCannotBid();
        }

        if (auction.highestBid == 0) {
            if (msg.value < auction.startingBid) {
                revert InvalidBiddingAmount();
            }
        } else {
            if (msg.value <= auction.highestBid) {
                revert InvalidBiddingAmount();
            }
        }

        if (auction.highestBidder != address(0)) {
            pendingReturns[auctionId][auction.highestBidder] += auction.highestBid;
        }

        auction.highestBid = msg.value;
        auction.highestBidder = msg.sender;

        emit BidPlaced(auctionId, msg.sender, msg.value);
    }

    // End Auction
    function endAuction(uint256 auctionId) external onlyCreator(auctionId) {
        Auction storage auction = auctions[auctionId];

        if (!auction.exists) {
            revert AuctionDoesNotExist();
        }

        if (block.timestamp < auction.deadline) {
            revert AuctionStillActive();
        }

        if (auction.ended) {
            revert AuctionAlreadyEnded();
        }

        auction.ended = true;

        emit AuctionEnded(auctionId, auction.highestBidder, auction.highestBid);
    }

    // Withdraw Funds
    function claimFunds(uint256 auctionId) external onlyCreator(auctionId) {
        Auction storage auction = auctions[auctionId];

        if (!auction.exists) {
            revert AuctionDoesNotExist();
        }

        if (block.timestamp < auction.deadline) {
            revert DeadlineNotReached();
        }

        if (!auction.ended) {
            revert AuctionStillActive();
        }

        if (auction.finalized) {
            revert FundsAlreadyClaimed();
        }

        if (auction.highestBid == 0) {
            revert NoFundsToClaim();
        }

        uint256 amount = auction.highestBid;

        auction.finalized = true;
        auction.highestBid = 0;

        (bool success,) = payable(auction.creator).call{value: amount}("");
        if (!success) {
            revert TransferFailed();
        }

        emit FundsClaimed(auctionId, auction.creator, amount);
    }

    // Issue Refunds
    function claimRefund(uint256 auctionId) external {
        Auction storage auction = auctions[auctionId];

        if (!auction.exists) {
            revert AuctionDoesNotExist();
        }

        if (msg.sender == auction.highestBidder) {
            revert WinnerCannotClaimRefunds();
        }

        if (pendingReturns[auctionId][msg.sender] == 0) {
            revert NoFundsToClaim();
        }

        uint256 amount = pendingReturns[auctionId][msg.sender];
        pendingReturns[auctionId][msg.sender] = 0;
        (bool success,) = payable(msg.sender).call{value: amount}("");

        if (!success) {
            revert TransferFailed();
        }

        emit RefundIssued(auctionId, msg.sender, amount);
    }

    // View Auction Info
    function getAuctionInfo(uint256 auctionId) external view returns (Auction memory) {
        if (!auctions[auctionId].exists) {
            revert AuctionDoesNotExist();
        }

        return auctions[auctionId];
    }

    //View PendingReturns
    function getPendingReturn(uint256 auctionId, address bidder) external view returns (uint256) {
        if (!auctions[auctionId].exists) {
            revert AuctionDoesNotExist();
        }

        return pendingReturns[auctionId][bidder];
    }
}
