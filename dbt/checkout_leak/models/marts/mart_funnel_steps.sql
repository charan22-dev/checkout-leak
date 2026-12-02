-- Long format for the dashboard funnel chart: one row per day x segment x funnel step.
select session_date, device_category, visitor_type, step_name, step_sessions
from {{ ref('mart_funnel_daily') }}
unpivot (step_sessions for step_name in (
  sessions                as '1 All sessions',
  view_item_sessions      as '2 View item',
  add_to_cart_sessions    as '3 Add to cart',
  begin_checkout_sessions as '4 Begin checkout',
  add_shipping_sessions   as '5 Add shipping',
  add_payment_sessions    as '6 Add payment',
  purchase_sessions       as '7 Purchase'
))
