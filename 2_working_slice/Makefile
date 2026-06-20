.DEFAULT_GOAL := help
DBT := docker compose run --rm dbt dbt

# ─── окружение ────────────────────────────────────────────────────────────────

.PHONY: env
env: ## Создать .env из шаблона (если ещё нет)
	@if [ -f .env ]; then \
	  echo ".env уже существует — не трогаю"; \
	else \
	  cp .env.template .env && echo "создан .env из .env.template"; \
	fi

# ─── сборка образа ────────────────────────────────────────────────────────────

.PHONY: build
build: ## Собрать Docker-образ
	docker compose build

.PHONY: rebuild
rebuild: ## Пересобрать образ без кеша (после изменений в requirements.txt)
	docker compose build --no-cache

# ─── основные dbt-команды ─────────────────────────────────────────────────────

.PHONY: run
run: ## Полный прогон: seed + модели + тесты (dbt build)
	docker compose run --rm dbt

.PHONY: seed
seed: ## Загрузить сиды (CSV-данные)
	$(DBT) seed

.PHONY: models
models: ## Построить только модели (без тестов)
	$(DBT) run

.PHONY: test
test: ## Запустить все тесты
	$(DBT) test

.PHONY: fresh
fresh: ## Пересобрать состояние с нуля: удалить volume → build
	docker compose down -v
	docker compose run --rm dbt

# ─── инспекция результатов ────────────────────────────────────────────────────

.PHONY: show
show: ## Показать итоговую таблицу attribution_by_channel (10 строк)
	$(DBT) show -s attribution_by_channel --limit 10

.PHONY: show-weights
show-weights: ## Показать веса касаний (int_attribution_weights, 20 строк)
	$(DBT) show -s int_attribution_weights --limit 20

.PHONY: show-paths
show-paths: ## Показать пути атрибуции (int_attribution_paths, 20 строк)
	$(DBT) show -s int_attribution_paths --limit 20

# ─── dbt с фильтром по датам ──────────────────────────────────────────────────
# Пример: make run-dates DATE_FROM=2026-05-01 DATE_TO=2026-05-07

DATE_FROM ?=
DATE_TO   ?=
WINDOW    ?= 30
HALF_LIFE ?= 7.0

.PHONY: run-dates
run-dates: ## Прогон с фильтром по датам (DATE_FROM, DATE_TO, WINDOW, HALF_LIFE)
	$(DBT) build --vars \
	  '{date_from: $(DATE_FROM), date_to: $(DATE_TO), window_days: $(WINDOW), half_life_days: $(HALF_LIFE)}'

# ─── отладка и документация ───────────────────────────────────────────────────

.PHONY: compile
compile: ## Скомпилировать модели в SQL (без запуска)
	$(DBT) compile

.PHONY: docs
docs: ## Сгенерировать документацию dbt
	$(DBT) docs generate

.PHONY: debug
debug: ## Проверить подключение и конфиг dbt
	$(DBT) debug

.PHONY: deps
deps: ## Установить dbt-пакеты (packages.yml)
	$(DBT) deps

# ─── очистка ──────────────────────────────────────────────────────────────────

.PHONY: clean
clean: ## Удалить скомпилированные артефакты (target/)
	$(DBT) clean

.PHONY: clean-all
clean-all: ## Удалить образ, volume и артефакты
	docker compose down -v --rmi local

# ─── справка ──────────────────────────────────────────────────────────────────

.PHONY: help
help:
	@grep -E '^[a-zA-Z_-]+:.*##' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*##"}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'
