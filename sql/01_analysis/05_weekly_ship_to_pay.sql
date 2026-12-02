-- Weekly shipping -> payment rate, new vs returning visitors: did the gap change over time?
select
  date_trunc(session_date, isoweek) as week_start,
  sum(if(visitor_type = 'New visitor', add_shipping_sessions, 0)) as new_shipping_sessions,
  round(100 * safe_divide(sum(if(visitor_type = 'New visitor', add_payment_sessions, 0)),
                          sum(if(visitor_type = 'New visitor', add_shipping_sessions, 0))), 1) as new_ship_to_pay,
  round(100 * safe_divide(sum(if(visitor_type = 'Returning visitor', add_payment_sessions, 0)),
                          sum(if(visitor_type = 'Returning visitor', add_shipping_sessions, 0))), 1) as returning_ship_to_pay
from `charan22-dev-portfolio.checkout_leak.mart_funnel_daily`
group by 1
order by 1
