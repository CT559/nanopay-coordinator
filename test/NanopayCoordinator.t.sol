// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {NanopayCoordinator} from "../src/NanopayCoordinator.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @dev Minimal mock ERC20 for testing
contract MockToken is ERC20 {
    constructor() ERC20("MockUSD", "mUSD") {}

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

contract NanopayCoordinatorTest is Test {
    NanopayCoordinator public coordinator;
    MockToken public token;

    address owner = address(0xABCD);
    address alice = address(0x1);
    address bob = address(0x2);

    uint256 constant INITIAL = 1000 ether;

    function setUp() public {
        token = new MockToken();
        coordinator = new NanopayCoordinator(address(token), owner);

        // Fund alice & bob
        token.mint(alice, INITIAL);
        token.mint(bob, INITIAL);

        // Approve coordinator
        vm.prank(alice);
        token.approve(address(coordinator), type(uint256).max);
        vm.prank(bob);
        token.approve(address(coordinator), type(uint256).max);
    }

    // ── Deposit ──────────────────────────────────────────────────────────────

    function test_Deposit() public {
        vm.prank(alice);
        coordinator.deposit(100 ether);
        assertEq(coordinator.balanceOf(alice), 100 ether);
    }

    function test_Deposit_RevertZero() public {
        vm.prank(alice);
        vm.expectRevert(NanopayCoordinator.ZeroAmount.selector);
        coordinator.deposit(0);
    }

    // ── Pay ──────────────────────────────────────────────────────────────────

    function test_Pay_DefaultFee() public {
        // Alice deposits 1000, pays 100 to Bob
        vm.prank(alice);
        coordinator.deposit(1000 ether);

        vm.prank(alice);
        coordinator.pay(bob, 100 ether);

        // fee = 100 * 10 / 10000 = 0.1 ether
        uint256 expectedFee = 0.1 ether;
        uint256 expectedNet = 100 ether - expectedFee;

        assertEq(coordinator.balanceOf(alice), 900 ether);
        assertEq(coordinator.balanceOf(bob), expectedNet);
        assertEq(coordinator.feesCollected(), expectedFee);
    }

    function test_Pay_RevertInsufficientBalance() public {
        vm.prank(alice);
        coordinator.deposit(50 ether);

        vm.prank(alice);
        vm.expectRevert();
        coordinator.pay(bob, 100 ether);
    }

    function test_Pay_RevertInvalidRecipient() public {
        vm.prank(alice);
        coordinator.deposit(100 ether);

        vm.prank(alice);
        vm.expectRevert(NanopayCoordinator.InvalidRecipient.selector);
        coordinator.pay(address(0), 10 ether);
    }

    // ── Withdraw ─────────────────────────────────────────────────────────────

    function test_Withdraw() public {
        vm.prank(alice);
        coordinator.deposit(100 ether);

        vm.prank(alice);
        coordinator.withdraw(60 ether);

        assertEq(coordinator.balanceOf(alice), 40 ether);
        assertEq(token.balanceOf(alice), INITIAL - 100 ether + 60 ether);
    }

    // ── Owner ─────────────────────────────────────────────────────────────────

    function test_SetFeeBps() public {
        vm.prank(owner);
        coordinator.setFeeBps(50);
        assertEq(coordinator.feeBps(), 50);
    }

    function test_SetFeeBps_RevertTooHigh() public {
        vm.prank(owner);
        vm.expectRevert(NanopayCoordinator.FeeTooHigh.selector);
        coordinator.setFeeBps(1001);
    }

    function test_WithdrawFees() public {
        vm.prank(alice);
        coordinator.deposit(1000 ether);
        vm.prank(alice);
        coordinator.pay(bob, 1000 ether);

        uint256 fees = coordinator.feesCollected();
        assertTrue(fees > 0);

        uint256 before = token.balanceOf(owner);
        vm.prank(owner);
        coordinator.withdrawFees();

        assertEq(token.balanceOf(owner), before + fees);
        assertEq(coordinator.feesCollected(), 0);
    }
}
