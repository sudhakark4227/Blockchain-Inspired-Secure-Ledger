-- Triggers for Immutability and Automation

-- 1. Prevent UPDATE or DELETE on ledger tables
CREATE OR REPLACE FUNCTION ledger.prevent_mutation() RETURNS TRIGGER AS $$
BEGIN
    -- Allow updating block_hash ONLY if it was NULL (sealing the block)
    IF TG_TABLE_NAME = 'blocks' AND OLD.block_hash IS NULL AND NEW.block_hash IS NOT NULL THEN
        -- Check that other fields didn't change
        IF OLD.block_id = NEW.block_id AND OLD.prev_hash = NEW.prev_hash THEN
            RETURN NEW;
        END IF;
    END IF;
    
    RAISE EXCEPTION 'Immutability Violation: Modifications or deletions are not allowed on the ledger.';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_blocks_immutable
BEFORE UPDATE OR DELETE ON ledger.blocks
FOR EACH ROW EXECUTE FUNCTION ledger.prevent_mutation();

CREATE TRIGGER trg_transactions_immutable
BEFORE UPDATE OR DELETE ON ledger.transactions
FOR EACH ROW EXECUTE FUNCTION ledger.prevent_mutation();

-- 2. Auto-hash and Validate Transaction
CREATE OR REPLACE FUNCTION ledger.auto_hash_transaction() RETURNS TRIGGER AS $$
DECLARE
    v_balance DECIMAL;
BEGIN
    -- Check sender balance
    SELECT balance INTO v_balance FROM ledger.wallets WHERE address = NEW.sender;
    IF v_balance < NEW.amount AND NEW.sender != 'System' THEN
        RAISE EXCEPTION 'Insufficient Funds: Wallet % has % but needs %', NEW.sender, v_balance, NEW.amount;
    END IF;

    IF NEW.tx_hash IS NULL THEN
        NEW.tx_hash := ledger.compute_tx_hash(NEW.sender, NEW.receiver, NEW.amount, NEW.payload, COALESCE(NEW.created_at, CURRENT_TIMESTAMP));
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_transactions_auto_hash
BEFORE INSERT ON ledger.transactions
FOR EACH ROW EXECUTE FUNCTION ledger.auto_hash_transaction();

-- 4. Audit Log on Integrity Verification Failure
-- (Already handled in verified_chain_integrity function)

-- 3. Block validation on insertion (ensure chaining)
CREATE OR REPLACE FUNCTION ledger.validate_block_insertion() RETURNS TRIGGER AS $$
DECLARE
    v_last_hash TEXT;
BEGIN
    -- Get last block hash
    SELECT block_hash INTO v_last_hash FROM ledger.blocks ORDER BY block_id DESC LIMIT 1;
    
    IF v_last_hash IS NULL THEN
        -- Genesis block case
        IF NEW.prev_hash != '0' THEN
            RAISE EXCEPTION 'Invalid Genesis Block: Prev hash must be 0';
        END IF;
    ELSE
        -- Standard block case
        IF NEW.prev_hash != v_last_hash THEN
            RAISE EXCEPTION 'Chaining Error: Prev hash does not match the latest block hash';
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_blocks_chain_validation
BEFORE INSERT ON ledger.blocks
FOR EACH ROW EXECUTE FUNCTION ledger.validate_block_insertion();
