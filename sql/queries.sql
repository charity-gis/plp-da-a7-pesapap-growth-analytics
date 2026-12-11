/* =====================================================================
   PesaPap Growth Analytics — SQL queries (SQLite)
   Database : pesapap.db  (built by pesapap_analysis.ipynb from the CSVs)
   Tables   : users(user_id PK, signup_date, county, acquisition_channel)
              transactions(txn_id PK, user_id FK -> users, txn_date, product, amount)
              experiment(user_id PK/FK -> users, "group", converted)

   Each block starts with a tag line "-- [name]" so the notebook can load
   the queries by name, followed by the business question it answers.
   Data window: signups 2026-01-01..2026-04-30, transactions 2026-01-15..2026-06-13.
   ===================================================================== */


-- [validation]
-- Business question: Can we trust the transaction dates? How many transactions
-- happen BEFORE the user's own signup date (impossible events), how many users
-- are affected, and how much value do they carry? Also checks orphans and nulls.
SELECT
    COUNT(*)                                                        AS total_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)     AS pre_signup_txns,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                            AS pre_signup_pct,
    COUNT(DISTINCT CASE WHEN t.txn_date < u.signup_date
                        THEN t.user_id END)                         AS users_affected,
    ROUND(SUM(CASE WHEN t.txn_date < u.signup_date
                   THEN t.amount ELSE 0 END), 0)                    AS pre_signup_value_kes,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN t.amount ELSE 0 END)
          / SUM(t.amount), 2)                                       AS pre_signup_value_pct,
    SUM(CASE WHEN u.user_id IS NULL THEN 1 ELSE 0 END)              AS orphan_txns,
    SUM(CASE WHEN t.txn_date IS NULL OR t.amount IS NULL
             THEN 1 ELSE 0 END)                                     AS null_txns
FROM transactions AS t
LEFT JOIN users   AS u ON u.user_id = t.user_id;


-- [validation_by_signup_month]
-- Business question: Is the signup-date problem random noise or systematic?
-- Share of each signup cohort's transactions that pre-date signup.
SELECT
    strftime('%Y-%m', u.signup_date)                                AS signup_month,
    COUNT(*)                                                        AS txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)     AS pre_signup_txns,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)
          / COUNT(*), 1)                                            AS pre_signup_pct
FROM transactions AS t
JOIN users        AS u ON u.user_id = t.user_id
GROUP BY signup_month
ORDER BY signup_month;


-- [setup_valid_transactions]
-- Cleaning rule (not a question): keep only transactions on or after the
-- user's signup date. Every analysis query below reads from this view.
DROP VIEW IF EXISTS valid_transactions;
CREATE VIEW valid_transactions AS
SELECT t.txn_id, t.user_id, t.txn_date, t.product, t.amount
FROM transactions AS t
JOIN users        AS u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date;


-- [kpi_scorecard]
-- Business question: What are the headline growth KPIs for the period?
WITH base AS (
    SELECT
        (SELECT COUNT(*) FROM users)                                AS total_users,
        (SELECT COUNT(DISTINCT user_id) FROM valid_transactions)    AS active_users,
        (SELECT COUNT(*) FROM valid_transactions)                   AS total_txns,
        (SELECT SUM(amount) FROM valid_transactions)                AS total_value_kes,
        (SELECT COUNT(DISTINCT user_id) FROM valid_transactions
          WHERE txn_date BETWEEN '2026-05-01' AND '2026-05-31')     AS mau_may,
        (SELECT SUM(amount) FROM valid_transactions
          WHERE txn_date BETWEEN '2026-05-01' AND '2026-05-31')     AS value_may,
        (SELECT SUM(amount) FROM valid_transactions
          WHERE txn_date BETWEEN '2026-04-01' AND '2026-04-30')     AS value_apr,
        (SELECT AVG(converted) FROM experiment WHERE "group" = 'A') AS conv_a,
        (SELECT AVG(converted) FROM experiment WHERE "group" = 'B') AS conv_b
)
SELECT
    total_users,
    active_users,
    ROUND(100.0 * active_users / total_users, 1)                    AS activation_rate_pct,
    total_txns,
    ROUND(total_value_kes, 0)                                       AS total_value_kes,
    ROUND(total_value_kes / total_txns, 0)                          AS avg_txn_value_kes,
    ROUND(1.0 * total_txns / active_users, 2)                       AS txns_per_active_user,
    ROUND(total_value_kes / active_users, 0)                        AS value_per_active_user_kes,
    mau_may,
    ROUND(100.0 * (value_may - value_apr) / value_apr, 1)           AS mom_value_growth_may_pct,
    ROUND(100.0 * conv_a, 2)                                        AS onboarding_conv_a_pct,
    ROUND(100.0 * conv_b, 2)                                        AS onboarding_conv_b_pct
