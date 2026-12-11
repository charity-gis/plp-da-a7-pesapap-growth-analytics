# PesaPap Growth Analytics

PLP Data Analytics – Assignment 7.

## Project summary

PesaPap is a Kenyan digital-payments start-up. This project gives its growth team:

1. A **data validation** of the raw data. 31% of transactions are dated before the user's signup date. These are found, quantified and excluded.
2. A **KPI scorecard** with a metric dictionary (name, definition, calculation).
3. SQL answers to **business questions a–h**, including month-over-month growth and RFM segmentation built with CTEs, `CASE WHEN` and `LAG`.
4. **RFM segment counts** and a **cohort retention table** with incomplete cells flagged.
5. An **A/B test analysis** of a simplified onboarding screen (group B), with a rollout recommendation.

## Headline recommendation

> **Roll out the simplified onboarding screen (variant B).** It lifts conversion from **10.46% to 13.81%**
> (+3.34 pp, **+32% relative**, chi-square p = 0.005, 95% CI +1.0 to +5.7 pp). That is about **25 extra converted users per month
> (~300 per year)** at current sign-up volume. Keep a 5–10% holdout for 4 weeks to confirm the lift and rule out a mild
> sample-ratio mismatch (48/52 split, p = 0.04).

Full reasoning is in [`reports/growth_memo.md`](reports/growth_memo.md).

## Repository structure

| Path | Contents |
|---|---|
| `generate_data.py` | Dataset generator (seed 77), unchanged from the brief. |
| `sql/queries.sql` | Every SQL query: validation, cleaning view, KPI scorecard, questions a–h, cohort retention and experiment queries. Each query is preceded by a comment stating its business question. |
| `pesapap_analysis.ipynb` | Builds `pesapap.db` from the CSVs, runs every query with `pd.read_sql`, and contains the scorecard, RFM, cohorts and experiment analysis. Committed with outputs. |
| `reports/growth_memo.md` | One-page memo: Result, Impact, Recommendation, Caveats. |
| `requirements.txt` | Python dependencies. |
| `.gitignore` | Excludes `*.db` and the generated CSVs. |

## Tables

| Table | Rows | Columns | Primary key | Foreign key |
|---|---|---|---|---|
| `users` | 3,000 | `user_id`, `signup_date` (2026-01-01 → 2026-04-30), `county` (Nairobi, Mombasa, Kisumu, Nakuru, Eldoret), `acquisition_channel` (Referral, Social, Agent, Search) | `user_id` | – |
| `transactions` | 12,000 | `txn_id`, `user_id`, `txn_date` (2026-01-15 → 2026-06-13), `product` (Airtime, Bill Pay, Send Money, Merchant Pay), `amount` (KES) | `txn_id` | `user_id` → `users.user_id` |
| `experiment` | 3,000 | `user_id`, `group` (A = current onboarding, B = simplified sign-up), `converted` (0/1) | `user_id` | `user_id` → `users.user_id` |
| `valid_transactions` (view) | 8,263 | Same as `transactions`, keeping only rows where `txn_date >= signup_date` | – | – |

Relationships: one user has many transactions (1 : N), and one user has exactly one experiment record (1 : 1).

## How to run

```bash
# 1. Install dependencies (Python 3.10+)
pip install -r requirements.txt
pip install notebook            # or use VS Code / JupyterLab

# 2. Generate the data (creates users.csv, transactions.csv, experiment.csv)
python generate_data.py

# 3. Open the notebook, then Restart Kernel & Run All
jupyter notebook pesapap_analysis.ipynb
```

The notebook runs `generate_data.py` automatically if the CSVs are missing. It rebuilds `pesapap.db` (SQLite) from scratch on every run.
The CSVs and the database are generated files and are not committed.

## Key findings

* **Data quality:** 3,737 of 12,000 transactions (31.1%, KES 5.02M) pre-date the user's signup. The share rises from 2.7% for January sign-ups to 61.5% for April sign-ups.
  These transactions are excluded through the `valid_transactions` view.
* **Growth:** TPV grew +69%, +46% and +20% in March, April and May. May TPV was KES 3.37M from 1,690 MAU. Growth is slowing.
* **Activation:** 90.5% of users eventually transact, but only ~55% within 30 days of signup.
* **Retention:** 54–59% of each cohort is active in every month after signup, with no decay over time.
* **RFM:** Champions (18% of customers) generate 37% of value. 198 users are At Risk.
* **Products:** Send Money provides 35% of value and Airtime 30%.
