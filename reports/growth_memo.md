# Memo: Simplified onboarding screen and Q1–Q2 growth review

**To:** Head of Growth, PesaPap  **From:** Growth Analytics  **Date:** June 2026
**Decision requested:** Roll out the simplified sign-up screen (variant B)?

---

## Result

* **Variant B (simplified sign-up) converts at 13.81%, against 10.46% for the current flow (A).**
  That is **+3.34 percentage points (+32% relative)**. The chi-square test gives **p = 0.005**, and the **95% CI is +1.0 to +5.7 pp**, so the
  improvement is statistically significant and the worst plausible case is still positive. Sample: 3,000 users (A = 1,443, B = 1,557).
* **The business is growing, but more slowly each month.** Valid transaction value (TPV) rose +69% in March, +46% in April and +20% in May.
  May was the latest full month: KES 3.37M TPV from 1,690 monthly active users.
* **Activation is the bottleneck.** 90.5% of users eventually transact, but only ~55% do so within 30 days, and first transactions take ~30 days on average.
  Once active, 54–59% of each cohort transacts every month. Champions (18% of customers) drive 37% of value.

## Impact

At the current ~750 sign-ups per month, variant B adds **about 25 converted users per month (95% CI: 8–43), or about 300 per year.**
If they transact like an average May active user (KES ~2,000 per month), that adds about **KES 50k of monthly TPV for each month of sign-ups**.
After a year of rollout this compounds to a run-rate of **about KES 3.6M–7.2M of annual TPV**. The low end assumes only about half of converters stay active, in line with observed retention.
The cost of the change is low, because the new screen already exists.

## Recommendation

1. **Roll out variant B to all new users now**, and keep a **5–10% holdout on the old screen for 4 weeks** to confirm the lift in production.
2. **Fix the transaction-date export.** 31% of transactions (KES 5.0M) are dated before the user's signup and were excluded from the analysis.
3. **Next experiment: speed up first use.** Test a first-transaction nudge (e.g. a 7-day Send Money incentive), because 30-day activation (~55%) is the largest gap in the funnel.
   Also run a win-back campaign for the **198 At-Risk users** who used to transact often but have been silent for 2+ months.

## Caveats

* **Mild sample-ratio mismatch.** The split is 48/52 against an intended 50/50 (p = 0.04). County, channel and signup month are balanced (all p > 0.5),
  so this is likely chance, but engineering should confirm that no users were dropped from logging. The holdout in step 1 provides that check.
* **The definition of "converted" is not documented.** If it means only that sign-up was completed, B may move users through the screen without improving
  real activation. Track 30-day first-transaction rate for the rollout.
* **Data quality.** All transaction KPIs exclude the 31% of pre-signup transactions. If those transactions are real and only mis-dated, TPV is understated by up to a third.
  January and June 2026 are partial months and are excluded from growth comparisons.
* **Impact figures are TPV, not revenue.** The take rate is not in the data. They also assume sign-up volume stays at the Jan–Apr average.