FROM base;


-- [q_a]
-- (a) Business question: Which acquisition channels bring in the most users,
-- and what share of each channel's sign-ups go on to make a valid transaction?
SELECT
    u.acquisition_channel                                           AS channel,
    COUNT(*)                                                        AS signups,
    COUNT(a.user_id)                                                AS active_users,
    ROUND(100.0 * COUNT(a.user_id) / COUNT(*), 1)                   AS activation_rate_pct
FROM users AS u
LEFT JOIN (SELECT DISTINCT user_id FROM valid_transactions) AS a
       ON a.user_id = u.user_id
GROUP BY u.acquisition_channel
ORDER BY signups DESC;


-- [q_b]
-- (b) Business question: How do transaction volume, value and monthly active
-- users trend month by month? (June 2026 is a partial month: data ends 13 Jun.)
SELECT
    strftime('%Y-%m', v.txn_date)                                   AS txn_month,
    COUNT(*)                                                        AS txns,
    ROUND(SUM(v.amount), 0)                                         AS value_kes,
    COUNT(DISTINCT v.user_id)                                       AS monthly_active_users,
    ROUND(AVG(v.amount), 0)                                         AS avg_txn_value_kes
FROM valid_transactions AS v
GROUP BY txn_month
ORDER BY txn_month;


-- [q_c]
-- (c) Business question: Which products drive the most transactions and value,
-- and what share of total value does each contribute?
SELECT
    v.product,
    COUNT(*)                                                        AS txns,
    ROUND(SUM(v.amount), 0)                                         AS value_kes,
    ROUND(AVG(v.amount), 0)                                         AS avg_txn_value_kes,
    ROUND(100.0 * SUM(v.amount) / SUM(SUM(v.amount)) OVER (), 1)    AS value_share_pct
FROM valid_transactions AS v
GROUP BY v.product
ORDER BY value_kes DESC;


-- [q_d]
-- (d) Business question: Which counties generate the most value, and how much
-- value does each active user in that county generate on average?
SELECT
    u.county,
    COUNT(DISTINCT u.user_id)                                       AS users,
    COUNT(DISTINCT v.user_id)                                       AS active_users,
    COUNT(v.txn_id)                                                 AS txns,
    ROUND(COALESCE(SUM(v.amount), 0), 0)                            AS value_kes,
    ROUND(SUM(v.amount) / COUNT(DISTINCT v.user_id), 0)             AS value_per_active_user_kes
FROM users AS u
LEFT JOIN valid_transactions AS v ON v.user_id = u.user_id
GROUP BY u.county
ORDER BY value_kes DESC;


-- [q_e]
-- (e) Business question: Who are our 10 most valuable users, and where/how
-- were they acquired?
SELECT
    u.user_id,
    u.county,
    u.acquisition_channel                                           AS channel,
    u.signup_date,
    COUNT(v.txn_id)                                                 AS txns,
    ROUND(SUM(v.amount), 0)                                         AS lifetime_value_kes
FROM users AS u
JOIN valid_transactions AS v ON v.user_id = u.user_id
GROUP BY u.user_id, u.county, u.acquisition_channel, u.signup_date
ORDER BY lifetime_value_kes DESC
LIMIT 10;


