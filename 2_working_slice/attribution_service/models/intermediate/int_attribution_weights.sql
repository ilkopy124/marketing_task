-- Вес каждого касания для каждой модели. Сумма весов в пределах conv_id всегда равна 1.0 —
-- это и обеспечивает инвариант сохранения кредита (см. tests/).

{% set hl = var('half_life_days') %}

select
    conv_id,
    channel,
    revenue,
    case when rn = n then 1.0 else 0.0 end as w_last_touch,
    case when rn = 1 then 1.0 else 0.0 end as w_first_touch,
    1.0 / n                                as w_linear,
    case
        when n = 1            then 1.0
        when n = 2            then 0.5
        when rn = 1 or rn = n then 0.4
        else 0.2 / (n - 2)
    end                                    as w_position,
    pow(0.5, days_to_conv / {{ hl }})
      / sum(pow(0.5, days_to_conv / {{ hl }})) over (partition by conv_id)
                                           as w_time_decay
from {{ ref('int_attribution_paths') }}
