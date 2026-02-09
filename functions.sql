-- 0. Function to hash a transaction record
CREATE OR REPLACE FUNCTION ledger.compute_tx_hash(
    p_sender TEXT, 
    p_receiver TEXT, 
    p_amount DECIMAL, 
    p_payload JSONB,
    p_created_at TIMESTAMP WITH TIME ZONE
) RETURNS TEXT AS $$
BEGIN
    RETURN encode(digest(
        p_sender || p_receiver || p_amount::TEXT || COALESCE(p_payload::TEXT, '') || p_created_at::TEXT, 
        'sha256'
    ), 'hex');
END;
$$ LANGUAGE plpgsql;

-- 1. Merkle Tree Root Calculation (Iterative)
CREATE OR REPLACE FUNCTION ledger.calculate_merkle_root(p_block_id INTEGER) RETURNS TEXT AS $$
DECLARE
    v_hashes TEXT[];
    v_new_hashes TEXT[];
    i INTEGER;
BEGIN
    SELECT array_agg(tx_hash ORDER BY tx_id) INTO v_hashes 
    FROM ledger.transactions 
    WHERE block_id = p_block_id;

    IF array_length(v_hashes, 1) IS NULL THEN
        RETURN encode(digest('', 'sha256'), 'hex');
    END IF;

    WHILE array_length(v_hashes, 1) > 1 LOOP
        v_new_hashes := ARRAY[]::TEXT[];
        FOR i IN 1..array_length(v_hashes, 1) BY 2 LOOP
            IF i + 1 <= array_length(v_hashes, 1) THEN
                v_new_hashes := array_append(v_new_hashes, encode(digest(v_hashes[i] || v_hashes[i+1], 'sha256'), 'hex'));
            ELSE
                -- Duplicate last hash if odd number
                v_new_hashes := array_append(v_new_hashes, encode(digest(v_hashes[i] || v_hashes[i], 'sha256'), 'hex'));
            END IF;
        END LOOP;
        v_hashes := v_new_hashes;
    END LOOP;

    RETURN v_hashes[1];
END;
$$ LANGUAGE plpgsql;

-- 2. Updated block hash computation including Merkle Root and Nonce
CREATE OR REPLACE FUNCTION ledger.compute_block_hash(p_block_id INTEGER, p_nonce BIGINT) RETURNS TEXT AS $$
DECLARE
    v_block RECORD;
    v_prev_hash TEXT;
BEGIN
    SELECT * INTO v_block FROM ledger.blocks WHERE block_id = p_block_id;
    
    SELECT block_hash INTO v_prev_hash FROM ledger.blocks WHERE block_id = (p_block_id - 1);
    IF v_prev_hash IS NULL THEN v_prev_hash := '0'; END IF;

    RETURN encode(digest(
        v_prev_hash || 
        COALESCE(v_block.data_merkle_root, '') || 
        p_nonce::TEXT || 
        v_block.timestamp::TEXT, 
        'sha256'
    ), 'hex');
END;
$$ LANGUAGE plpgsql;

-- 3. Mining Simulation: Finding a hash with N leading zeros
CREATE OR REPLACE FUNCTION ledger.mine_block(p_block_id INTEGER) RETURNS TABLE(n BIGINT, h TEXT) AS $$
DECLARE
    v_difficulty INTEGER;
    v_nonce BIGINT := 0;
    v_hash TEXT;
    v_target_prefix TEXT;
    v_merkle_root TEXT;
BEGIN
    SELECT difficulty INTO v_difficulty FROM ledger.blocks WHERE block_id = p_block_id;
    v_target_prefix := repeat('0', v_difficulty);
    
    -- First calculate and store Merkle root
    v_merkle_root := ledger.calculate_merkle_root(p_block_id);
    UPDATE ledger.blocks SET data_merkle_root = v_merkle_root WHERE block_id = p_block_id;

    LOOP
        v_hash := ledger.compute_block_hash(p_block_id, v_nonce);
        IF left(v_hash, v_difficulty) = v_target_prefix THEN
            UPDATE ledger.blocks SET nonce = v_nonce, block_hash = v_hash WHERE block_id = p_block_id;
            RETURN NEXT (v_nonce, v_hash);
            EXIT;
        END IF;
        v_nonce := v_nonce + 1;
        -- Safety break for simulation
        IF v_nonce > 1000000 THEN 
            RAISE EXCEPTION 'Mining Timeout: Difficulty too high for simple simulation.';
        END IF;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- 3. Function to verify the entire chain integrity
