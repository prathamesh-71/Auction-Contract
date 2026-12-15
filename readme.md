# 🔨 Decentralized Auction Smart Contract

A decentralized auction smart contract built with **Solidity** and tested using **Foundry**.

The contract allows users to create time-limited auctions, place ETH bids, automatically record refunds for outbid bidders, and allows the auction creator to claim the winning bid after the auction ends.

Each auction is **single-use**. A new auction must be created for every new item.

---

## 🚀 Features

* Create auctions with a starting bid and duration
* Automatically assign unique auction IDs
* Place ETH bids
* Track the highest bidder and highest bid
* Prevent creators from bidding on their own auctions
* Prevent bids below the starting bid
* Require every new bid to exceed the current highest bid
* Automatically record refunds for outbid bidders
* Allow outbid bidders to claim refunds immediately
* End auctions after their deadline
* Allow auction creators to claim the winning bid
* Prevent duplicate refunds and fund withdrawals
* Use custom errors for gas-efficient error handling
* Emit events for important contract actions
* Apply the Checks-Effects-Interactions (CEI) pattern
* Include unit, fuzz, and invariant tests
* Automated testing through GitHub Actions

---

## 🛠️ Technologies & Concepts

### Technologies

* **Solidity** `0.8.x`
* **Ethereum / EVM**
* **Foundry**

  * Forge
  * Cast
  * Anvil
  * Chisel
* **GitHub Actions**

### Solidity Concepts

* Structs
* Mappings & nested mappings
* Custom errors
* Events
* Modifiers
* Payable functions
* ETH transfers using `call`
* Access control
* Time-based logic
* Checks-Effects-Interactions (CEI)
* Fuzz testing
* Invariant testing

---

## 📂 Project Structure

```text
Auction-Contract/
├── src/
│   └── Auction.sol
│
├── test/
│   ├── AuctionContract.t.sol
│   ├── AuctionHandler.t.sol
│   └── AuctionInvariantTest.t.sol
│
├── script/
│   └── Auction.s.sol
│
├── lib/
│   └── forge-std/
│
├── .github/
│   └── workflows/
│       └── test.yml
│
├── foundry.toml
├── foundry.lock
├── .gitignore
├── .gitmodules
├── License
└── README.md
```

---

## 🔄 Auction Lifecycle

An auction follows this general lifecycle:

```text
Create Auction
      ↓
Place Bid
      ↓
Outbid?
  ↙       ↘
No         Yes
↓          ↓
Continue   Previous bid → Pending Refund
                ↓
          Bidder can claim refund
      ↓
Deadline Reached
      ↓
Creator Ends Auction
      ↓
Creator Claims Winning Bid
```

---

## 💰 Bidding

When an auction is created, the creator specifies:

* Item name
* Starting bid
* Auction duration

The first bid must be at least equal to the starting bid.

After that, every new bid must be **strictly greater** than the current highest bid.

The auction creator is prevented from bidding on their own auction.

---

## 💸 Refund Mechanism

When a bidder is outbid, their previous bid is moved into `pendingReturns`.

For example:

```text
Bob bids 2 ETH
       ↓
Charlie bids 3 ETH
       ↓
Bob is outbid
       ↓
Bob's 2 ETH → pendingReturns
       ↓
Bob claims his 2 ETH refund
```

Outbid bidders do not have to wait until the auction ends to recover their funds.

The refund amount is set to zero **before** the ETH transfer is attempted. If the transfer fails, the entire transaction reverts and the previous state is restored.

---

## 🏁 Ending an Auction

Reaching the deadline does not automatically mark an auction as ended.

The auction creator must explicitly call:

```solidity
endAuction(auctionId);
```

Once the deadline has passed and the auction is ended, the creator can claim the winning bid through:

```solidity
claimFunds(auctionId);
```

This separation makes the auction lifecycle explicit and prevents funds from being claimed before the auction has been formally ended.

---

## 🏆 Winning Bid

The highest bidder at the end of the auction is the winner.

The winning bid remains inside the contract until the creator claims it.

After a successful claim:

```text
highestBid → 0
finalized → true
```

The winning ETH is then transferred to the auction creator.

The winner cannot claim their winning bid as a refund.

---

## 🔐 Security Considerations

