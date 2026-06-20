-- Инвариант сохранения кредита: для каждой модели зачтённая выручка должна совпадать
-- с общей выручкой от покупок, а зачтённые конверсии — с количеством покупок.
-- Кредит каждой конверсии полностью распределяется по пути касаний.
--
-- Сингулярный тест считается пройденным при нулевом результате; любая строка
-- означает модель, не прошедшую сверку с эталоном.
-- Запускать без date_from/date_to (по умолчанию) — сравнение идёт с полным объёмом покупок.
{% set tol = 1e-6 %}

with totals as (
    select
        sum(rev_last_touch)   as rev_last_touch,
        sum(rev_first_touch)  as rev_first_touch,
        sum(rev_linear)       as rev_linear,
        sum(rev_position)     as rev_position,
        sum(rev_time_decay)   as rev_time_decay,
        sum(conv_last_touch)  as conv_last_touch,
        sum(conv_first_touch) as conv_first_touch,
        sum(conv_linear)      as conv_linear,
        sum(conv_position)    as conv_position,
        sum(conv_time_decay)  as conv_time_decay
    from {{ ref('attribution_by_channel') }}
),

-- Эталонные значения: суммарная выручка и количество покупок из сырых данных
truth as (
    select
        sum(revenue) as total_rev,
        count(*)     as total_conv
    from {{ ref('stg_touchpoints') }}
    where event_type = 'purchase'
),

checks as (
    {% for m in ['last_touch', 'first_touch', 'linear', 'position', 'time_decay'] %}
    select 'rev_{{ m }}'  as metric, t.rev_{{ m }}  as got, g.total_rev  as want from totals t, truth g
    union all
    select 'conv_{{ m }}' as metric, t.conv_{{ m }} as got, g.total_conv as want from totals t, truth g
    {{ 'union all' if not loop.last }}
    {% endfor %}
)

select *
from checks
where abs(got - want) > {{ tol }}
