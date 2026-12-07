# syntax=docker/dockerfile:1

# The base image is pinned by digest so builds are reproducible.
# Dependabot (.github/dependabot.yml) keeps the tag and digest up to date.

# uv is copied from its official image, pinned by digest like the base image.
FROM ghcr.io/astral-sh/uv:0.13.13@sha256:b22461f453ec935bce4a4c3f81f6a0b108868936a28d19ba268187a561bb27af AS uv

# ---- Builder stage: install locked runtime dependencies into a virtual environment ----
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e AS builder

COPY --from=uv /uv /usr/local/bin/uv

# Use the base image's Python, create the environment at /opt/venv,
# and precompile bytecode so the read-only runtime doesn't need to write it.
ENV UV_PYTHON_DOWNLOADS=never \
    UV_PROJECT_ENVIRONMENT=/opt/venv \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy

WORKDIR /build
COPY pyproject.toml uv.lock .python-version ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --locked --no-dev

# ---- Runtime stage: only the virtual environment and the app ----
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e

LABEL org.opencontainers.image.title="python-container-template" \
      org.opencontainers.image.description="A template for containerized Python applications" \
      org.opencontainers.image.licenses="MIT"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PATH="/app:/opt/venv/bin:${PATH}"

# Apply Debian security updates published since the base image was built.
# This keeps the image patched when Debian releases fixes before the base image
# is republished. The trade-off: builds of the same commit can differ by the
# updates available on the day they're built.
RUN apt-get update \
    && apt-get upgrade -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/*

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
