# Stage 1: Builder
# Base image pinned by digest (tag: python:3.11-slim); Dependabot keeps it current.
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e AS builder
WORKDIR /app

RUN pip install uv

# Copy dependency files only
COPY pyproject.toml .
COPY uv.lock .

# Export dependencies excluding the project itself
# --no-emit-project prevents the editable self-install line
RUN uv export --no-dev --no-emit-project --no-hashes > requirements.txt

# Install dependencies to a prefix directory
RUN pip install --prefix=/install -r requirements.txt

# Stage 2: Runtime
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e AS runtime
WORKDIR /app

# Copy installed dependencies from builder
COPY --from=builder /install /usr/local

# Copy application code
COPY app/ ./app/
COPY scripts/ ./scripts/
COPY data/ ./data/

# Create required directories and an unprivileged user that owns /app
RUN mkdir -p mlflow_tracking \
    && useradd --system --no-create-home --uid 10001 app \
    && chown -R app:app /app

# Environment
ENV PYTHONPATH=/app
ENV APP_HOST=0.0.0.0
ENV APP_PORT=8000
ENV LOG_LEVEL=INFO
ENV COGNEE_SKIP_CONNECTION_TEST=true

USER app

EXPOSE 8000

CMD ["uvicorn", "app.main:create_app", "--factory", \
     "--host", "0.0.0.0", "--port", "8000"]
