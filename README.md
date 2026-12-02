# Checkout Leak Finder

**Business question:** Which step of the purchase funnel loses the most revenue, for which users, and what is fixing it worth per quarter?

**Decision it informs:** Which single checkout fix the Head of E-commerce should test next sprint.

**Data source:** Google Analytics 4 raw event export for the Google Merchandise Store (`bigquery-public-data.ga4_obfuscated_sample_ecommerce`, 1 Nov 2020 – 31 Jan 2021).

**Success metric:** Checkout-to-purchase conversion rate, measured per session.

## Dashboard
**Live dashboard:** https://datastudio.google.com/reporting/4722d74e-02bf-428e-ae82-efe90d63ade2

![Dashboard overview](images/dashboard_overview.png)

| New vs returning visitors, by week | Checkout funnel |
|---|---|
| ![Trend](images/trend_new_vs_returning.png) | ![Funnel](images/checkout_funnel.png) |

## Metric definitions
- **Session:** `user_pseudo_id` + `ga_session_id`.
- **Funnel steps (per session, in order):** `view_item` → `add_to_cart` → `begin_checkout` → `add_shipping_info` → `add_payment_info` → `purchase`.
- **Step conversion:** sessions reaching step N ÷ sessions reaching step N−1.
- **Revenue:** sum of `ecommerce.purchase_revenue_in_usd` on `purchase` events.

## Data limits
The dataset is obfuscated by Google: some values are replaced with placeholders such as `<Other>`, so absolute numbers are indicative. The method transfers directly to any company using GA4, including Indian D2C and e-commerce brands.

## Data quality findings (profiling, Day 1)
Source queries and outputs: `sql/00_profiling/`

| Finding | Size | How I handle it |
|---|---|---|
| Duplicate purchase events (same `transaction_id` logged more than once) | 326 orders, 335 extra events, **$22,148 revenue double-counted** | Deduplicate to one row per `transaction_id` in the dbt model |
| Purchases with `transaction_id = '(not set)'` | 883 of 5,692 purchase events (15.5%) | Keep (revenue is present) but they can't be deduplicated; flagged |
| Traffic medium hidden (`<Other>` / `(data deleted)`) | 911,399 events (21.2%) | Channel splits are indicative only; device is the primary segment |
| Country unknown | 32,208 events (0.75%) | Minor; reported as "Unknown" |
| `add_shipping_info` reached by 9,714 of 9,715 checkout users | 99.99% pass-through | Likely auto-fired, so not treated as a real drop-off step |
| Device category and `ga_session_id` missing | 0 events | No action; session model is safe |

## Validation log
| Check | Expected | Result |
|---|---|---|
| Raw events on 2021-01-31 | 26,489 | ✅ matches raw table |
| Date range vs Google docs | 1 Nov 2020 – 31 Jan 2021, 92 days | ✅ 92 days |
| Total events / users | ~4.3M (Google docs) | ✅ 4,295,584 events, 270,154 users |
| `stg_events` rows = raw − duplicate purchases | 4,295,584 − 335 = 4,295,249 | ✅ dbt test passes |
| One row per order in `stg_events` | 0 duplicate `transaction_id` | ✅ dbt `unique` test passes |
| Funnel never increases step to step | 0 violating rows | ✅ dbt test passes |
| Mart revenue = staging revenue; mart sessions = staging sessions | exact match | ✅ dbt tests pass |
| Raw revenue − model revenue | $362,165 − $339,457 = $22,708 removed as duplicates | ✅ explained: keeping the first-logged event per order; some duplicates carry different amounts ($560 more than the keep-largest estimate) |

## Session-level funnel (all traffic, Nov 2020 – Jan 2021)
| Step | Sessions | Step conversion |
|---|---|---|
| All sessions | 360,129 | |
| View item | 77,318 | 21.5% |
| Add to cart | 20,338 | 26.3% |
| Begin checkout | 11,112 | 54.6% |
| Add shipping | 11,111 | ~100% (auto-fired) |
| Add payment | 6,818 | 61.4% |
| Purchase | 4,837 | 70.9% |

**Early read:** inside checkout, the largest leak is shipping → payment (39% of sessions drop). Cart → checkout is 77% by user but 55% by session, so many buyers return in a later visit. Next: segment by device and new vs returning.

## Finding: who leaks (Step 5)
Query: `sql/01_analysis/01_leak_by_segment.sql` (95% margins on shipping → payment)

| Segment | Shipping → payment | Margin | Checkout → purchase |
|---|---|---|---|
| Desktop | 60.8% | ±1.2 | 42.9% |
| Mobile | 62.1% | ±1.4 | 44.4% |
| **New visitors** | **43.9%** | ±1.3 | **29.7%** |
| **Returning visitors** | **81.7%** | ±1.1 | **59.6%** |

- **Device does not explain the leak**: the desktop vs mobile gap (1.3 pts) is within the margin of error. The common "mobile checkout is worse" assumption is rejected for this store.
- **First-time visitors do**: a 37.8-point gap at shipping → payment, far outside the margins.
- **Caveat:** some first-session drop-offs may return and buy later, which also inflates returning-visitor rates. Step 7 (cohorts) measures how much lost revenue is delayed rather than gone.
- Traffic-source splits are indicative only (21% of medium values hidden by Google).

## What fixing it is worth (Step 6)
Query: `sql/01_analysis/02_opportunity_sizing.sql`

