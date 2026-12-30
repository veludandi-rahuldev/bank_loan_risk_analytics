# Czech Bank Loan Risk Analytics

## 1. Project Overview

A clear, practical **Credit Risk & Business Intelligence** report built on historical banking records from the **Berka / PKDD'99 Czech Bank dataset (1993–1998, 682 loans)**.

Instead of relying on an opaque "black-box" credit score that is hard to defend to bank leadership, this project uses **plain, policy-driven traffic-light buckets** (`1 - High Risk`, `2 - Moderate Risk`, `3 - Low Risk`) based on how an applicant managed their account *before* the loan was issued.

## 2. What Business Problem Does This Solve?

When someone applies for a loan, a lender needs a fast, consistent way to judge repayment strain before committing capital.

By checking only **pre-loan account behavior** (`Transaction Date < Loan Date`)—so future outcomes never leak into the triage rules—credit teams can separate straightforward approvals from applications that need extra documents, adjusted terms, or human review.

## 3. Project Workflow

Here is how the data moves from raw files to the final executive view:

![Project Workflow](05_images/workflow.png)

## 4. Project Highlights

The portfolio covers **682 loans** (**103.27M CZK** total in the triage view), keeping **Completed loans (`n = 234`, 22.97M CZK)** separate from **Running/Active loans (`n = 448`, 80.30M CZK)** so settled defaults never blur with open balances.

### Step 1: Factors Tested & Kept

Before locking the triage rules, pre-loan indicators were checked for how strongly they tracked with loan trouble (`φ` for yes/no flags, `ρ` Spearman rank for skewed numbers, and `r` point-biserial):

| Pre-Loan Factor Tested | Correlation (Completed / Running) | Kept for Risk Rules? | Plain-English Reason |
| :--- | :--- | :---: | :--- |
| **Negative Balance Flag** (`had_neg_balance_flag`) | φ = **0.481 / 0.630** | **Yes (Core)** | Past overdrafts are one of the strongest warning signs of later cash stress. |
| **Sanction Interest Flag** (`sanction_interest_count`) | φ = **0.412 / 0.593** | **Yes (Core)** | Paying penalty interest before borrowing signals recurring account strain. |
| **Payment / Median Balance Ratio** (`PB`) | ρ = **0.232 / 0.251** (r = 0.313 / 0.336) | **Yes (Core)** | Shows how much of a borrower's typical cash cushion one payment takes. |
| **Inflow Volatility (`CV`)** (`inflow_volatility_cv`) | ρ = **0.240 / 0.203** | **Yes (Core)** | Captures bumpy, unpredictable monthly deposits that make fixed payments harder. |
| **Payment / Median Inflow Ratio** (`PI`) | ρ = **0.182 / 0.209** | **Yes (Core)** | Measures monthly payment pressure against typical money coming in. |
| Raw Loan Amount / Monthly Payment | ρ = 0.167 / 0.182 (Amount) | *Secondary only* | Bigger loans matter, but **ratios** show true affordability better. |
| Raw Balance / Monthly Inflow Levels | ρ = −0.173 / −0.168 (Balance) | *No (standalone)* | Larger balances help modestly, but comparing against the payment is more useful. |
| Account Tenure / Active Months | ρ = −0.172 / −0.011 | *Guardrail only* | Inconsistent across stages, so used in `data_quality_flag` (`< 6 months`) instead of penalizing credit tiers. |

### Step 2: Core Takeaways

* **Past cash trouble is the loudest signal:** Overdrafts and penalty interest before origination strongly track with later trouble.
* **Payment pressure beats raw loan size:** Comparing the monthly installment to typical inflows and balances travels better across loan sizes than raw CZK amounts alone.
* **Bumpy deposits compound risk:** Unsteady inflows make fixed monthly payments harder to absorb—especially when paired with tight ratios.
* **Policy cutoffs replaced cohort medians:** Earlier portfolio-median benchmarks (`0.09` balance, `0.17` inflow) and the `CV >= 0.75` cutoff were retired in favor of retail-style rules (`0.30` / `0.40` inflow, `0.25` / `0.50` balance, and `0.50` / `0.60` volatility), fixing the earlier Running Moderate-vs-Low inversion and clearing `n >= 50` in every bucket.

## 5. How the 3-Tier Risk System Works

Every loan in `gold.fact_loan_triage` receives a **risk tier**, a **main reason tag** (`PRIOR DISTRESS` → `SEVERE PAYMENT BURDEN` → `VOLATILITY STRAIN` → `RATIO WATCHLIST` → `VOLATILITY WATCH` → `CLEAN BASELINE`), and a separate **data-check flag** (`< 6M` history or `> 1.0` ratio):

