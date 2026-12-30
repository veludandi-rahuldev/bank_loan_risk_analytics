/*
===============================================================================
DDL Script: Create Bronze Tables
===============================================================================
Script Purpose:
    This script creates tables in the 'bronze' schema.
    Run this script to create DDL structure of 'bronze' Tables

Author: 
Rahuldev Veludandi
===============================================================================
*/

--=============================================================================
-- 1. Account
--=============================================================================

CREATE TABLE IF NOT EXISTS bronze.account (
    account_id   TEXT,
    district_id  TEXT, -- Branch district (maps to district.a1)
    frequency    TEXT, -- Statement issuance frequency (Czech codes)
    date         TEXT  -- Account creation date (YYMMDD)
);


--=============================================================================
-- 2. Client
--=============================================================================

CREATE TABLE IF NOT EXISTS bronze.client (
    client_id    TEXT,
    birth_number TEXT, -- YYMMDD for males; YYMM+50DD for females
    district_id  TEXT  -- Client residential district (maps to district.a1)
);


--=============================================================================
-- 3. Disposition (Bridge between client and account)
--=============================================================================

CREATE TABLE IF NOT EXISTS bronze.disp (
    disp_id      TEXT,
    client_id    TEXT,
    account_id   TEXT,
    type         TEXT  -- 'OWNER' vs 'DISPONENT' (only OWNER can take loans/orders)
);


--=============================================================================
-- 4. Loan
--=============================================================================

CREATE TABLE IF NOT EXISTS bronze.loan (
    loan_id      TEXT,
    account_id   TEXT,
    date         TEXT, -- Loan grant date (YYMMDD)
    amount       TEXT,
    duration     TEXT, -- Duration in months
    payments     TEXT, -- Monthly payment amount
    status       TEXT  -- A: finished paid, B: finished unpaid, C: running OK, D: running in debt
);


--=============================================================================
-- 5. Permanent Orders (named order_info to avoid SQL reserved keyword)
--=============================================================================

CREATE TABLE IF NOT EXISTS bronze.order_info (
    order_id     TEXT,
    account_id   TEXT,
    bank_to      TEXT,
    account_to   TEXT,
    amount       TEXT,
    k_symbol     TEXT  -- Payment order's purpose/characterization (insurance, household, leasing, loan)
);


--=============================================================================
-- 6. Transactions
--=============================================================================

CREATE TABLE IF NOT EXISTS bronze.trans (
    trans_id     TEXT,
    account_id   TEXT,
    date         TEXT, -- Transaction date (YYMMDD)
    type         TEXT, -- PRIJEM (credit/inflow) vs VYDAJ (withdrawal/outflow)
    operation    TEXT, -- Transaction mode (cash, remittance, card withdrawal, etc.)
    amount       TEXT,
    balance      TEXT, -- Running account balance after transaction
    k_symbol     TEXT, -- Characterization (interest, sanction interest, pension, etc.)
    bank         TEXT, -- Bank of the partner
    account      TEXT  -- Partner account number
);


--=============================================================================
-- 7. Credit Cards
--=============================================================================

CREATE TABLE IF NOT EXISTS bronze.card (
    card_id      TEXT,
    disp_id      TEXT, -- Links to disp.disp_id (not directly to account_id)
    type         TEXT, -- classic, junior, gold
    issued       TEXT  -- Issue date (YYMMDD 00:00:00)
);


--=============================================================================
-- 8. District (A1 to A10 demographic & urbanization indicators)
--=============================================================================

CREATE TABLE IF NOT EXISTS bronze.district (
    a1           TEXT, -- District ID
    a2           TEXT, -- District name
    a3           TEXT, -- Region
    a4           TEXT, -- Number of inhabitants
    a5           TEXT, -- Municipalities with inhabitants < 499
    a6           TEXT, -- Municipalities with inhabitants 500 - 1,999
    a7           TEXT, -- Municipalities with inhabitants 2,000 - 9,999
    a8           TEXT, -- Municipalities with inhabitants > 10,000
    a9           TEXT, -- Number of cities
    a10          TEXT, -- Ratio of urban inhabitants
    a11          TEXT, -- Average salary
    a12          TEXT, -- Unemployment rate in 1995
    a13          TEXT, -- Unemployment rate in 1996
    a14          TEXT, -- Entrepreneurs per 1,000 inhabitants
    a15          TEXT, -- Crimes committed in 1995
    a16          TEXT  -- Crimes committed in 1996
);