-- [q_f]
-- (f) Business question: How quickly do users make their first transaction
-- after signing up, and what share activate within 30 days, by channel?
WITH first_txn AS (
    SELECT v.user_id, MIN(v.txn_date) AS first_txn_date
    FROM valid_transactions AS v
    GROUP BY v.user_id
)
SELECT
    u.acquisition_channel                                           AS channel,
    COUNT(*)                                                        AS signups,
    ROUND(AVG(julianday(f.first_txn_date) - julianday(u.signup_date)), 1)
                                                                    AS avg_days_to_first_txn,
    ROUND(100.0 * SUM(CASE WHEN julianday(f.first_txn_date)
                                - julianday(u.signup_date) <= 30
                           THEN 1 ELSE 0 END) / COUNT(*), 1)        AS activated_30d_pct
FROM users AS u
LEFT JOIN first_txn AS f ON f.user_id = u.user_id
GROUP BY u.acquisition_channel
ORDER BY activated_30d_pct DESC;


-- [q_g]
-- (g) Business question: Is transaction value growing month over month, and
-- which months grew, declined or were flat? (CTE + LAG + CASE WHEN)
WITH monthly AS (
    SELECT
        strftime('%Y-%m', v.txn_date)                               AS txn_month,
        SUM(v.amount)                                               AS value_kes,
        COUNT(DISTINCT v.user_id)                                   AS active_users
    FROM valid_transactions AS v
    GROUP BY txn_month
),
with_prev AS (
    SELECT
        m.txn_month,
        m.value_kes,
        m.active_users,
        LAG(m.value_kes)    OVER (ORDER BY m.txn_month)             AS prev_value_kes,
        LAG(m.active_users) OVER (ORDER BY m.txn_month)             AS prev_active_users
    FROM monthly AS m
)
SELECT
    w.txn_month,
    ROUND(w.value_kes, 0)                                           AS value_kes,
    ROUND(w.prev_value_kes, 0)                                      AS prev_value_kes,
    ROUND(100.0 * (w.value_kes - w.prev_value_kes) / w.prev_value_kes, 1)
                                                                    AS mom_value_growth_pct,
    w.active_users,
    ROUND(100.0 * (w.active_users - w.prev_active_users)
          / w.prev_active_users, 1)                                 AS mom_user_growth_pct,
    CASE
        WHEN w.txn_month = '2026-06'          THEN 'Partial month - exclude'
        WHEN w.txn_month = '2026-01'          THEN 'Partial month - exclude'
        WHEN w.prev_value_kes IS NULL         THEN 'Baseline'
        WHEN w.value_kes >= w.prev_value_kes * 1.05 THEN 'Growth'
        WHEN w.value_kes <= w.prev_value_kes * 0.95 THEN 'Decline'
        ELSE 'Flat (within +/-5%)'
    END                                                             AS trend_label
FROM with_prev AS w
ORDER BY w.txn_month;