Opportunity = new-visitor shipping sessions × (benchmark − current shipping → payment rate) × payment → purchase rate × AOV. Benchmark = returning-visitor rate (81.7%), treated as a ceiling.

| Scenario | Shipping → payment | Extra orders | Extra revenue (92 days) | Lift on total |
|---|---|---|---|---|
| **Close 25% of gap (planning case)** | 43.9% → 53.4% | 382 | **$24,139** | **+7.1%** |
| Close 50% | 43.9% → 62.8% | 764 | $48,278 | +14.2% |
| Close 100% (ceiling) | 43.9% → 81.7% | 1,527 | $96,557 | +28.4% |

**Caveats:** returning visitors are higher-intent, so the benchmark is generous; the window includes the holiday peak; some first-session drop-offs buy later (sized in Step 7); the dataset is obfuscated, so dollar figures are indicative.

## Is the revenue lost or delayed? (Step 7)
Queries: `sql/01_analysis/03_dropout_recovery.sql`, `sql/01_analysis/04_weekly_cohorts.sql`

First-time visitors who reached shipping but not payment (first session on or before 1 Jan 2021, so everyone has a full 30-day follow-up):

| Drop-outs | Came back within 30 days | Bought within 30 days | Revenue recovered |
|---|---|---|---|
| 2,986 | 330 (11.1%) | **37 (1.2%)** | $3,865 |

- **98.8% of the leak is lost, not delayed.** The planning case barely moves: $24,139 → about **$23,850** after recovery.
- Recovery is a lower bound: GA4 identifies users by browser cookie, so cross-device returns are missed.
- **Retention is low:** 3–6% of new users return in week 1, 0.2–0.4% by week 8. December (holiday) cohorts retain worst (2.4–3.1% in week 1). A first visit that leaks rarely gets a second chance.

## A/B test design (Step 8)
Script: `analysis/ab_test_design.py` (statsmodels power analysis, 95% confidence, 80% power)

**Hypothesis:** letting first-time visitors check out as a guest (no forced account), with trust signals at the payment step, raises the share who complete their purchase. Rationale: Baymard Institute's abandonment survey lists distrust of the site with card details (19%) and forced account creation (18%) among the top reasons; both hit first-time visitors harder than returning ones. *To verify against the live checkout before running.*

| Item | Choice |
|---|---|
| Who is in the test | First-time visitors who reach the shipping step |
| Randomisation | 50/50 by `user_pseudo_id`; one first session per user, so units are independent |
| Primary metric | Purchase rate of eligible sessions (baseline **29.7%**) |
| Minimum detectable effect | **+6.4 pts** (the Step 6 planning case) |
| Sample size | 845 per arm, 1,690 total |
| Duration | 65 eligible sessions/day → 27 days → **run 4 full weeks** (covers weekday cycles) |
| Guardrails | Average order value; returning-visitor conversion; payment declines/errors; refund rate |
| Decision rule | Fixed horizon, no peeking. Ship if primary is up with p < 0.05 and no guardrail is significantly worse |
| Sanity check | Sample ratio mismatch test (chi-square) on arm sizes before reading results |

| Lift (pts) | Sessions needed | Days |
|---|---|---|
| +2.0 | 16,708 | 258 |
| +3.0 | 7,490 | 116 |
| +5.0 | 2,740 | 43 |
| **+6.4** | **1,690** | **27** |

**Takeaway:** with ~65 eligible sessions a day, this store can only detect large effects in a reasonable time, so it should test bold changes (guest checkout), not small tweaks. Run outside the Nov–Jan holiday peak and re-check the baseline in a pre-period first.

## Twist: the leak shrank in mid-December (Step 6b)
Queries: `sql/01_analysis/05_weekly_ship_to_pay.sql`, `sql/01_analysis/06_opportunity_by_period.sql`

New-visitor shipping → payment rose slowly through November (25–44%), then **jumped from 44.2% to 62.3% in the week of 14 Dec** and stayed at 60–67%. Returning visitors stayed flat at ~74–85% throughout.

| Period | Days | New: ship → pay | Returning | Gap | Closing 25% of gap, per quarter |
|---|---|---|---|---|---|
| Before 14 Dec | 43 | 36.3% | 81.7% | 45.4 pts | ~$49,300 |
| From 14 Dec | 49 | 63.1% | 81.6% | 18.6 pts | ~$5,300 |

**What this changes:** the full-period average (43.9%, $24k planning case) mixes two very different regimes. At the current (post-14 Dec) rate, the remaining opportunity is ~$5k per quarter.

**Revised recommendation:**
1. Find out what changed in the week of 14 Dec (checkout or site release, shipping options or cut-off messaging, promotion or traffic mix) and make sure it is kept.
2. Monitor new-visitor shipping → payment weekly on the dashboard, especially before the next November peak; investigate if it falls below ~55%.
3. Deprioritise the guest-checkout A/B test: with an ~18-pt gap and ~35 eligible sessions a day since 14 Dec, it would take most of a year to read (rough estimate).

## Status
🚧 In progress: Day 1 done (setup, problem statement, profiling). Day 2: models built, 13 dbt checks pass. Day 3: leak located (first-time visitors at shipping → payment). Day 4: opportunity sized ($24k planning case). Day 5: cohort check done (98.8% of leak is lost). Day 6: A/B test designed (4 weeks, +6.4 pt MDE). Day 7: dashboard live (Data Studio). Next: 1-page memo
