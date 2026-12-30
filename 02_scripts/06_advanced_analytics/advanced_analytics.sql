/*
==================================================================================
Advanced Analytics
==================================================================================
Purpose:
To diagnose risky loan issues, factors driving risk and risk tier classification
based on data driven empirical measures with statistical correlations.

Author: Rahuldev Veludandi
==================================================================================
*/


--==================================================================================
-- 1. Diagnostic Analytics (to identify & compare important risk factors in loans)
--==================================================================================

SELECT
    loan_status,
    status_code,
    status_desc,
    COUNT(*) AS n, -- Always check sample size before interpreting rates or medians
    
	-- 1. Loan Size, Duration & Pre-Loan Liquidity (A vs. B and C vs. D)
	PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY loan_amount) AS med_loan_amt,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY duration_months) AS med_duration_mos,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY monthly_payment) AS med_monthly_payment,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY preloan_median_balance) AS med_preloan_bal,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY preloan_min_balance) AS med_min_bal,
    ROUND((AVG(had_neg_balance_flag) * 100.0)::NUMERIC, 1) AS pct_had_neg_bal,
	
	-- 2. Cash-Flow Volume, Inflow Volatility & Sanction Interest
	PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY median_monthly_inflow) AS med_monthly_inflow,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY inflow_volatility_cv) AS med_inflow_cv, -- Higher CV = less consistent monthly credits
    ROUND((AVG(CASE WHEN sanction_interest_count > 0 THEN 1.0 ELSE 0.0 END) * 100.0)::NUMERIC, 1) AS pct_with_sanction_int,

	-- 3. Scale-Free Repayment Strain Ratios & Account Tenure
	PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY payment_to_median_inflow_ratio) AS med_pmt_to_inflow,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY payment_to_median_inflow_ratio) AS p25_pmt_to_inflow,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY payment_to_median_inflow_ratio) AS p75_pmt_to_inflow,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY payment_to_median_balance_ratio) AS med_pmt_to_bal,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY payment_to_median_balance_ratio) AS p25_pmt_to_bal,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY payment_to_median_balance_ratio) AS p75_pmt_to_bal,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY account_tenure_months) AS med_account_tenure_mos,
	PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY active_preloan_months) AS med_active_tx_mos

	
FROM gold.fact_loan_analysis
GROUP BY loan_status, status_code, status_desc
ORDER BY loan_status, status_code;



--===============================================================================================================
-- 2. Statistical correlations
--===============================================================================================================
-- Measures how strongly each pre-loan factor correlates with adverse outcomes (B in Completed, D in Running)
-- Reports both Pearson (linear/point-biserial) and Spearman (rank-based, outlier-resistant) correlations

WITH
-- Step 1: Stack all candidate pre-loan factors in long format with the 0/1 adverse outcome (y)
-- Also tag whether each factor is naturally binary ('BINARY') or continuous ('CONTINUOUS')
all_factors AS (
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION AS y, 'Had Negative Balance Flag'  AS factor_name, 'BINARY'  AS factor_type, had_neg_balance_flag::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Had Sanction Interest Flag',     'BINARY',     CASE WHEN sanction_interest_count > 0 THEN 1.0 ELSE 0.0 END AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Sanction Interest Count',        'CONTINUOUS', sanction_interest_count::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Inflow Volatility (CV)',         'CONTINUOUS', inflow_volatility_cv::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Payment / Median Inflow Ratio',  'CONTINUOUS', payment_to_median_inflow_ratio::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Payment / Median Balance Ratio', 'CONTINUOUS', payment_to_median_balance_ratio::DOUBLE PRECISION  AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Loan Amount',                    'CONTINUOUS', loan_amount::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Monthly Payment',                'CONTINUOUS', monthly_payment::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Pre-Loan Median Balance',        'CONTINUOUS', preloan_median_balance::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Median Monthly Inflow',          'CONTINUOUS', median_monthly_inflow::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Pre-Loan Min Balance',          'CONTINUOUS', preloan_min_balance::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Account Tenure (Months)',       'CONTINUOUS', account_tenure_months::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
    UNION ALL
    SELECT loan_status, is_adverse_outcome::DOUBLE PRECISION, 'Active Pre-Loan Months',        'CONTINUOUS', active_preloan_months::DOUBLE PRECISION AS x FROM gold.fact_loan_analysis
),

-- Step 2: Add ranks for Spearman correlation and keep clean non-null rows
ranked_factors AS (
    SELECT
        loan_status,
        factor_name,
        factor_type,
        y,
        x,
        RANK() OVER (PARTITION BY loan_status, factor_name ORDER BY y) AS rank_y,
        RANK() OVER (PARTITION BY loan_status, factor_name ORDER BY x) AS rank_x
    FROM all_factors
    WHERE x IS NOT NULL
)

