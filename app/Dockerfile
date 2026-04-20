# syntax=docker/dockerfile:1.7

############################
# Stage 1 — builder
############################
FROM python:3.12-alpine AS builder

ENV PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /build
COPY requirements.txt .

# Install into /usr/local so the runtime stage can copy it straight into
# Python's default prefix — no PYTHONPATH fiddling required.
RUN pip install --prefix=/usr/local -r requirements.txt

############################
# Stage 2 — runtime
############################
FROM python:3.12-alpine

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080

# Dedicated non-root user/group.
RUN addgroup -S app && adduser -S -G app -u 10001 app

# Copy installed packages + console scripts from the builder.
COPY --from=builder /usr/local/lib/python3.12/site-packages /usr/local/lib/python3.12/site-packages
COPY --from=builder /usr/local/bin /usr/local/bin

WORKDIR /app
COPY --chown=app:app main.py /app/main.py

USER app

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD wget -qO- http://127.0.0.1:${PORT}/health || exit 1

# 2 workers x 4 threads is plenty for this tiny service and keeps memory low.
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "--threads", "4", \
     "--access-logfile", "-", "--error-logfile", "-", "main:app"]
