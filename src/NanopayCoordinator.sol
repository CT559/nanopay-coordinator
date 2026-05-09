// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title NanopayCoordinator
 * @notice Micropayment coordinator contract for Arc Testnet
 * @dev Allows users to deposit ERC20 tokens and make micropayments to recipients
 */
contract NanopayCoordinator is Ownable {
    // ─── State ────────────────────────────────────────────────────────────────
    IERC20 public paymentToken;

    /// @notice Balance of each depositor
    mapping(address => uint256) public balances;

    /// @notice Total fees collected by the coordinator
    uint256 public feesCollected;

    /// @notice Fee in basis points (1 bp = 0.01%). Default: 10 bp = 0.1%
    uint256 public feeBps = 10;

    uint256 public constant MAX_FEE_BPS = 1000; // 10% cap

    // ─── Events ───────────────────────────────────────────────────────────────
    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);
    event PaymentSent(address indexed from, address indexed to, uint256 amount, uint256 fee);
    event FeeBpsUpdated(uint256 oldFee, uint256 newFee);
    event FeesWithdrawn(address indexed to, uint256 amount);

    // ─── Errors ───────────────────────────────────────────────────────────────
    error ZeroAmount();
    error InsufficientBalance(uint256 available, uint256 required);
    error InvalidRecipient();
    error FeeTooHigh();
    error TransferFailed();

    // ─── Constructor ─────────────────────────────────────────────────────────
    constructor(address _paymentToken, address _owner) Ownable(_owner) {
        require(_paymentToken != address(0), "Invalid token address");
        paymentToken = IERC20(_paymentToken);
    }

    // ─── User Functions ──────────────────────────────────────────────────────

    /**
     * @notice Deposit ERC20 tokens into the coordinator
     * @param amount Amount of tokens to deposit
     */
    function deposit(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();

        bool ok = paymentToken.transferFrom(msg.sender, address(this), amount);
        if (!ok) revert TransferFailed();

        balances[msg.sender] += amount;
        emit Deposited(msg.sender, amount);
    }

    /**
     * @notice Send a micropayment to a recipient
     * @param recipient Address to receive payment
     * @param amount Gross amount (fee deducted from this)
     */
    function pay(address recipient, uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        if (recipient == address(0) || recipient == msg.sender) revert InvalidRecipient();

        uint256 fee = (amount * feeBps) / 10_000;
        uint256 net = amount - fee;

        if (balances[msg.sender] < amount) {
            revert InsufficientBalance(balances[msg.sender], amount);
        }

        balances[msg.sender] -= amount;
        balances[recipient] += net;
        feesCollected += fee;

        emit PaymentSent(msg.sender, recipient, net, fee);
    }

    /**
     * @notice Withdraw your balance back to your wallet
     * @param amount Amount to withdraw
     */
    function withdraw(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        if (balances[msg.sender] < amount) {
            revert InsufficientBalance(balances[msg.sender], amount);
        }

        balances[msg.sender] -= amount;
        bool ok = paymentToken.transfer(msg.sender, amount);
        if (!ok) revert TransferFailed();

        emit Withdrawn(msg.sender, amount);
    }

    // ─── Owner Functions ─────────────────────────────────────────────────────

    /**
     * @notice Update fee in basis points
     * @param newFeeBps New fee (max 1000 = 10%)
     */
    function setFeeBps(uint256 newFeeBps) external onlyOwner {
        if (newFeeBps > MAX_FEE_BPS) revert FeeTooHigh();
        emit FeeBpsUpdated(feeBps, newFeeBps);
        feeBps = newFeeBps;
    }

    /**
     * @notice Withdraw accumulated fees to owner
     */
    function withdrawFees() external onlyOwner {
        uint256 amount = feesCollected;
        if (amount == 0) revert ZeroAmount();

        feesCollected = 0;
        bool ok = paymentToken.transfer(owner(), amount);
        if (!ok) revert TransferFailed();

        emit FeesWithdrawn(owner(), amount);
    }

    // ─── View ─────────────────────────────────────────────────────────────────

    /**
     * @notice Get balance of any address
     */
    function balanceOf(address user) external view returns (uint256) {
        return balances[user];
    }
}
