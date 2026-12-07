# syntax=docker/dockerfile:1

# The base image is pinned by digest so builds are reproducible.
# Dependabot (.github/dependabot.yml) keeps the tag and digest up to date.

# ---- Builder stage: install dependencies into a virtual environment ----
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e AS builder

ENV PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1

RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:${PATH}"

COPY requirements.txt .
RUN pip install --requirement requirements.txt

# ---- Runtime stage: only the virtual environment and the app ----
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e

LABEL org.opencontainers.image.title="python-container-template" \
      org.opencontainers.image.description="A template for containerized Python applications" \
      org.opencontainers.image.licenses="MIT"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PATH="/app:/opt/venv/bin:${PATH}"

# Run as an unprivileged user. A numeric UID lets Kubernetes verify runAsNonRoot.
RUN groupadd --system --gid 10001 app \
    && useradd --system --uid 10001 --gid app --no-create-home --shell /usr/sbin/nologin app

COPY --from=builder /opt/venv /opt/venv

WORKDIR /app
# Executable and on PATH, so "main.py" runs from any directory in a debug shell.
# Owned by root, so the app user cannot modify it.
COPY --chmod=755 main.py .

USER 10001:10001

ENTRYPOINT ["python", "/app/main.py"]
