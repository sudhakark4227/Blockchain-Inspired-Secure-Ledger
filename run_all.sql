-- Master Setup Script for Blockchain-Inspired Secure Transaction Ledger

-- 1. Initialize environment
\i setup.sql

-- 2. Define Schema
\i schema.sql

-- 3. Load Cryptographic & Logic Functions
\i functions.sql

-- 4. Load Security Triggers & Constraints
\i triggers.sql

-- 5. Create Advanced Explorer Views
\i views.sql

-- 6. Populate Sample Data (Genesis, Mining, Transactions)
\i seed.sql

-- 7. Run Verification Suited
\i verify.sql

-- Show results
SELECT * FROM ledger.explorer;
SELECT * FROM ledger.wallets;
