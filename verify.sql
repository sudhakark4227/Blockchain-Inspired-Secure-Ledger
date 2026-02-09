-- Integrity Validation Queries

-- 1. Check overall ledger integrity
SELECT * FROM ledger.verify_chain_integrity();

-- 2. Inspect blocks and their links
SELECT block_id, prev_hash, block_hash, timestamp FROM ledger.blocks ORDER BY block_id;

-- 3. Audit check: List all transactions with their hashes
SELECT tx_id, block_id, sender, receiver, amount, tx_hash FROM ledger.transactions ORDER BY tx_id;

-- 4. Attempt a tamper (Should Fail)
-- UPDATE ledger.transactions SET amount = 1000000 WHERE tx_id = 1;
-- DELETE FROM ledger.blocks WHERE block_id = 1;

-- 5. Detect discrepancies manually
SELECT 
    b.block_id,
    b.block_hash as stored_hash,
    ledger.compute_block_hash(b.block_id) as calculated_hash,
    CASE WHEN b.block_hash = ledger.compute_block_hash(b.block_id) THEN 'OK' ELSE 'TAMPER DETECTED' END as status
FROM ledger.blocks b;
