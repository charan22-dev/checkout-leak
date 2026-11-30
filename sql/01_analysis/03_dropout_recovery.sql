-- First-time visitors who dropped between shipping and payment: did they return and buy within 30 days?
with s as (
  select * from `charan22-dev-portfolio.checkout_leak.int_sessions`
),

first_sessions as (
  select * from s
  where is_first_session
  qualify row_number() over (partition by user_pseudo_id order by session_start_ts) = 1
),

dropouts as (
  select user_pseudo_id, session_start_ts
  from first_sessions
  where reached_shipping and not reached_payment
    and session_date <= date '2021-01-01'   -- full 30-day follow-up window for everyone
),

follow_up as (
  select
    d.user_pseudo_id,
    count(s.session_key)            as later_sessions,
    countif(s.reached_purchase)     as later_purchase_sessions,
    coalesce(sum(s.revenue_usd), 0) as later_revenue
  from dropouts d
  left join s
    on  s.user_pseudo_id   = d.user_pseudo_id
    and s.session_start_ts > d.session_start_ts
    and s.session_start_ts <= timestamp_add(d.session_start_ts, interval 30 day)
  group by 1
)

select
  count(*)                                                       as dropout_users,
  countif(later_sessions > 0)                                    as came_back,
  round(100 * countif(later_sessions > 0) / count(*), 1)         as came_back_pct,
  countif(later_purchase_sessions > 0)                           as bought_within_30d,
  round(100 * countif(later_purchase_sessions > 0) / count(*), 1) as bought_pct,
  round(sum(later_revenue))                                      as recovered_revenue_usd
from follow_up
