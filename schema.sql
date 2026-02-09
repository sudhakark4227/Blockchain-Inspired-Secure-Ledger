-- Database Schema for Blockchain-Inspired Secure Transaction Ledger

-- 1. Wallets: Securely store public keys and balances
CREATE TABLE ledger.wallets (
    wallet_id SERIAL PRIMARY KEY,
    address TEXT UNIQUE NOT NULL, -- Public Key representation
    public_key TEXT NOT NULL,
    balance DECIMAL(18, 8) DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 2. Blocks Table: Enhanced with difficulty for mining simulation
CREATE TABLE ledger.blocks (
    block_id SERIAL PRIMARY KEY,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    prev_hash TEXT NOT NULL,
    block_hash TEXT UNIQUE,
    data_merkle_root TEXT, 
    nonce BIGINT DEFAULT 0,
    difficulty INTEGER DEFAULT 3, -- Number of leading zeros required
    is_genesis BOOLEAN DEFAULT FALSE
);

-- 3. Transactions Table: Includes signature for authenticity
CREATE TABLE ledger.transactions (
    tx_id SERIAL PRIMARY KEY,
    block_id INTEGER REFERENCES ledger.blocks(block_id),
    sender TEXT NOT NULL REFERENCES ledger.wallets(address),
    receiver TEXT NOT NULL REFERENCES ledger.wallets(address),
    amount DECIMAL(18, 8) NOT NULL CHECK (amount >= 0),
    payload JSONB, 
    tx_hash TEXT UNIQUE NOT NULL,
    signature TEXT, -- Cryptographic signature of the transaction hash
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 3. Audit Logs: Tracking system events
CREATE TABLE ledger.audit_logs (
    log_id SERIAL PRIMARY KEY,
    event_type TEXT NOT NULL, -- 'VERIFICATION_SUCCESS', 'TAMPER_DETECTED', etc.
    details TEXT,
    performed_by TEXT DEFAULT CURRENT_USER,
    occurred_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for performance
CREATE INDEX idx_blocks_hash ON ledger.blocks(block_hash);
CREATE INDEX idx_blocks_prev_hash ON ledger.blocks(prev_hash);
CREATE INDEX idx_transactions_block_id ON ledger.transactions(block_id);
CREATE INDEX idx_transactions_sender ON ledger.transactions(sender);
CREATE INDEX idx_transactions_receiver ON ledger.transactions(receiver);