CREATE OR REPLACE FUNCTION ledger.verify_chain_integrity() 
RETURNS TABLE(valid BOOLEAN, message TEXT) AS $$
DECLARE
    r RECORD;
    v_calculated_hash TEXT;
    v_prev_hash TEXT := '0';
    v_error_count INTEGER := 0;
BEGIN
    FOR r IN SELECT * FROM ledger.blocks ORDER BY block_id LOOP
        -- Check if previous hash matches
        IF r.prev_hash != v_prev_hash THEN
            v_error_count := v_error_count + 1;
            RETURN NEXT (FALSE, 'Prev hash mismatch at Block ' || r.block_id);
        END IF;

        -- Check if transactions are consistent with block hash
        v_calculated_hash := ledger.compute_block_hash(r.block_id);
        IF r.block_hash != v_calculated_hash THEN
            v_error_count := v_error_count + 1;
            RETURN NEXT (FALSE, 'Content mismatch at Block ' || r.block_id || '. Expected ' || v_calculated_hash || ' but found ' || r.block_hash);
        END IF;

        v_prev_hash := r.block_hash;
    END LOOP;

    IF v_error_count = 0 THEN
        INSERT INTO ledger.audit_logs (event_type, details)
        VALUES ('VERIFICATION_SUCCESS', 'Full ledger integrity check passed.');
        RETURN NEXT (TRUE, 'Chain integrity verified successfully.');
    ELSE
        INSERT INTO ledger.audit_logs (event_type, details)
        VALUES ('VERIFICATION_FAILURE', v_error_count || ' discrepancies found during ledger check.');
    END IF;
END;
$$ LANGUAGE plpgsql;

-- 4. Function to seal a block (calculate and set its hash)
CREATE OR REPLACE FUNCTION ledger.seal_block(p_block_id INTEGER) RETURNS TEXT AS $$
DECLARE
    v_hash TEXT;
BEGIN
    v_hash := ledger.compute_block_hash(p_block_id);
    UPDATE ledger.blocks SET block_hash = v_hash WHERE block_id = p_block_id;
    
    -- Log the event
    INSERT INTO ledger.audit_logs (event_type, details)
    VALUES ('BLOCK_SEALED', 'Block ' || p_block_id || ' was successfully sealed with hash: ' || v_hash);
    
    RETURN v_hash;
END;
$$ LANGUAGE plpgsql;

-- 5. Wallet and Transaction Helpers
CREATE OR REPLACE FUNCTION ledger.create_wallet(p_address TEXT, p_init_balance DECIMAL) RETURNS void AS $$
BEGIN
    INSERT INTO ledger.wallets (address, public_key, balance)
    VALUES (p_address, 'PUB_KEY_' || p_address, p_init_balance);
END;
$$ LANGUAGE plpgsql;

-- 6. Simulate Digital Signature (using HMAC as a proxy for signing)
CREATE OR REPLACE FUNCTION ledger.sign_transaction(p_tx_id INTEGER, p_secret TEXT) RETURNS TEXT AS $$
DECLARE
    v_tx_hash TEXT;
    v_sig TEXT;
BEGIN
    SELECT tx_hash INTO v_tx_hash FROM ledger.transactions WHERE tx_id = p_tx_id;
    v_sig := encode(hmac(v_tx_hash, p_secret, 'sha256'), 'hex');
    UPDATE ledger.transactions SET signature = v_sig WHERE tx_id = p_tx_id;
    RETURN v_sig;
END;
$$ LANGUAGE plpgsql;

-- 7. Update balances after block seal
CREATE OR REPLACE FUNCTION ledger.update_balances(p_block_id INTEGER) RETURNS void AS $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN SELECT * FROM ledger.transactions WHERE block_id = p_block_id LOOP
        UPDATE ledger.wallets SET balance = balance - r.amount WHERE address = r.sender;
        UPDATE ledger.wallets SET balance = balance + r.amount WHERE address = r.receiver;
    END LOOP;
END;
$$ LANGUAGE plpgsql;
