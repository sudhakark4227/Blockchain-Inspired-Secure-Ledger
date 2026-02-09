-- Ledger Explorer View: A high-level overview of the chain
CREATE OR REPLACE VIEW ledger.explorer AS
SELECT 
    b.block_id,
    b.timestamp as block_time,
    b.block_hash,
    b.prev_hash,
    b.nonce,
    b.difficulty,
    b.data_merkle_root,
    (SELECT count(*) FROM ledger.transactions t WHERE t.block_id = b.block_id) as tx_count,
    CASE 
        WHEN b.block_hash IS NULL THEN 'UNSEALED'
        WHEN b.block_hash = ledger.compute_block_hash(b.block_id, b.nonce) THEN 'SECURE'
        ELSE 'TAMPERED'
    END as block_status
FROM ledger.blocks b
ORDER BY b.block_id DESC;

-- Transaction Detail View
CREATE OR REPLACE VIEW ledger.transaction_explorer AS
SELECT 
    t.tx_id,
    t.block_id,
    t.sender,
    t.receiver,
    t.amount,
    t.tx_hash,
    CASE WHEN t.signature IS NOT NULL THEN 'SIGNED' ELSE 'UNSIGNED' END as auth_status,
    t.created_at
FROM ledger.transactions t
ORDER BY t.tx_id DESC;
