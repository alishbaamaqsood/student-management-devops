# ---------------------------------------------------------------
# Student Management System - Docker image (Task 4)
# ---------------------------------------------------------------
FROM python:3.12-slim

ARG APP_VERSION=1.0.0

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    APP_VERSION=${APP_VERSION} \
    PORT=5000

LABEL org.opencontainers.image.title="student-management-system" \
      org.opencontainers.image.version="${APP_VERSION}"

WORKDIR /app

# Install dependencies first to take advantage of Docker layer caching
COPY app/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application source
COPY app/ .

# Run as an unprivileged user
RUN useradd --create-home appuser && chown -R appuser /app
USER appuser

EXPOSE 5000

HEALTHCHECK --interval=15s --timeout=3s --start-period=10s --retries=3 \
  CMD python -c "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://localhost:5000/health').status==200 else 1)"

# --preload: create DB tables once in the master process before forking workers
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--preload", "app:create_app()"]
