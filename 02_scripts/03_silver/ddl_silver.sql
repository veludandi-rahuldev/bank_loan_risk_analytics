/*
===============================================================================
DDL Script: Create Silver Tables
===============================================================================
Script Purpose:
    This script creates tables in the 'silver' schema, dropping existing tables
    if they already exist.
      Run this script to create the DDL structure of 'silver' Tables

Author: Rahuldev Veludandi
===============================================================================
*/

--========================================================================
--1. silver.district
--========================================================================

DROP TABLE IF EXISTS silver.district;
CREATE TABLE silver.district (
    district_id               INT, 
    district_name             TEXT, 
    region                    TEXT, 
    inhabitants               INT,
    municipalities_lt_499     INT,
    municipalities_500_1999   INT,
    municipalities_2000_9999  INT,
    municipalities_gt_10000   INT,
    cities_count              INT,
    urban_ratio_pct           REAL,
    avg_salary                REAL,
    unemployment_rate_1995    REAL,
    unemployment_rate_1996    REAL,
    entrepreneurs_per_1000    INT,
    crimes_1995               INT,
    crimes_1996               INT
);


--========================================================================
--2. silver.account
--========================================================================

DROP TABLE IF EXISTS silver.account;
CREATE TABLE silver.account (
    account_id 		   INT, 
    district_id        INT,
    statement_freq     TEXT,
    account_open_date  DATE
);


--========================================================================
--3. silver.client
--========================================================================

DROP TABLE IF EXISTS silver.client;
CREATE TABLE silver.client (
    client_id         INT,
    birth_number_raw  TEXT,
    birth_date        DATE,
    gender            TEXT, -- 'M' or 'F' decoded from birth_number month + 50
    district_id       INT
);


--========================================================================
--4. silver.disp
--========================================================================

DROP TABLE IF EXISTS silver.disp; 
CREATE TABLE silver.disp (
    disp_id    INT ,
    client_id  INT ,
    account_id INT ,
    disp_type  TEXT  -- 'OWNER' or 'DISPONENT'
);


--========================================================================
--5. silver.loan
--========================================================================

DROP TABLE IF EXISTS silver.loan;
CREATE TABLE silver.loan (
    loan_id          INT,
    account_id       INT,
    loan_date        DATE,
    loan_amount      REAL,
    duration_months  INT,
    monthly_payment  REAL,
    status_code      TEXT,
    status_desc      TEXT,
    loan_lifecycle   TEXT  -- 'COMPLETED' (A, B) vs 'RUNNING' (C, D)
);


--========================================================================
--6. silver.order_info
--========================================================================

DROP TABLE IF EXISTS silver.order_info;
CREATE TABLE silver.order_info (
    order_id       INT ,
    account_id     INT ,
    bank_to        TEXT,
    account_to     TEXT,
    order_amount   REAL,
    k_symbol_raw   TEXT,
    order_purpose  TEXT
);


--========================================================================
--7. silver.trans
--========================================================================

DROP TABLE IF EXISTS silver.trans;
CREATE TABLE silver.trans (
    trans_id        BIGINT ,
    account_id      INT ,
    trans_date      DATE ,
    trans_direction TEXT, -- 'INFLOW' or 'OUTFLOW'
    operation_desc  TEXT,
    amount          REAL,
    balance_after   REAL,
    k_symbol_desc   TEXT,
    partner_bank    TEXT,
    partner_account TEXT
);


--========================================================================
--8. silver.card
--========================================================================

DROP TABLE IF EXISTS silver.card;
CREATE TABLE silver.card (
    card_id     INT,
    disp_id     INT,
    card_type   TEXT,
    issued_date DATE
);






