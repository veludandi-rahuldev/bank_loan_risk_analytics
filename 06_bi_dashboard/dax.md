# Power BI DAX Measures & Data Model Reference

This document catalogs the DAX measures and calculated date table used in the **Czech Bank Loan Risk Analytics** Power BI report (`gold.fact_loan_triage` + `dim_date`).

---

## 1. Calculated Date Table

Because the raw Berka dataset does not include a calendar table, `dim_date` is generated dynamically inside Power BI spanning the full calendar years of the loan origination dates (`loan_date`).

> **Model Setup:** Mark `dim_date` as a **Date Table** using the `Date` column, and relate `dim_date[Date]` (1) → `'gold fact_loan_triage'[loan_date]` (*).

```dax
dim_date = 
VAR min_date = MIN('gold fact_loan_triage'[loan_date])
VAR max_date = MAX('gold fact_loan_triage'[loan_date])
RETURN
ADDCOLUMNS(
    CALENDAR(
        DATE(YEAR(min_date), 1, 1),
        DATE(YEAR(max_date), 12, 31)
    ),
    "Year", YEAR([Date]),
    "Quarter", "Q" & QUARTER([Date]),
    "Quarter Num", QUARTER([Date]),
    "Year-Quarter", YEAR([Date]) & "-Q" & QUARTER([Date]),
    "Month Num", MONTH([Date]),
    "Month Name", FORMAT([Date], "MMM"),
    "Year-Month", FORMAT([Date], "YYYY-MM")
)
```

---

## 2. Core Portfolio Measures

Basic counts, adverse outcome metrics, and total principal exposure (CZK).

### `loan_count`
Total number of loans in the current filter context.
```dax
loan_count = COUNT('gold fact_loan_triage'[loan_id])
```

### `adverse_loan_count`
Count of loans with an adverse outcome (`is_adverse_outcome = 1`, covering `B: Finished – Unpaid` and `D: Running – In Debt`).
```dax
adverse_loan_count = CALCULATE([loan_count], 'gold fact_loan_triage'[is_adverse_outcome] = 1)
```

### `adverse_rate`
Percentage of loans resulting in an adverse outcome. *(Format: `0.0%` or `0.00%`)*
```dax
adverse_rate = DIVIDE([adverse_loan_count], [loan_count])
```

### `loan_principal`
Total granted loan principal amount in CZK. *(Format: Currency / `#,0` or abbreviated with `CZK` label)*
```dax
loan_principal = SUM('gold fact_loan_triage'[loan_amount])
```

---

## 3. Time Intelligence & Growth Measures

Year-over-year origination tracking anchored to `dim_date[Date]`.

### `loan_count_py`
Prior-year loan count shifted back by one year using `SAMEPERIODLASTYEAR`.
```dax
loan_count_py = CALCULATE([loan_count], SAMEPERIODLASTYEAR(dim_date[Date]))
```

### `yoy_loan_growth`
Year-over-year percentage change in loan count. Includes a single-year guard (`HASONEVALUE`) so multi-year/unfiltered views (`Year = All`) safely return blank (`--` in the KPI card) rather than a misleading overlapping-range percentage. *(Format: `+0.0%;-0.0%;0.0%`)*
```dax
yoy_loan_growth = 
VAR is_single_yr = HASONEVALUE(dim_date[Year])
VAR current_yr_loans = [loan_count]
VAR prev_yr_loans = [loan_count_py]
RETURN
    IF(
        is_single_yr && NOT ISBLANK(prev_yr_loans) && prev_yr_loans > 0,
        DIVIDE(current_yr_loans - prev_yr_loans, prev_yr_loans)
    )
```

---

## 4. Pre-Loan Risk Driver Medians

Scale-free repayment strain and cash-flow volatility benchmarks computed using medians to resist extreme right-skewed outliers.

### `med_inflow_volatility_cv`
Median coefficient of variation (CV) of monthly pre-loan inflows.
```dax
med_inflow_volatility_cv = MEDIAN('gold fact_loan_triage'[inflow_volatility_cv])
```

### `med_payment_to_balance_ratio`
Median ratio of scheduled monthly payment to pre-loan median account balance.
```dax
med_payment_to_balance_ratio = MEDIAN('gold fact_loan_triage'[payment_to_median_balance_ratio])
```

### `med_payment_to_inflow_ratio`
Median ratio of scheduled monthly payment to pre-loan median monthly inflow.
```dax
med_payment_to_inflow_ratio = MEDIAN('gold fact_loan_triage'[payment_to_median_inflow_ratio])
```

---

## 5. Risk Exposure Measures

Principal concentration across elevated risk tiers (`1 - High Risk` and `2 - Moderate Risk`).

### `principal_at_high_moderate_risk`
Total principal (CZK) held by loans classified in `1 - High Risk` or `2 - Moderate Risk`.
```dax
principal_at_high_moderate_risk = 
CALCULATE(
    SUM('gold fact_loan_triage'[loan_amount]),
    'gold fact_loan_triage'[risk_tier] IN {"1 - High Risk", "2 - Moderate Risk"}
)
```

### `percent_principal_at_risk`
Share of total portfolio principal sitting in `1 - High Risk` or `2 - Moderate Risk`. *(Format: `0.0%`)*
```dax
percent_principal_at_risk = DIVIDE([principal_at_high_moderate_risk], [loan_principal])
```

---

## Summary Table

| # | Name | Type | Description |
| :--- | :--- | :--- | :--- |
| 1 | `dim_date` | Table | Dynamic calendar table spanning `loan_date` years |
| 2 | `loan_count` | Measure | Total loan count |
| 3 | `adverse_loan_count` | Measure | Count of adverse loans (`is_adverse_outcome = 1`) |
| 4 | `adverse_rate` | Measure | Share of loans with adverse outcomes |
| 5 | `loan_principal` | Measure | Total loan principal (CZK) |
| 6 | `loan_count_py` | Measure | Prior-year loan count |
| 7 | `yoy_loan_growth` | Measure | Guarded YoY loan growth % (single-year only) |
| 8 | `med_inflow_volatility_cv` | Measure | Median pre-loan inflow volatility (CV) |
| 9 | `med_payment_to_balance_ratio` | Measure | Median payment-to-balance ratio |
| 10 | `med_payment_to_inflow_ratio` | Measure | Median payment-to-inflow ratio |
| 11 | `principal_at_high_moderate_risk` | Measure | Principal in High + Moderate risk tiers (CZK) |
| 12 | `percent_principal_at_risk` | Measure | % of total principal in High + Moderate risk tiers |