-- Одна строка на канал: зачтённые конверсии и выручка по каждой модели, расходы и ROAS.
-- dbt-эквивалент DataFrame, который возвращает run_attribution() —
-- числа считаются в SQL, не языковой моделью.

with weighted as (
    select * from {{ ref('int_attribution_weights') }}
),

spend as (
    select channel, sum(spend) as spend
    from {{ ref('stg_campaign_spend') }}
    where 1 = 1
    {% if var('date_from') is not none %} and spend_date >= date '{{ var('date_from') }}' {% endif %}
    {% if var('date_to')   is not none %} and spend_date <= date '{{ var('date_to') }}'   {% endif %}
    group by channel
),

credited as (
    select
        w.channel,
        sum(w_last_touch)            as conv_last_touch,
        sum(w_last_touch  * revenue) as rev_last_touch,
        sum(w_first_touch)           as conv_first_touch,
        sum(w_first_touch * revenue) as rev_first_touch,
        sum(w_linear)                as conv_linear,
        sum(w_linear      * revenue) as rev_linear,
        sum(w_position)              as conv_position,
        sum(w_position    * revenue) as rev_position,
        sum(w_time_decay)            as conv_time_decay,
        sum(w_time_decay  * revenue) as rev_time_decay
    from weighted w
    group by w.channel
)

select
    c.*,
    s.spend,
    {% for m in ['last_touch', 'first_touch', 'linear', 'position', 'time_decay'] %}
    c.rev_{{ m }} / nullif(s.spend, 0) as roas_{{ m }}{{ ',' if not loop.last }}
    {% endfor %}
from credited c
left join spend s using (channel)
order by c.channel
