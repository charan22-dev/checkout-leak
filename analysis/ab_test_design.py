"""A/B test design for the new-visitor checkout fix: baseline, sample size and duration."""
import math
from google.cloud import bigquery
from statsmodels.stats.power import NormalIndPower
from statsmodels.stats.proportion import proportion_effectsize

PROJECT = "charan22-dev-portfolio"
SQL = """
select
  if(is_first_session, 'new', 'returning') as visitor,
  sum(add_shipping_sessions)   as shipping,
  sum(add_payment_sessions)    as payment,
  sum(purchase_sessions)       as purchased,
  count(distinct session_date) as days
from `charan22-dev-portfolio.checkout_leak.mart_funnel_daily`
where is_first_session is not null
group by 1
"""

rows = {r.visitor: r for r in bigquery.Client(project=PROJECT).query(SQL).result()}
new, ret = rows["new"], rows["returning"]

baseline = new.purchased / new.shipping        # primary metric: purchase rate of new-visitor sessions reaching shipping
daily_eligible = new.shipping / new.days       # eligible sessions per day
pay_now, pay_bench = new.payment / new.shipping, ret.payment / ret.shipping
downstream = new.purchased / new.payment
lift_25 = (pay_bench - pay_now) * 0.25 * downstream   # Step 6 planning case, in purchase-rate points

print(f"Baseline purchase rate (new visitors reaching shipping): {baseline:.1%}")
print(f"Eligible sessions per day: {daily_eligible:.0f}")
print(f"Step 6 planning case = +{lift_25 * 100:.1f} points\n")

analysis = NormalIndPower()
print(f"{'Lift (pts)':>10} {'Target':>8} {'Per arm':>9} {'Total':>8} {'Days':>6}")
for lift in [0.02, 0.03, 0.05, round(lift_25, 3)]:
    target = baseline + lift
    h = proportion_effectsize(target, baseline)
    n = math.ceil(analysis.solve_power(effect_size=h, alpha=0.05, power=0.8, ratio=1.0, alternative="two-sided"))
    days = math.ceil(2 * n / daily_eligible)
    print(f"{lift * 100:>10.1f} {target:>8.1%} {n:>9,} {2 * n:>8,} {days:>6}")
