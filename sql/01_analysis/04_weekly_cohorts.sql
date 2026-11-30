-- Weekly retention: % of new users (by first-visit week) who come back N weeks later. NULL = not enough data yet.
with s as (
  select * from `charan22-dev-portfolio.checkout_leak.int_sessions`
),

cohorts as (
  select user_pseudo_id, date_trunc(min(session_date), week(monday)) as cohort_week
  from s
  where is_first_session
  group by 1
),

activity as (
  select distinct
    c.user_pseudo_id,
    c.cohort_week,
    date_diff(date_trunc(s.session_date, week(monday)), c.cohort_week, week(monday)) as wk
  from s
  join cohorts c using (user_pseudo_id)
),

last_week as (
  select date_trunc(max(session_date), week(monday)) as lw from s
)

select
  cohort_week,
  count(distinct if(wk = 0, user_pseudo_id, null)) as new_users,
  if(date_add(cohort_week, interval 1 week) <= lw, round(100 * count(distinct if(wk = 1, user_pseudo_id, null)) / count(distinct if(wk = 0, user_pseudo_id, null)), 1), null) as wk1_pct,
  if(date_add(cohort_week, interval 2 week) <= lw, round(100 * count(distinct if(wk = 2, user_pseudo_id, null)) / count(distinct if(wk = 0, user_pseudo_id, null)), 1), null) as wk2_pct,
  if(date_add(cohort_week, interval 4 week) <= lw, round(100 * count(distinct if(wk = 4, user_pseudo_id, null)) / count(distinct if(wk = 0, user_pseudo_id, null)), 1), null) as wk4_pct,
  if(date_add(cohort_week, interval 8 week) <= lw, round(100 * count(distinct if(wk = 8, user_pseudo_id, null)) / count(distinct if(wk = 0, user_pseudo_id, null)), 1), null) as wk8_pct
from activity, last_week
group by cohort_week, lw
order by cohort_week
