-- Типизация и переименование событий касания/покупки (impression | click | purchase).

select
    user_id,
    channel,
    campaign_id,
    event_type,
    cast(revenue as double)        as revenue,
    cast("timestamp" as timestamp) as ts
from {{ ref('touchpoints') }}
