-- Opportunity sizing before vs after the 14 Dec step change, scaled to a 92-day quarter.
with m as (
  select *, if(session_date >= date '2020-12-14', '2_from_14_dec', '1_before_14_dec') as period
  from `charan22-dev-portfolio.checkout_leak.mart_funnel_daily`
  where is_first_session is not null
),

agg as (
  select period, visitor_type,
    count(distinct session_date) as days,
    sum(add_shipping_sessions) as shipping,
    sum(add_payment_sessions)  as payment,
    sum(purchase_sessions)     as purchased,
    sum(revenue_usd)           as revenue
  from m
  group by 1, 2
),

p as (
  select n.period, n.days, n.shipping as new_shipping,
    n.payment / n.shipping   as cur,
    r.payment / r.shipping   as bench,
    n.purchased / n.payment  as downstream,
    n.revenue / n.purchased  as aov
  from agg n
  join agg r on n.period = r.period
  where n.visitor_type = 'New visitor' and r.visitor_type = 'Returning visitor'
)

select
  period, days, new_shipping,
  round(100 * cur, 1)          as new_ship_to_pay,
  round(100 * bench, 1)        as returning_ship_to_pay,
  round(100 * (bench - cur), 1) as gap_pts,
  round(new_shipping * (bench - cur) * 0.25 * downstream * aov)             as value_25pct_in_period,
  round(new_shipping * (bench - cur) * 0.25 * downstream * aov * 92 / days) as value_25pct_per_quarter
from p
order by 1
