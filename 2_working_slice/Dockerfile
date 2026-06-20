# dbt-duckdb attribution service, containerized.
# Build context is the attribution/ root; the dbt project lives in attribution_service/.
FROM python:3.11-slim

# dbt resolves dbt_project.yml from the workdir and profiles.yml from DBT_PROFILES_DIR;
# both point at the project dir so no --profiles-dir flag is needed.
ENV PIP_NO_CACHE_DIR=1 \
    PYTHONUNBUFFERED=1 \
    DBT_PROFILES_DIR=/usr/app/attribution_service

WORKDIR /usr/app

# Install deps first for layer caching (root requirements.txt = dbt-core + dbt-duckdb).
COPY requirements.txt .
RUN pip install -r requirements.txt

# Copy the dbt project (.dockerignore keeps target/, logs/ and the local duckdb out).
COPY attribution_service/ ./attribution_service/

WORKDIR /usr/app/attribution_service

# Default: seed + run + test in one shot. Override with e.g.
#   docker run --rm attribution-dbt dbt test
CMD ["dbt", "build"]
