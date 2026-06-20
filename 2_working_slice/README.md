# Attribution Service

Многоканальная атрибуция маркетинга, реализованная как **dbt-проект на DuckDB**.

Вычисляет зачтённые конверсии, выручку и ROAS по пяти моделям атрибуции для каждого канала.
Числа считаются в SQL (не языковой моделью) — это локальный аналог продакшн-пайплайна
над таблицей `fct_touchpoints` в BigQuery (дизайн-документ §2.2 / §5).

## Структура

```
attribution/
├── Dockerfile                        # контейнер с dbt-duckdb
├── docker-compose.yml                # обёртка с персистентным volume
├── .env.template                     # шаблон конфига окружения (коммитится)
├── .env                              # локальный конфиг (в git не коммитится)
├── Makefile                          # удобные команды (make help)
├── requirements.txt                  # dbt-core + dbt-duckdb
└── attribution_service/              # dbt-проект
    ├── dbt_project.yml               # конфиг + переменные (окно, даты, half-life)
    ├── profiles.yml                  # таргет duckdb (путь через DBT_DUCKDB_PATH)
    ├── seeds/                        # тестовые CSV-данные
    │   ├── touchpoints.csv           # касания и покупки пользователей
    │   └── campaign_spend.csv        # ежедневные расходы по каналам
    ├── models/
    │   ├── staging/                  # типизация и переименование сырых данных
    │   ├── intermediate/             # purchases → paths → weights
    │   └── marts/
    │       └── attribution_by_channel.sql   # итоговая таблица
    └── tests/                        # сингулярные тесты-инварианты
```

## DAG

```
seeds                staging                    intermediate                              marts
─────                ───────                    ────────────                              ─────
touchpoints     ──▶  stg_touchpoints      ──┬──▶  int_purchases
campaign_spend  ──▶  stg_campaign_spend   │        └──▶  int_attribution_paths
                                          │                └──▶  int_attribution_weights ──▶  attribution_by_channel
                                          └──────────────────────────────────────────────────────────────▲ (spend)
```

## Модели атрибуции

| Модель | Правило распределения кредита |
|---|---|
| `last_touch` | 100% последнему касанию перед конверсией |
| `first_touch` | 100% первому касанию |
| `linear` | равномерно по всем касаниям |
| `time_decay` | экспоненциально, больше ближе к конверсии (half-life) |
| `position_based` | 40% первому, 40% последнему, 20% — на середину (U-shaped) |

## Быстрый старт

```bash
make env      # создать .env из .env.template (один раз)
make build    # собрать образ
make run      # seed + модели + тесты
make show     # посмотреть итоговую таблицу
```

Шаг `make env` необязателен: у всех переменных в `docker-compose.yml` есть
дефолты, поэтому compose работает и без `.env`. Файл нужен, когда хочешь
переопределить конфиг.

## Окружение (`.env`)

Инфраструктурный конфиг вынесен в `.env` (эталон — `.env.template`,
`docker-compose` читает `.env` автоматически). `.env` в git не коммитится.

```bash
cp .env.template .env   # или make env
```

| Переменная | По умолчанию | Описание |
|---|---|---|
| `IMAGE_NAME` | `attribution-dbt` | имя собираемого образа |
| `IMAGE_TAG` | `latest` | тег образа |
| `DBT_PROFILES_DIR` | `/usr/app/attribution_service` | где dbt ищет `profiles.yml` |
| `DBT_TARGET` | `dev` | какой output из `profiles.yml` использовать |
| `DBT_DUCKDB_PATH` | `/usr/app/state/attribution.duckdb` | путь к файлу состояния DuckDB на volume |
| `DBT_THREADS` | `4` | число потоков подключения DuckDB |

> В `.env` живёт только конфиг окружения. Параметры конкретного прогона
> (`date_from`, `date_to`, `window_days`, `half_life_days`) задаются per-run
> через `--vars` или `make run-dates` — см. раздел «Переменные» ниже.

Полный список команд:

```
make help
```

## Переменные

Задаются через `--vars` или через `make run-dates`:

| Переменная | По умолчанию | Описание |
|---|---|---|
| `date_from` | `null` | нижняя граница даты конверсии (включительно) |
| `date_to` | `null` | верхняя граница даты конверсии (включительно) |
| `window_days` | `30` | окно атрибуции (дней до конверсии) |
| `half_life_days` | `7.0` | период полураспада для модели `time_decay` |

```bash
make run-dates DATE_FROM=2026-05-01 DATE_TO=2026-05-07 WINDOW=30 HALF_LIFE=7
```

или напрямую через Docker:

```bash
docker compose run --rm dbt dbt build \
  --vars '{date_from: 2026-05-01, date_to: 2026-05-07, window_days: 30, half_life_days: 7}'
```

## Тесты

Три сингулярных теста воспроизводят инварианты из оригинального Python-среза:

| Тест | Что проверяет |
|---|---|
| `assert_credit_conserved` | зачтённая выручка и конверсии совпадают с эталоном по каждой модели |
| `assert_no_negative_credit` | ни один канал не получает отрицательный кредит |
| `assert_last_touch_overcredits_amazon` | Amazon получает завышенный кредит по `last_touch` vs `linear` |

> Тест `assert_credit_conserved` сравнивается с **полным** объёмом покупок —
> запускать без `date_from`/`date_to` (поведение по умолчанию).

## Продакшн

В продакшене этот проект таргетируется на BigQuery: достаточно сменить адаптер
в `profiles.yml` и указать таблицу `fct_touchpoints` как источник вместо сидов.
SQL написан без DuckDB-специфики — переноса не потребуется.
