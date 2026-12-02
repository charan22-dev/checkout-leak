-- The long-format table must hold exactly the same session totals as the daily mart.
with steps as (select sum(step_sessions) as n from {{ ref('mart_funnel_steps') }} where step_name = '1 All sessions'),
     daily as (select sum(sessions) as n from {{ ref('mart_funnel_daily') }})
select * from steps, daily where steps.n != daily.n
