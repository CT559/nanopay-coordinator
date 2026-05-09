# NanopayCoordinator — Arc Testnet

Micropayment coordinator contract. Users deposit ERC20 tokens, send nano-payments to others, and withdraw anytime. Owner collects a small fee (default 0.1%).

---

## 1. Clean cũ, cài đặt mới

```bash
# Xóa file Counter mặc định còn sót
rm -f script/Counter.s.sol test/Counter.t.sol src/Counter.sol

# Cài OpenZeppelin nếu chưa có
forge install OpenZeppelin/openzeppelin-contracts --no-commit
```

## 2. Cấu trúc thư mục

```
NanopayCoordinator/
├── src/
│   └── NanopayCoordinator.sol
├── script/
│   └── DeployNanopayCoordinator.s.sol
├── test/
│   └── NanopayCoordinator.t.sol
├── lib/
│   └── openzeppelin-contracts/   ← từ forge install
├── foundry.toml
└── .env
```

## 3. Cấu hình .env

```bash
cp .env.example .env
# Điền đầy đủ PRIVATE_KEY, ARC_RPC_URL, PAYMENT_TOKEN
```

## 4. Build & Test

```bash
forge build
forge test -vvv
```

## 5. Deploy lên Arc Testnet

```bash
source .env

forge script script/DeployNanopayCoordinator.s.sol \
  --rpc-url $ARC_RPC_URL \
  --broadcast \
  --verify \
  -vvvv
```

---

## Chức năng hợp đồng

| Hàm | Ai gọi | Mô tả |
|---|---|---|
| `deposit(amount)` | User | Nạp token vào coordinator |
| `pay(recipient, amount)` | User | Chuyển micropayment (trừ phí) |
| `withdraw(amount)` | User | Rút token về ví |
| `setFeeBps(bps)` | Owner | Đặt phí (max 10%) |
| `withdrawFees()` | Owner | Rút phí tích lũy |

## Fix lỗi thường gặp

**`Unable to resolve @openzeppelin`** → Kiểm tra `foundry.toml` có dòng `remappings` chưa, và `lib/openzeppelin-contracts` đã tồn tại chưa.

**`forge install` bị lỗi git** → Chạy `git init` trước rồi mới `forge install`.

**`Counter.sol not found`** → Xóa `script/Counter.s.sol` và `test/Counter.t.sol`.
