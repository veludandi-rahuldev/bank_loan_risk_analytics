/*
===============================================================================
Exploratory Data Analysis (EDA)
===============================================================================
Purpose:
To understand data, distributions, etc and for gold layer building & 
further advanced analytics.

Author: Rahuldev Veludandi
===============================================================================
*/



-------------------------------------------------------------------------------------------------
-- A. Pre gold EDA - to be performed after silver layer & before gold layer creation.
-------------------------------------------------------------------------------------------------


--=======================================================================
-- 1. Silver layer tables + quick Data sufficiency checks
--=======================================================================

-- Total rows imported for each table
/*
Expectation:
"account"		4500
"card"			892
"client"		5369
"disp"			5369
"district"		77
"loan"			682
"order_info"	6471
"trans"			1056320
*/

SELECT 'account' AS table_name, COUNT(*) AS row_count FROM silver.account 
UNION ALL 
SELECT 'card', COUNT(*) FROM silver.card
UNION ALL 
SELECT 'client', COUNT(*) FROM silver.client
UNION ALL 
SELECT 'disp', COUNT(*) FROM silver.disp
UNION ALL 
SELECT 'district', COUNT(*) FROM silver.district
UNION ALL 
SELECT 'loan', COUNT(*) FROM silver.loan
UNION ALL 
SELECT 'order_info', COUNT(*) FROM silver.order_info
UNION ALL 
SELECT 'trans', COUNT(*) FROM silver.trans;



--=======================================================================
-- 2. Evaluating Tables & Structures
--=======================================================================

SELECT * FROM silver.account;

SELECT * FROM silver.card;

SELECT * FROM silver.client;

SELECT * FROM silver.disp;

SELECT * FROM silver.district;

SELECT * FROM silver.loan;

SELECT * FROM silver.order_info;

SELECT * FROM silver.trans;



--============================================================================
-- 3. How are the loans split across Completed (A, B) vs. Running (C, D)?
--============================================================================
-- Expectation: 203, 31, 403, 45 resp. for A, B, C, D

SELECT
    loan_lifecycle,
    status_code,
    status_desc,
    COUNT(*) AS loan_count
FROM silver.loan
GROUP BY 1, 2, 3
ORDER BY 1, 2;



--=======================================================================
-- 4. Does every loan account have exactly 1 OWNER?
--=======================================================================
-- Expectation: Yes

SELECT
    owner_cnt,
    COUNT(*) AS loan_accounts
FROM (
    SELECT l.account_id, COUNT(d.disp_id) AS owner_cnt
    FROM silver.loan l
    LEFT JOIN silver.disp d
        ON l.account_id = d.account_id
        AND d.disp_type = 'Owner'
    GROUP BY l.account_id
) sub
GROUP BY owner_cnt;



--========================================================================================
-- 5. Does every loan have transactions before loan_date, and how much history exists?
--========================================================================================
-- Expectaton: Yes, all accounts have preloan transaction history

SELECT
    COUNT(*) AS total_loans,
    COUNT(*) FILTER (WHERE pre_tx_cnt = 0) AS zero_preloan_tx,
    MIN(pre_tx_cnt) AS min_tx,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY pre_tx_cnt) AS median_tx,
    MAX(pre_tx_cnt) AS max_tx
FROM (
    SELECT l.loan_id, COUNT(t.trans_id) AS pre_tx_cnt
    FROM silver.loan l
    LEFT JOIN silver.trans t
        ON l.account_id = t.account_id
        AND t.trans_date < l.loan_date
    GROUP BY l.loan_id
) sub;



-------------------------------------------------------------------------------
-- B. For understanding data, distributions, etc form gold layer
-------------------------------------------------------------------------------

--========================================================================================================
-- 6. Portfolio & Outcome Baseline (A, B, C, D + Completed vs. Running)
--========================================================================================================
-- Establishes exact denominators (n) and original loan volume across finished outcomes (A vs. B)
-- and active loans (C vs. D) so we never mix unlike repayment stages or over-read small adverse counts.

SELECT
    loan_status,
    status_code,
    status_desc,
    COUNT(*) AS loan_count,
    ROUND(
        (COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY loan_status))::NUMERIC,
        1
    ) AS pct_within_status, -- Share within Completed or Running status rather than overall mix
    SUM(loan_amount::NUMERIC) AS total_original_loan_amount