-- Step 3: Output all coefficients per lifecycle stage
SELECT
    loan_status,
    factor_name,
    factor_type,
    COUNT(*) AS n, -- Sample size per lifecycle stage
    ROUND(CORR(y, x)::NUMERIC, 3) AS point_biserial_coeff,
    ROUND(CORR(rank_y, rank_x)::NUMERIC, 3) AS spearman_coeff,
    CASE
        WHEN factor_type = 'BINARY' AND BOOL_AND(x IN (0.0, 1.0))
            THEN ROUND(CORR(y, x)::NUMERIC, 3)
        ELSE NULL
    END AS phi_coeff
FROM ranked_factors
GROUP BY loan_status, factor_name, factor_type
ORDER BY loan_status, ABS(CORR(rank_y, rank_x)) DESC;




-- ==========================================================================================================================
-- 3. Create Forward-Looking Rule-Based Risk Tier View
-- ==========================================================================================================================
-- Uses Bank Business Rules 
-- (Note: Business Rules are framed reflecting typical real world banking metrics & these aren't provided with the dataset)

DROP VIEW IF EXISTS gold.fact_loan_triage;

CREATE VIEW gold.fact_loan_triage AS
SELECT
    a.*,

    -- 1. Credit-Policy Risk Tier (Pure Behavioral & Affordability Rules)
    CASE
        -- High Risk: Prior cash distress, severe standalone burden,
        --            OR elevated volatility (>= 0.60) compounded by tight ratios
        WHEN (a.had_neg_balance_flag = 1 OR a.sanction_interest_count > 0)
          OR a.payment_to_median_inflow_ratio > 0.40
          OR a.payment_to_median_balance_ratio > 0.50
          OR (
               a.inflow_volatility_cv >= 0.60
               AND (
                    a.payment_to_median_inflow_ratio >= 0.25
                    OR a.payment_to_median_balance_ratio >= 0.20
                   )
             )
            THEN '1 - High Risk'

        -- Moderate Risk: Tighter affordability bands OR noticeable volatility (>= 0.50)
        WHEN a.payment_to_median_inflow_ratio >= 0.30
          OR a.payment_to_median_balance_ratio >= 0.25
          OR a.inflow_volatility_cv >= 0.50
            THEN '2 - Moderate Risk'

        -- Low Risk: Clean history, comfortable ratios, steady inflows (< 0.50 CV)
        ELSE '3 - Low Risk'
    END AS risk_tier,

    -- 2. Primary Triage Reason Code (Aligned to Risk Tier Cutoffs)
    CASE
        WHEN (a.had_neg_balance_flag = 1 OR a.sanction_interest_count > 0)
            THEN 'PRIOR DISTRESS'
        WHEN a.payment_to_median_inflow_ratio > 0.40
          OR a.payment_to_median_balance_ratio > 0.50
            THEN 'SEVERE PAYMENT BURDEN'
        WHEN a.inflow_volatility_cv >= 0.60
         AND (
              a.payment_to_median_inflow_ratio >= 0.25
              OR a.payment_to_median_balance_ratio >= 0.20
             )
            THEN 'VOLATILITY STRAIN'
        WHEN a.payment_to_median_inflow_ratio >= 0.30
          OR a.payment_to_median_balance_ratio >= 0.25
            THEN 'RATIO WATCHLIST'
        WHEN a.inflow_volatility_cv >= 0.50
            THEN 'VOLATILITY WATCH'
        ELSE 'CLEAN BASELINE'
    END AS triage_reason_code,

    -- 3. Data-Quality / Observation Guardrail (Decoupled from Credit Tier)
    CASE
        WHEN a.active_preloan_months < 6
         AND (a.payment_to_median_inflow_ratio > 1.0 OR a.payment_to_median_balance_ratio > 1.0)
            THEN 'THIN HISTORY AND EXTREME RATIO'
        WHEN a.active_preloan_months < 6
            THEN 'THIN HISTORY < 6M'
        WHEN a.payment_to_median_inflow_ratio > 1.0
          OR a.payment_to_median_balance_ratio > 1.0
            THEN 'EXTREME RATIO > 1'
        ELSE ''
    END AS data_quality_flag

FROM gold.fact_loan_analysis a;



-- ===================================================================================
-- 4. Validate Risk Tier Separation Separately for Completed vs. Running
-- ===================================================================================
-- Always displays group size (n) alongside adverse counts and rates

SELECT
    loan_status,
    risk_tier,
    COUNT(*) AS loan_count,
    SUM(is_adverse_outcome) AS adverse_loans,
    ROUND((100.0 * SUM(is_adverse_outcome) / COUNT(*)) :: NUMERIC, 1) AS adverse_rate_pct,
    ROUND((SUM(loan_amount) / 1000000.0) :: NUMERIC, 2) AS total_principal_millions,
    SUM(CASE WHEN data_quality_flag <> 'OK' THEN 1 ELSE 0 END) AS flagged_dq_loans
FROM gold.fact_loan_triage
GROUP BY loan_status, risk_tier
ORDER BY loan_status, risk_tier;




