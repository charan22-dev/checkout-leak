-- Funnel step conversion by segment, with a 95% margin of error on the shipping -> payment rate.
with m as (
  select * from `charan22-dev-portfolio.checkout_leak.mart_funnel_daily`
),

seg as (
  select 'device' as dimension, device_category as segment,
         sessions, view_item_sessions, add_to_cart_sessions, begin_checkout_sessions,
         add_shipping_sessions, add_payment_sessions, purchase_sessions, revenue_usd
  from m
  union all
  select 'visitor',
         case when is_first_session then 'new' when not is_first_session then 'returning' else 'unknown' end,
         sessions, view_item_sessions, add_to_cart_sessions, begin_checkout_sessions,
         add_shipping_sessions, add_payment_sessions, purchase_sessions, revenue_usd
  from m
  union all
  select 'first_user_medium', first_user_medium,
         sessions, view_item_sessions, add_to_cart_sessions, begin_checkout_sessions,
         add_shipping_sessions, add_payment_sessions, purchase_sessions, revenue_usd
  from m
),

agg as (
  select dimension, segment,
         sum(sessions) as sessions, sum(view_item_sessions) as viewed, sum(add_to_cart_sessions) as carted,
         sum(begin_checkout_sessions) as checkout, sum(add_shipping_sessions) as shipping,
         sum(add_payment_sessions) as payment, sum(purchase_sessions) as purchased, sum(revenue_usd) as revenue
  from seg
  group by 1, 2
)

select
  dimension,
  segment,
  sessions,
  shipping,
  round(100 * safe_divide(carted, viewed), 1)      as view_to_cart,
  round(100 * safe_divide(checkout, carted), 1)    as cart_to_checkout,
  round(100 * safe_divide(payment, shipping), 1)   as ship_to_pay,
  round(100 * 1.96 * sqrt(safe_divide(payment, shipping) * (1 - safe_divide(payment, shipping)) / shipping), 1) as ship_to_pay_margin,
  round(100 * safe_divide(purchased, payment), 1)  as pay_to_purchase,
  round(100 * safe_divide(purchased, checkout), 1) as checkout_to_purchase,
  round(safe_divide(revenue, purchased), 2)        as aov_usd
from agg
where shipping >= 100
order by dimension, shipping desc
