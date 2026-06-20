-- Привязываем каждое подходящее касание к конверсии, которой оно предшествует.
-- Покупки не являются зачтёнными касаниями; учитываются только impression/click
-- внутри окна атрибуции и после предыдущей покупки пользователя.

select
    p.conv_id,
    p.revenue,
    t.channel,
    row_number() over (partition by p.conv_id order by t.ts) as rn,
    count(*)     over (partition by p.conv_id)               as n,
    epoch(p.purchase_ts - t.ts) / 86400.0                    as days_to_conv
from {{ ref('int_purchases') }} p
join {{ ref('stg_touchpoints') }} t
  on  t.user_id = p.user_id
  and t.event_type in ('impression', 'click')
  and t.ts <= p.purchase_ts
  and t.ts >  coalesce(p.prev_purchase_ts, timestamp '1900-01-01')
  and t.ts >= p.purchase_ts - (interval 1 day) * {{ var('window_days') }}