| Risk Tier | Plain-English Rule | Completed (`n = 234`) | Running (`n = 448`) |
| :--- | :--- | :--- | :--- |
| **1 - High Risk** | Past overdraft/penalty fees, payment over **40%** of typical inflows or **50%** of typical balance (< 2 months cushion), or choppy deposits (`CV ≥ 0.60`) paired with tight ratios. | **30.4% Adverse** (`17/56` · 7.19M) | **30.0% Adverse** (`33/110` · 27.91M) |
| **2 - Moderate Risk** | Not High Risk, but payments take **30%–40%** of inflows or **25%–50%** of balance (2–4 months cushion), or deposits are noticeably bumpy (`CV ≥ 0.50`). | **14.1% Adverse** (`11/78` · 8.02M) | **6.3% Adverse** (`8/127` · 21.62M) |
| **3 - Low Risk** | Clean pre-loan conduct, comfortable payments (`PI < 0.30`, `PB < 0.25`), 4+ months of cushion, and steady deposits (`CV < 0.50`). | **3.0% Adverse** (`3/100` · 7.75M) | **1.9% Adverse** (`4/211` · 30.77M) |

* **Key Takeaway:** High and Moderate Risk together capture **90.3%** of adverse Completed loans (`28/31`) and **91.1%** of adverse Running loans (`41/45`), with High Risk alone isolating **73.3%** (`33/45`) of Running adverse loans.

## 6. Power BI Dashboard

Two pages support executive summaries and analyst queues:

1. **Executive Overview:** Shows portfolio totals, trends over time, regional distribution, and the lifecycle risk matrix.

![Executive Overview](06_dashboard/executive_overview.png)
* *Note on `Loan Growth`:* Displays `--` when `Year = All` because year-over-year growth only applies to a single selected year.

2. **Loan Risk Analytics:** Highlights pre-loan strain drivers, a **Repayment Strain Quadrant** scatter plot, median comparisons by outcome, and a borrower-level review table.

![Loan Risk Analytics](06_dashboard/loan_risk_analytics.png)
* *(Full DAX measure documentation is available in `dax.md` inside the `06_dashboard` folder.)*

## 7. Practical Recommendations

* **Review High Risk manually:** Do not auto-approve applicants with past overdrafts, heavy payments, or bumpy income; ask for proof, collateral, or a smaller loan.
* **Adjust terms for Moderate Risk:** Offer longer timelines to lower monthly payments, or check several months of income before approving.
* **Fast-track Low Risk:** Approve clean, steady borrowers quickly to save time.
* **Check thin histories:** Always ask for outside pay stubs if an account is under **6 months** old or looks unusually stretched.
* **Call active High-Risk borrowers early:** Reach out to the **110 active High-Risk loans (`27.91M CZK`)** first to offer help before they miss payments.
* **Update rules regularly:** Keep a human in charge of final decisions, and re-test these cutoffs on recent bank data every few months.

## 8. Important Limitations

* **Historical data:** The Berka dataset reflects 1990s Czech banking (`1993–1998`), so these cutoffs are starting benchmarks—not permanent universal rules.
* **Incomplete financial picture:** Account inflows are not verified after-tax pay minus outside bills, and external credit-bureau scores or collateral values are not in the dataset.
* **Small-sample check:** All six lifecycle-by-tier buckets now have at least **56 loans**, removing the earlier `n < 50` warnings, though a small number of adverse loans still slip into Low Risk (`3` Completed, `4` Running).
* **Decision-support only:** This triage layer helps human reviewers prioritize—it is not an automatic rejection engine.

## 9. Dataset & Attribution

* **Note:** Created by Rahuldev Veludandi as a personal portfolio project to demonstrate analytical skills. Feel free to view, explore, download, test, or learn from the repository; please do not re-upload or claim these files as your own.
* The source dataset (**BERKA**) is provided under the MIT license.

## 10. Tools & Author

* **Tools Used:** PostgreSQL • SQL • Statistics • Power BI (DAX / Star Schema / Power Query) • Excel
* **Author:** Rahuldev Veludandi (Data Analyst)
* **GitHub:** [github.com/veludandi-rahuldev](https://github.com/veludandi-rahuldev)
* **LinkedIn:** [linkedin.com/in/rahuldev-v](https://linkedin.com/in/rahuldev-v)
* **Email:** veludandirahul@gmail.com