The contract follows several defensive Solidity patterns.

### Checks-Effects-Interactions

ETH withdrawals update the contract state before making an external call.

For example, when claiming auction funds:

```text
Check
  ↓
Mark funds as finalized
  ↓
Clear highest bid
  ↓
Transfer ETH
```

For refunds:

```text
Check
  ↓
Set pending refund to 0
  ↓
Transfer ETH
```

This reduces the risk of repeated withdrawals and helps protect against reentrancy-related issues.

### Custom Errors

The contract uses custom errors such as:

```solidity
error AuctionDoesNotExist();
error InvalidBiddingAmount();
error AuctionAlreadyEnded();
error TransferFailed();
error FundsAlreadyClaimed();
```

Custom errors provide a more gas-efficient alternative to many string-based `require` messages.

### Access Control

Only the auction creator can:

* End their auction
* Claim the winning funds

This is enforced through the `onlyCreator` modifier.

---

## 🧪 Testing

The project uses **Foundry** for automated testing.

The test suite includes:

### Unit Tests

Tests cover:

* Auction creation
* Invalid auction parameters
* First bids
* Higher bids
* Invalid bids
* Creator bidding restrictions
* Nonexistent auctions
* Auction expiration
* Ending auctions
* Claiming winning funds
* Refunds
* Duplicate refunds
* Transfer failures
* Getter functions

### Fuzz Tests

Fuzz tests verify the contract against a wide range of automatically generated inputs, including:

* Auction creation parameters
* First bid amounts
* Higher bid amounts
* Invalid bid amounts

### Invariant Tests

The invariant suite verifies important properties that should remain true across many randomly generated sequences of actions.

Examples include:

* Contract balance matches outstanding auction funds
* Highest bid and highest bidder remain consistent
* The auction continues to exist throughout the test sequence

---

## ⚙️ Foundry Commands

### Build

Compile the contracts:

```bash
forge build
```

### Test

Run the complete test suite:

```bash
forge test
```

### Verbose Tests

Run tests with detailed output:

```bash
forge test -vvv
```

### Format

Check or format Solidity files:

```bash
forge fmt
```

### Invariant Tests

Run the auction invariant suite:

```bash
forge test --match-contract AuctionInvariantTest -vv
```

### Gas Report

Run tests with a gas report:

```bash
forge test --gas-report
```

### Gas Snapshots

Generate a gas snapshot:

```bash
forge snapshot
```

---

## 🚀 Deployment

The project includes a Foundry deployment script:

```text
script/Auction.s.sol
```

The script deploys a new `AuctionContract`.

Example:

```bash
forge script script/Auction.s.sol:AuctionContractScript \
    --rpc-url <your_rpc_url> \
    --private-key <your_private_key> \
    --broadcast
```

> **Security:** Never commit a private key or `.env` file containing sensitive credentials to GitHub.

---

## 🤖 Continuous Integration

The repository uses **GitHub Actions** to automatically verify the project.

Every push and pull request runs:

```text
forge fmt --check
        ↓
forge build --sizes
        ↓
forge test -vvv
```

This ensures that formatting, compilation, and tests remain successful as the project evolves.

---

## 📚 Learning Goals

This project was built to strengthen practical understanding of:

* Solidity smart contract development
* Ethereum and EVM fundamentals
* ETH payment flows
* Auction mechanisms
* State management
* Access control
* Custom errors
* Events
* Secure ETH transfers
* Checks-Effects-Interactions
* Unit testing with Foundry
* Fuzz testing
* Invariant testing
* Continuous integration

---

## 🔨 Project Evolution

This project was originally developed using **Remix IDE and Remix VM**.

It was later migrated to a **Foundry-based development and testing environment**.

The migration introduced:

* Foundry project structure
* Forge-based testing
* Fuzz testing
* Invariant testing
* Foundry deployment scripts
* `forge-std`
* Automated GitHub Actions testing
* Reproducible local development

The core auction functionality was preserved while the development, testing, and CI workflow were upgraded.

---

## 👨‍💻 Author

**Hamadullah Khan**

Blockchain Developer focused on **Solidity, Ethereum, and Smart Contract Development**.

GitHub: **Hamad-pk**

---

## 📄 License

This project is licensed under the **MIT License**.
