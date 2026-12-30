# Czech Bank Loan Risk Analytics

## 1. Project Overview

A practical, easy-to-understand **Credit Risk & Business Intelligence** project built using historical banking data from the **Berka / PKDD'99 Czech Bank dataset (1993–1998, 682 loans)**.

Instead of using complicated "black-box" AI models that are hard to explain to bank managers, this project builds a **simple, transparent traffic-light system** (High, Moderate, and Low Risk) that checks how a customer managed their bank account *before* they ever got a loan.

## 2. What Business Problem Does This Solve?

When a customer applies for a loan, a bank wants to answer one question: **"Will this person be able to pay us back comfortably?"**

By looking strictly at **past account behavior before the loan date** (`Transaction Date < Loan Date`)—so we don't cheat by peeking at the future—this project helps loan officers quickly spot which applications need a careful human review and which ones can move forward smoothly.

## 3. Project Workflow

![Project Workflow](05_images/workflow.png)

## 4. Project Highlights

The portfolio covers **682 loans** (**103.27M CZK** total in the triage view), keeping **Completed loans (`n = 234`, 22.97M CZK)** separate from **Running/Active loans (`n = 448`, 80.30M CZK)** so settled defaults never blur with open balances.

### Step 1: Factors Tested & Kept

Before locking the triage rules, pre-loan risk indicators were checked for how strongly they tracked with loan trouble (`φ` for yes/no flags, `ρ` Spearman rank for skewed numbers, and `r` point-biserial):

| Pre-Loan Factor Tested | Correlation (Completed / Running) | Kept for Risk Rules? | Plain-English Reason |
| :--- | :--- | :---: | :--- |
| **Negative Balance Flag** (`had_neg_balance_flag`) | φ = **0.481 / 0.630** | **Yes (Core)** | Strongest warning sign—past overdrafts strongly link to future debt. |
| **Sanction Interest Flag** (`sanction_interest_count`) | φ = **0.412 / 0.593** | **Yes (Core)** | Paying penalty interest before a loan is a major red flag for cash stress. |
| **Payment / Median Balance Ratio** (`PB`) | ρ = **0.232 / 0.251** (r = 0.313 / 0.336) | **Yes (Core)** | Shows how heavy the monthly payment is relative to the borrower's cash cushion. |
| **Inflow Volatility (`CV`)** (`inflow_volatility_cv`) | ρ = **0.240 / 0.203** | **Yes (Core)** | Captures bumpy, unpredictable monthly deposits that make fixed payments harder. |
| **Payment / Median Inflow Ratio** (`PI`) | ρ = **0.182 / 0.209** | **Yes (Core)** | Measures monthly payment pressure against typical monthly inflow. |
| Raw Loan Amount / Monthly Payment | ρ = 0.167 / 0.182 (Amount) | *Secondary only* | Bigger loans carry some risk, but **ratios** tell the real story of affordability. |
| Raw Balance / Monthly Inflow Levels | ρ = −0.173 / −0.168 (Balance) | *No (standalone)* | Larger balances help modestly, but comparing against the payment is more useful. |
| Account Tenure / Active Months | ρ = −0.172 / −0.011 | *Guardrail only* | Inconsistent across stages, so used in `data_quality_flag` (`< 6 months`) instead of penalizing credit tiers. |

### Step 2: Core Takeaways

* **Past cash trouble is the strongest red flag:** Overdrafts and penalty interest before origination strongly track with later trouble.
* **Payment pressure beats raw loan size:** Comparing the monthly installment to typical inflows and balances travels better across loan sizes than raw CZK amounts alone.
* **Bumpy deposits compound risk:** Borrowers whose monthly deposits jump up and down unpredictably are more likely to struggle with fixed monthly payments.

## 5. How the 3-Tier Risk System Works

Every loan in `gold.fact_loan_triage` receives a **risk tier**, a **main reason tag** (`PRIOR DISTRESS`, `SEVERE PAYMENT BURDEN`, `VOLATILITY STRAIN`, `RATIO WATCHLIST`, `VOLATILITY WATCH`, `CLEAN BASELINE`), and a separate **data_quality_flag** (`< 6M` history or `> 1.0` PI or PB ratio):

