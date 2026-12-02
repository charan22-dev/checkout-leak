# Memo: First-time visitors were leaking at payment. Most of the leak closed in mid-December; find out why and keep it closed.

**To:** Head of E-commerce, Google Merchandise Store\
**From:** Charan Narayan, Data Analyst\
**Data:** GA4 event export, 1 Nov 2020 – 31 Jan 2021 (360,129 sessions, 4,837 purchase sessions)

## Recommendation

**Find out what changed in the week of 14 Dec 2020 and make sure it is kept.** That week, the share of first-time visitors moving from shipping to payment jumped from 44% to 62% and stayed at 60–67%. Before it, closing even a quarter of the gap to returning visitors was worth about **$49k a quarter**. At today's rate, the remaining opportunity is about **$5k a quarter**, so protecting the change matters more than a new test.

## What the data shows

1. **The leak is at shipping → payment, and it is first-time visitors.** Overall, 61.4% of sessions that enter shipping details reach payment. For first-time visitors it is **43.9% (±1.3)**, against **81.7% (±1.1)** for returning visitors. Device does not explain it: desktop is 60.8% and mobile 62.1%, a gap inside the margin of error.
2. **The lost buyers are lost, not delayed.** Of 2,986 first-time visitors who dropped out at this step (each with a full 30 days of follow-up), only **37 (1.2%) bought within 30 days**. This is a lower bound, because GA4 cannot link visits across devices.
3. **The gap nearly halved in one week.** First-time visitors' rate went from **44.2% (week of 7 Dec) to 62.3% (week of 14 Dec)**. Returning visitors stayed flat at about 82%. Before 14 Dec the gap was 45.4 points; since then it has been 18.6 points.

| Period | First-time: ship → pay | Returning | Gap | Closing 25% of gap, per quarter |
|---|---|---|---|---|
| 1 Nov – 13 Dec | 36.3% | 81.7% | 45.4 pts | ~$49,300 |
| 14 Dec – 31 Jan | 63.1% | 81.6% | 18.6 pts | ~$5,300 |

## Next steps

1. **Explain the 14 Dec change (this week).** Check release notes for checkout or site changes, shipping options and cut-off messaging, promotions, and the mix of traffic sources that week.
2. **Monitor weekly.** Track first-time visitors' shipping → payment rate on the dashboard and investigate if it falls below about 55%, especially before next November's peak.
3. **Hold the guest-checkout A/B test.** With about 35 eligible sessions a day since 14 Dec and an 18.6-point gap, it would take most of a year to read (rough estimate). Revisit before the next peak season.

## How far to trust these numbers

- The dataset is Google's **obfuscated** public sample and covers the holiday peak, so treat dollar figures as indicative. The method transfers to any store using GA4.
- **335 duplicate purchase events** (326 orders logged more than once) were removed before analysis; counting them would overstate revenue by $22,708.
- 21% of traffic-source values are hidden by Google, so channel splits were not used for decisions. The `add_shipping_info` event fires almost automatically (99.99% pass-through), so it is not treated as a real drop-off step.

**Dashboard:** https://datastudio.google.com/reporting/4722d74e-02bf-428e-ae82-efe90d63ade2 · **Code and method:** https://github.com/charan22-dev/checkout-leak
