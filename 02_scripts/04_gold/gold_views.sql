/*
===============================================================================
DDL Script: Create Gold Views
===============================================================================
Script Purpose:
    This script creates views for the Gold layer in the data warehouse.
    The Gold layer represents the final dimension and fact tables (Star Schema)

    Each view performs transformations and combines data from the Silver layer
    to produce a clean, enriched, and business-ready dataset.

Usage:
    - These views can be queried directly for analytics and reporting.

Author: Rahuldev Veludandi
===============================================================================
*/


--================================================================================================
-- 1. Regional lookup table (kept separate to avoid repeating demographic columns across loans)
--================================================================================================

DROP VIEW IF EXISTS gold.dim_district;
CREATE VIEW gold.dim_district AS
SELECT
    district_id,
    district_name,
    region,
    inhabitants,
    cities_count,
    urban_ratio_pct,
    avg_salary,
    unemployment_rate_1995,
    unemployment_rate_1996,
    entrepreneurs_per_1000,
    crimes_1995,
    crimes_1996
FROM silver.district;



--===========================================================================================================
-- 2. Aggregates pre-loan transactions by calendar month so later volatility metrics weight months equally
--===========================================================================================================

DROP VIEW IF EXISTS gold.bridge_preloan_monthly;
CREATE VIEW gold.bridge_preloan_monthly AS
WITH preloan_tx AS (
    SELECT
        l.loan_id,
        l.account_id,
        DATE_TRUNC('month', t.trans_date)::DATE AS tx_month,
        t.trans_direction,
        t.amount
    FROM silver.loan l
    JOIN silver.trans t
        ON l.account_id = t.account_id
        AND t.trans_date < l.loan_date -- Strict cutoff prevents post-loan and post-default leakage
)
SELECT
    loan_id,
    account_id,
    tx_month,
    SUM(CASE WHEN trans_direction = 'Inflow'  THEN amount ELSE 0 END) AS monthly_inflow,
    SUM(CASE WHEN trans_direction = 'Outflow' THEN amount ELSE 0 END) AS monthly_outflow,
    COUNT(*) AS monthly_tx_count
FROM preloan_tx
GROUP BY loan_id, account_id, tx_month;



--================================================================================================
-- 3. Aggregating useful data across tables & keeping it in gold.fact_loan_analysis
--================================================================================================

DROP VIEW IF EXISTS gold.fact_loan_analysis;
CREATE VIEW gold.fact_loan_analysis AS
WITH loan_owner AS (
    -- Filter to OWNER only so secondary account users (DISPONENT) never duplicate loan rows
    SELECT
        d.account_id,       
        c.client_id,
        c.birth_date,
        c.gender,
        c.district_id AS client_district_id
    FROM silver.disp d
    JOIN silver.client c
        ON d.client_id = c.client_id
    WHERE d.disp_type = 'Owner'
),
preloan_tx_stats AS (
    -- Transaction-level liquidity and overdraft indicators strictly before loan_date
    SELECT
        l.loan_id,
        COUNT(t.trans_id) AS preloan_tx_count,
        MIN(t.trans_date) AS first_preloan_tx_date,
        MAX(t.trans_date) AS last_preloan_tx_date,
        ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY t.balance_after) :: NUMERIC, 2) AS preloan_median_balance,
        ROUND(PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY t.balance_after) :: NUMERIC, 2) AS preloan_p25_balance,
        MIN(t.balance_after) AS preloan_min_balance,
        COUNT(*) FILTER (WHERE t.balance_after < 0) AS neg_balance_tx_count,
        COUNT(*) FILTER (WHERE t.k_symbol_desc = 'Sanction Interest (Negative Balance)') AS sanction_interest_count
    FROM silver.loan l
    JOIN silver.trans t
        ON l.account_id = t.account_id
        AND t.trans_date < l.loan_date
    GROUP BY l.loan_id
),
preloan_monthly_stats AS (
    -- Month-level cash flow and consistency metrics (CV = std dev / mean inflow)
    SELECT
        loan_id,
        COUNT(*) AS active_preloan_months,
        ROUND(AVG(monthly_inflow) :: NUMERIC, 2) AS avg_monthly_inflow,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY monthly_inflow) AS median_monthly_inflow ,
        ROUND(AVG(monthly_outflow) :: NUMERIC, 2) AS avg_monthly_outflow,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY monthly_outflow) AS median_monthly_outflow,
        ROUND(
            (STDDEV_SAMP(monthly_inflow) / NULLIF(AVG(monthly_inflow), 0)) :: NUMERIC,
            3
        ) AS inflow_volatility_cv
    FROM gold.bridge_preloan_monthly
    GROUP BY loan_id
),
order_summary AS (
    -- Standing orders represent scheduled instructions, not confirmed executions
    SELECT
        account_id,
        COUNT(*) AS standing_order_count,
        SUM(order_amount) AS total_standing_order_amount
    FROM silver.order_info
    GROUP BY account_id
)

