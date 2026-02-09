# Blockchain-Inspired Secure Transaction Ledger Using PostgreSQL

## 🚀 Overview
This project implements a secure, immutable transaction ledger directly within a PostgreSQL database. It leverages advanced database features such as cryptographic hashing, triggers, and stored procedures to mimic core blockchain properties like **immutability**, **data integrity**, and **auditable chaining**.

## 🎯 Objective
To create a database-level system where historical data cannot be modified or deleted, and any attempt at tampering can be mathematically detected.

## 🏗️ Architecture & ER Diagram

```mermaid
erDiagram
    BLOCKS ||--o{ TRANSACTIONS : "contains"
    BLOCKS {
        int block_id PK
        timestamp timestamp
        text prev_hash
        text block_hash UK
        boolean is_genesis
    }
    TRANSACTIONS {
        int tx_id PK
        int block_id FK
        text sender
        text receiver
        decimal amount
        jsonb payload
        text tx_hash UK
        timestamp created_at
    }
    AUDIT_LOGS {
        int log_id PK
        text event_type
        text details
        text performed_by
        timestamp occurred_at
    }
```

## 🛡️ Advanced Techniques & Modules

### 1. Merkle Tree Implementation
Rather than simply concatenating all transaction hashes, this system uses a **binary Merkle Tree**. This allows for:
- Efficient data integrity verification.
- A single `data_merkle_root` stored in the block header, representing all transactions.
- Future scalability for Simplified Payment Verification (SPV).

### 2. Mining & Proof of Work (PoW)
We have implemented a `ledger.mine_block(block_id)` function that:
- Requires a configurable **Difficulty** (number of leading zeros in the hash).
- Brute-forces a **Nonce** value until the cryptographic requirement is met.
- Simulates the computational work required in real blockchains like Bitcoin.

### 3. Wallet Management & Digital Signatures
- **Wallets**: A dedicated `wallets` table tracks public addresses and current balances.
- **Simulated Signatures**: Use HMAC with a secret key to "sign" transaction hashes, ensuring the sender authorized the transfer.
- **Balance Enforcement**: Triggers prevent transactions if the sender has insufficient funds.

### 4. Automatic Audit Trails
Every critical action (Sealing, Mining, Verification) is logged in a tamper-resistant `audit_logs` table with current user context.

## 🛠️ Implementation Details
- **schema.sql**: Defines the core tables with strictly enforced constraints.
- **functions.sql**: Contains the hashing logic and verification algorithms.
- **triggers.sql**: Implements the immutability logic and automation.
- **seed.sql**: Provides a sample genesis block and chained transactions.
- **verify.sql**: Contains queries to audit the ledger and check for integrity.

## 🚦 How to Run
1. Ensure you have a PostgreSQL instance running.
2. Execute the scripts in the following order:
   ```bash
   psql -f setup.sql
   psql -f schema.sql
   psql -f functions.sql
   psql -f triggers.sql
   psql -f seed.sql
   ```
3. Run `verify.sql` to see the ledger in action and verify its integrity.

## 🧪 Tamper Resistance Demo
If a superuser were to bypass triggers (e.g., by disabling them) and change a transaction amount, the `ledger.verify_chain_integrity()` function would immediately report a hash mismatch, flagging the exact block where the tampering occurred.