-- [q_h]
-- (h) Business question: How many customers fall into each RFM segment
-- (Recency, Frequency, Monetary), and how often does each segment transact?
-- Reference date = 2026-06-14 (day after the last transaction).
-- (CTE + LAG for the gap between a user's transactions + CASE WHEN segments)
WITH gaps AS (
    SELECT
        v.user_id,
        v.txn_date,
        v.amount,
        julianday(v.txn_date)
          - julianday(LAG(v.txn_date) OVER (PARTITION BY v.user_id
                                            ORDER BY v.txn_date, v.txn_id))
                                                                    AS days_since_prev_txn
    FROM valid_transactions AS v
),
rfm AS (
    SELECT
        g.user_id,
        julianday('2026-06-14') - julianday(MAX(g.txn_date))        AS recency_days,
        COUNT(*)                                                    AS frequency,
        SUM(g.amount)                                               AS monetary_kes,
        AVG(g.days_since_prev_txn)                                  AS avg_gap_days
    FROM gaps AS g
    GROUP BY g.user_id
),
scored AS (
    SELECT
        r.*,
        CASE WHEN r.recency_days <= 30 THEN 3
             WHEN r.recency_days <= 60 THEN 2
             ELSE 1 END                                             AS r_score,
        CASE WHEN r.frequency >= 4 THEN 3
             WHEN r.frequency >= 2 THEN 2
             ELSE 1 END                                             AS f_score,
        NTILE(3) OVER (ORDER BY r.monetary_kes)                     AS m_score
    FROM rfm AS r
),
segmented AS (
    SELECT
        s.*,
        CASE
            WHEN s.r_score = 3 AND s.f_score = 3 AND s.m_score = 3 THEN '1 Champions'
            WHEN s.r_score >= 2 AND s.f_score >= 2                 THEN '2 Loyal'
            WHEN s.r_score = 3 AND s.f_score = 1                   THEN '3 New / Promising'
            WHEN s.r_score = 1 AND s.f_score >= 2                  THEN '4 At Risk'
            ELSE '5 Hibernating'
        END                                                         AS segment
    FROM scored AS s
)
SELECT
    sg.segment,
    COUNT(*)                                                        AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)              AS customer_share_pct,
    ROUND(AVG(sg.recency_days), 0)                                  AS avg_recency_days,
    ROUND(AVG(sg.frequency), 1)                                     AS avg_frequency,
    ROUND(AVG(sg.monetary_kes), 0)                                  AS avg_monetary_kes,
    ROUND(AVG(sg.avg_gap_days), 0)                                  AS avg_days_between_txns,
    ROUND(100.0 * SUM(sg.monetary_kes) / SUM(SUM(sg.monetary_kes)) OVER (), 1)
                                                                    AS value_share_pct
FROM segmented AS sg
GROUP BY sg.segment
ORDER BY sg.segment;


-- [cohort_retention]
-- Business question: Of the users who signed up in a given month, what share
-- transact in each month after signup (month 0 = signup month)?
WITH cohort AS (
    SELECT
        u.user_id,
        strftime('%Y-%m', u.signup_date)                            AS cohort_month,
        CAST(strftime('%Y', u.signup_date) AS INTEGER) * 12
          + CAST(strftime('%m', u.signup_date) AS INTEGER)          AS cohort_idx
    FROM users AS u
),
cohort_size AS (
    SELECT cohort_month, COUNT(*) AS cohort_users
    FROM cohort
    GROUP BY cohort_month
),
activity AS (
    SELECT DISTINCT
        c.cohort_month,
        c.user_id,
        CAST(strftime('%Y', v.txn_date) AS INTEGER) * 12
          + CAST(strftime('%m', v.txn_date) AS INTEGER) - c.cohort_idx
                                                                    AS month_number
    FROM cohort AS c
    JOIN valid_transactions AS v ON v.user_id = c.user_id
)
SELECT
    a.cohort_month,
    cs.cohort_users,
    a.month_number,
    COUNT(DISTINCT a.user_id)                                       AS active_users,
    ROUND(100.0 * COUNT(DISTINCT a.user_id) / cs.cohort_users, 1)   AS retention_pct
FROM activity AS a
JOIN cohort_size AS cs ON cs.cohort_month = a.cohort_month
GROUP BY a.cohort_month, cs.cohort_users, a.month_number
ORDER BY a.cohort_month, a.month_number;


-- [experiment_summary]
-- Business question: How many users were in each onboarding variant, and what
-- share of each converted?
SELECT
    e."group"                                                       AS variant,
    COUNT(*)                                                        AS users,
    SUM(e.converted)                                                AS conversions,
    ROUND(100.0 * AVG(e.converted), 2)                              AS conversion_rate_pct
FROM experiment AS e
GROUP BY e."group"
ORDER BY e."group";


-- [experiment_balance]
-- Business question: Were users randomised evenly? Distribution of county,
-- channel and signup month across variants A and B (group-balance check).
SELECT
    e."group"                                                       AS variant,
    u.county,
    u.acquisition_channel                                           AS channel,
    strftime('%Y-%m', u.signup_date)                                AS signup_month,
    COUNT(*)                                                        AS users
FROM experiment AS e
JOIN users      AS u ON u.user_id = e.user_id
GROUP BY e."group", u.county, u.acquisition_channel, signup_month;
