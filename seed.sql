-- Advanced Sample Data with Wallets, Mining, and Merkle Roots

-- 1. Setup Wallets
SELECT ledger.create_wallet('System', 1000000000.00);
SELECT ledger.create_wallet('Alice_Wallet_001', 0);
SELECT ledger.create_wallet('Bob_Wallet_002', 0);

-- 2. Initial Distribution (Genesis Block)
INSERT INTO ledger.blocks (prev_hash, is_genesis, difficulty) VALUES ('0', TRUE, 2);

INSERT INTO ledger.transactions (block_id, sender, receiver, amount, payload)
VALUES 
('1', 'System', 'Alice_Wallet_001', 5000.00, '{"type": "AIRDROP"}'),
('1', 'System', 'Bob_Wallet_002', 2000.00, '{"type": "AIRDROP"}');

-- 3. Mine the Genesis Block (Finds nonce and sets block_hash)
SELECT * FROM ledger.mine_block(1);
-- Update balances after mining
SELECT ledger.update_balances(1);

-- 4. Create Block 2 with complexity
DO $$
DECLARE
    v_prev_hash TEXT;
BEGIN
    SELECT block_hash INTO v_prev_hash FROM ledger.blocks WHERE block_id = 1;
    INSERT INTO ledger.blocks (prev_hash, difficulty) VALUES (v_prev_hash, 3);
END $$;

-- 5. Transactions in Block 2
INSERT INTO ledger.transactions (block_id, sender, receiver, amount, payload)
VALUES 
(2, 'Alice_Wallet_001', 'Bob_Wallet_002', 150.00, '{"item": "Advanced GPU"}');

-- 6. Simulate Signing for Tx 3 (Optional Step in this logic)
SELECT ledger.sign_transaction(3, 'alice_private_key_secret');

-- 7. Mine Block 2
SELECT * FROM ledger.mine_block(2);
SELECT ledger.update_balances(2);

-- 8. Final Balances check
SELECT address, balance FROM ledger.wallets;