FROM gold.fact_loan_analysis
GROUP BY loan_status, status_code, status_desc
ORDER BY loan_status, status_code;



--========================================================================================================
-- 7. Loan Terms & Skew (loan_amount, duration_months, monthly_payment)
--========================================================================================================
-- Financial amounts are often right-skewed by large loans. Comparing mean vs. median, P25/P75 (IQR),
-- and min/max shows typical borrower commitments without letting outliers distort the baseline.

SELECT
    -- Loan principal distribution
    ROUND(AVG(loan_amount)::NUMERIC, 2) AS avg_loan_amount,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY loan_amount) AS med_loan_amount,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY loan_amount) AS p25_loan_amount,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY loan_amount) AS p75_loan_amount,
    MIN(loan_amount) AS min_loan_amount,
    MAX(loan_amount) AS max_loan_amount,

    -- Monthly payment distribution
    ROUND(AVG(monthly_payment)::NUMERIC, 2) AS avg_monthly_payment,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY monthly_payment) AS med_monthly_payment,

    -- Duration distribution
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY duration_months) AS med_duration_months
FROM gold.fact_loan_analysis;



--==================================================================================================================
-- 8. Pre-Loan Tenure & Observation Depth
--==================================================================================================================
-- Borrowers with only a couple of pre-loan months have less observable history.
-- Checking tenure and active pre-loan months tells us how uneven observation windows are before we compare groups.

SELECT
    COUNT(*) AS total_loans,

    -- Account tenure before loan grant
    MIN(account_tenure_months) AS min_tenure_months,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY account_tenure_months) AS med_tenure_months,
    MAX(account_tenure_months) AS max_tenure_months,

    -- Active transaction months before the loan
    MIN(active_preloan_months) AS min_active_months,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY active_preloan_months) AS med_active_months,
    COUNT(*) FILTER (WHERE active_preloan_months < 6) AS loans_lt_6_active_months
FROM gold.fact_loan_analysis;



--========================================================================================================
-- 9. Pre-Loan Liquidity, Cash Flow & Strain Distributions
--========================================================================================================
-- Reveals balance cushions, negative-balance/sanction frequency, inflow consistency, and
-- payment-to-inflow/balance ratios—while flagging NULL or zero values that need care in comparisons.

SELECT
    -- Pre-loan balance cushion (using each loan's individual median balance)
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY preloan_median_balance)::NUMERIC AS p25_med_balance,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY preloan_median_balance) AS p50_med_balance,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY preloan_median_balance) AS p75_med_balance,

    -- Negative balance & sanction interest exposure
    COUNT(*) FILTER (WHERE had_neg_balance_flag = 1) AS loans_with_neg_balance,
    COUNT(*) FILTER (WHERE sanction_interest_count > 0) AS loans_with_sanction_interest,

    -- Cash-flow consistency & scale-free payment burden ratios
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY inflow_volatility_cv) AS med_inflow_cv,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY payment_to_median_inflow_ratio) AS med_pmt_to_inflow,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY payment_to_median_balance_ratio) AS med_pmt_to_bal,

    -- Check missing/zero denominators in key ratios
    COUNT(*) FILTER (WHERE payment_to_median_inflow_ratio IS NULL) AS null_pmt_to_inflow_cnt,
    COUNT(*) FILTER (WHERE payment_to_median_balance_ratio IS NULL) AS null_pmt_to_bal_cnt
FROM gold.fact_loan_analysis;



--========================================================================================================
-- 10. Missingness & Edge-Case Scan Across Key Analytical Columns
--========================================================================================================
-- Confirms whether any engineered features have unexpected NULLs (for example, an account with
-- transactions in only 1 month has STDDEV_SAMP = NULL, making inflow_volatility_cv NULL).

SELECT
    COUNT(*) AS total_loans,
    COUNT(*) FILTER (WHERE preloan_median_balance IS NULL) AS null_med_balance,
    COUNT(*) FILTER (WHERE median_monthly_inflow IS NULL) AS null_med_inflow,
    COUNT(*) FILTER (WHERE inflow_volatility_cv IS NULL) AS null_volatility_cv, -- Expected when active_preloan_months < 2
    COUNT(*) FILTER (WHERE payment_to_median_balance_ratio IS NULL) AS null_pmt_to_bal
FROM gold.fact_loan_analysis;

