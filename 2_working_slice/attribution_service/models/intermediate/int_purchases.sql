-- Одна строка на конверсию. prev_purchase_ts ограничивает путь для повторных покупателей.
-- Фильтр по дате конверсии обеспечивает единое окно для ROAS
-- (date_to включительно → исключающая верхняя граница через + INTERVAL 1 DAY).

select
    user_id,
    ts as purchase_ts,
    revenue,
    row_number() over () as conv_id,
    lag(ts) over (partition by user_id order by ts) as prev_purchase_ts
from {{ ref('stg_touchpoints') }}
where event_type = 'purchase'
{% if var('date_from') is not none %}
  and ts >= timestamp '{{ var('date_from') }}'
{% endif %}
{% if var('date_to') is not none %}
  and ts <  timestamp '{{ var('date_to') }}' + interval 1 day
{% endif %}