SELECT
    l.loan_id,
    l.account_id,
    lo.client_id,
    a.district_id AS branch_district_id,
    lo.client_district_id,
    l.loan_date,
    l.loan_amount,
    l.duration_months,
    l.monthly_payment,
    l.status_code,
    l.status_desc,
    -- Separate completed vs. running loans so outcomes at different stages are not mixed
    CASE
        WHEN l.status_code IN ('A', 'B') THEN 'Completed'
        WHEN l.status_code IN ('C', 'D') THEN 'Running'
        ELSE 'Unknown'
    END AS loan_status,
    CASE
        WHEN l.status_code IN ('B', 'D') THEN 1
        ELSE 0
    END AS is_adverse_outcome,
    lo.gender AS owner_gender,
    EXTRACT(YEAR FROM AGE(l.loan_date, lo.birth_date))::INT AS owner_age_at_loan,
    (l.loan_date - a.account_open_date) AS account_tenure_days,
    ROUND((l.loan_date - a.account_open_date) / 30, 1) AS account_tenure_months,
    tx.preloan_tx_count,
    ms.active_preloan_months,
    ROUND(tx.preloan_median_balance::NUMERIC, 2) AS preloan_median_balance,
    ROUND(tx.preloan_p25_balance::NUMERIC, 2) AS preloan_p25_balance,
    tx.preloan_min_balance,
    tx.neg_balance_tx_count,
    CASE WHEN tx.neg_balance_tx_count > 0 THEN 1 ELSE 0 END AS had_neg_balance_flag,
    tx.sanction_interest_count,
    ms.avg_monthly_inflow,
    ROUND(ms.median_monthly_inflow::NUMERIC, 2) AS median_monthly_inflow,
    ms.avg_monthly_outflow,
    ROUND(ms.median_monthly_outflow::NUMERIC, 2) AS median_monthly_outflow,
    ms.inflow_volatility_cv,
    -- NULLIF guards against divide-by-zero when median monthly inflow is zero
    ROUND((l.monthly_payment / NULLIF(ms.median_monthly_inflow, 0)) :: NUMERIC, 2)  AS payment_to_median_inflow_ratio,
    ROUND((l.monthly_payment / NULLIF(tx.preloan_median_balance, 0)) :: NUMERIC, 2) AS payment_to_median_balance_ratio,
    COALESCE(os.standing_order_count, 0) AS standing_order_count,
    COALESCE(os.total_standing_order_amount, 0) AS total_standing_order_amount
FROM silver.loan l
JOIN silver.account a
    ON l.account_id = a.account_id
JOIN loan_owner lo
    ON l.account_id = lo.account_id
LEFT JOIN preloan_tx_stats tx
    ON l.loan_id = tx.loan_id
LEFT JOIN preloan_monthly_stats ms
    ON l.loan_id = ms.loan_id
LEFT JOIN order_summary os
    ON l.account_id = os.account_id;



--=======================================================
-- 4. Quick Gold Quality Check
--=======================================================

-- Check for no. of records
-- Expected: 682

SELECT COUNT(*) FROM gold.fact_loan_analysis;