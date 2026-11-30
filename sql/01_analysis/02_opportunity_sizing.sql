-- Revenue opportunity from improving new-visitor shipping -> payment conversion, in three scenarios.
with m as (
  select * from `charan22-dev-portfolio.checkout_leak.mart_funnel_daily`
),

by_visitor as (
  select
    if(is_first_session, 'new', 'returning') as visitor,
    sum(add_shipping_sessions) as shipping,
    sum(add_payment_sessions)  as payment,
    sum(purchase_sessions)     as purchased,
    sum(revenue_usd)           as revenue
  from m
  where is_first_session is not null
  group by 1
),

inputs as (
  select
    n.shipping                                as new_shipping_sessions,
    n.payment / n.shipping                    as current_rate,
    r.payment / r.shipping                    as benchmark_rate,
    n.purchased / n.payment                   as downstream_rate,
    n.revenue / n.purchased                   as aov_usd,
    (select sum(revenue_usd) from m)          as total_revenue
  from by_visitor n, by_visitor r
  where n.visitor = 'new' and r.visitor = 'returning'
)

select
  cast(scenario * 100 as int64)                                                         as pct_of_gap_closed,
  round(100 * current_rate, 1)                                                          as current_pct,
  round(100 * (current_rate + (benchmark_rate - current_rate) * scenario), 1)           as target_pct,
  round(new_shipping_sessions * (benchmark_rate - current_rate) * scenario)             as extra_payment_sessions,
  round(new_shipping_sessions * (benchmark_rate - current_rate) * scenario * downstream_rate)            as extra_orders,
  round(new_shipping_sessions * (benchmark_rate - current_rate) * scenario * downstream_rate * aov_usd)  as extra_revenue_usd,
  round(100 * new_shipping_sessions * (benchmark_rate - current_rate) * scenario * downstream_rate * aov_usd / total_revenue, 1) as uplift_pct_of_total
from inputs, unnest([0.25, 0.5, 1.0]) as scenario
order by 1
