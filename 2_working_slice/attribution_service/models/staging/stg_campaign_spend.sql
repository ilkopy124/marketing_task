-- Типизация строк расходов по каналам/кампаниям для расчёта ROAS.

select
    cast("date" as date) as spend_date,
    channel,
    campaign_id,
    cast(spend as double) as spend
from {{ ref('campaign_spend') }}