| Risk Tier | Business Rule | Completed (`n = 234`) | Running (`n = 448`) |
| :--- | :--- | :--- | :--- |
| **1 - High Risk** | Past overdraft/penalty fees, payment over **40%** of typical inflows or **50%** of typical balance (< 2 months cushion), or choppy deposits (`CV ≥ 0.60`) paired with tight ratios. | **30.4% Adverse** (`17/56` · 7.19M) | **30.0% Adverse** (`33/110` · 27.91M) |
| **2 - Moderate Risk** | Not High Risk, but payments take **30%–40%** of inflows or **25%–50%** of balance (2–4 months cushion), or deposits are noticeably bumpy (`CV ≥ 0.50`). | **14.1% Adverse** (`11/78` · 8.02M) | **6.3% Adverse** (`8/127` · 21.62M) |
| **3 - Low Risk** | Clean pre-loan conduct, comfortable payments (`PI < 0.30`, `PB < 0.25`), 4+ months of cushion, and steady deposits (`CV < 0.50`). | **3.0% Adverse** (`3/100` · 7.75M) | **1.9% Adverse** (`4/211` · 30.77M) |

### Key Takeaway
* High and Moderate Risk together capture **90.3%** of adverse Completed loans (`28/31`) and **91.1%** of adverse Running loans (`41/45`), with High Risk alone isolating **73.3%** (`33/45`) of Running adverse loans.
* Adverse Rate dropping with reducing Risk in both Completed and Running Portfolio.

## 6. Power BI Dashboard

Two pages support executive summaries and analyst queues:

1. **Executive Overview:** Shows portfolio totals, trends over time, regional distribution, and the loan risk overview.

![Executive Overview](06_bi_dashboard/executive_overview.png)
* *Note on `Loan Growth`:* Displays `--` when `Year = All` because year-over-year growth only applies to a single selected year.

2. **Loan Risk Analytics:** Digs into *why* loans are risky, featuring a **Repayment Strain Quadrant** scatter plot, median risk driver comparisons by outcome, and a borrower-level underwriting table.

![Loan Risk Analytics](06_bi_dashboard/loan_risk_analytics.png)
* *(Full DAX measure documentation is available in `dax.md` inside the `06_bi_dashboard` folder.)*

## 7. Practical Recommendations

* **Review High Risk manually:** Do not auto-approve applicants with past overdrafts, heavy payments, or bumpy income; ask for proof, collateral, or a smaller loan.
* **Adjust terms for Moderate Risk:** Offer longer timelines to lower monthly payments, or check several months of income before approving.
* **Fast-track Low Risk:** Approve clean, steady borrowers quickly to save time.
* **Check thin histories:** Always ask for outside pay stubs if an account is under **6 months** old or looks unusually stretched.
* **Call active High-Risk borrowers early:** Reach out to the **110 active High-Risk loans (`27.91M CZK`)** first to offer help before they miss payments.
* **Update rules regularly:** Keep a human in charge of final decisions, and re-test the cutoffs on recent bank data every few months.

## 8. Important Limitations

* **Historical data:** 1990s Czech records may not match today's economy or lending rules.
* **Limited Data** No credit-bureau scores, collateral, jobs, loan purposes, rates, balances paid off, bank profits, or contact details in the dataset.
* **Decision-support only:** This triage layer helps human reviewers prioritize actions. It is not an automatic rejection engine.
* **Correlation, not Causation:** Correlations exist between risk factors and outcomes (adverse / non-adverse), that doesn't mean they are the causes for sure.
* **Some defaults may slip through:** Low Risk does not mean zero risk (3 Completed and 4 Running adverse loans still appear there).

## 9. Dataset & Attribution

* **Note:** Created by Rahuldev Veludandi as a personal portfolio project to demonstrate analytical skills. Feel free to view, explore, download, test, or learn from the repository; please do not re-upload or claim these files as your own.
* The source dataset (**BERKA**) is provided under the MIT license.

## 10. Tools & Author

* **Tools & Techniques Used:** PostgreSQL • SQL • Statistics • Power BI (DAX / Star Schema / Power Query) • Excel • Power Point • AI Tools (ChatGPT, Claude, Gemini)
* **Author:** Rahuldev Veludandi (Data Analyst)
* **GitHub:** [github.com/veludandi-rahuldev](https://github.com/veludandi-rahuldev)
* **LinkedIn:** [linkedin.com/in/rahuldev-v](https://linkedin.com/in/rahuldev-v)
* **Email:** veludandirahul@gmail.com
