-- Ни одна модель не должна присваивать отрицательный кредит.
-- Возвращает каналы-нарушители; нулевой результат = тест пройден.
{% set tol = 1e-6 %}
{% set cols = [
    'rev_last_touch', 'rev_first_touch', 'rev_linear', 'rev_position', 'rev_time_decay',
    'conv_last_touch', 'conv_first_touch', 'conv_linear', 'conv_position', 'conv_time_decay'
] %}
select channel
from {{ ref('attribution_by_channel') }}
where
{% for c in cols %}
    {{ c }} < -{{ tol }}{{ ' or' if not loop.last }}
{% endfor %}
