-- Смещение last-touch, описанное в дизайн-документе: Amazon получает завышенный
-- кредит по модели last_touch по сравнению с linear.
-- Нулевой результат = тест пройден; строка означает, что ожидаемое смещение не обнаружено.
select channel, rev_last_touch, rev_linear
from {{ ref('attribution_by_channel') }}
where channel = 'amazon'
  and not (rev_last_touch > rev_linear)
