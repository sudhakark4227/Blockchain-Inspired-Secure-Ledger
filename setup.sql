-- Setup script for Blockchain-Inspired Secure Transaction Ledger
-- Enable pgcrypto for SHA-256 hashing
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Create a dedicated schema for our ledger
CREATE SCHEMA IF NOT EXISTS ledger;
