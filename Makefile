APP = $(notdir $(CURDIR))
TAG = $(shell echo "$$(date +%F)-$$(git rev-parse --short HEAD)")

# Use the active virtualenv (even outside the project) as uv's project environment.
# Without an active virtualenv, uv uses .venv in the project directory.
ifdef VIRTUAL_ENV
export UV_PROJECT_ENVIRONMENT := $(VIRTUAL_ENV)
endif

help: ## Display available targets
	@awk 'BEGIN {FS = ":.*## "}; /^[a-zA-Z0-9_-]+:.*## / {printf "\033[36m%-28s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

all: development-requirements lint test build ## Install dependencies, lint, test, and build the image

requirements: ## Install locked runtime dependencies with uv
	uv sync --locked --no-dev

development-requirements: ## Install locked runtime and development dependencies
	uv sync --locked

lock: ## Update uv.lock after editing pyproject.toml
	uv lock

upgrade: ## Upgrade all locked dependencies to their latest versions
	uv lock --upgrade
	uv sync

pre-commit-install: development-requirements ## Install the pre-commit git hooks
	uv run pre-commit install

secrets-baseline: development-requirements ## Regenerate .secrets.baseline for review and commit
	uv run detect-secrets scan --exclude-files '^\.secrets\.baseline$$' > .secrets.baseline

pre-commit-update: development-requirements ## Update hook versions and rerun pre-commit
	uv run pre-commit autoupdate
	$(MAKE) pre-commit-run

pre-commit-run: development-requirements ## Run all pre-commit hooks on every file
	uv run pre-commit run --all-files

pre-commit-clean: ## Uninstall the pre-commit git hooks
	uv run pre-commit uninstall

lint: development-requirements ## Lint Python files with ruff
	uv run ruff check .

fmt: development-requirements ## Format Python files and apply ruff fixes
	uv run ruff format .
	uv run ruff check --fix .

test: development-requirements ## Run the unit tests with pytest and coverage
	uv run pytest

build: lint test ## Lint, test, and build the Docker image
	docker build --tag $(APP):$(TAG) .

run: ## Run the built image; pass arguments with ARGS=...
	docker run --rm --name $(APP) $(APP):$(TAG) $(ARGS)

shell: ## Open a shell in the image built by make build
	docker run --rm -it --entrypoint sh $(APP):$(TAG)

clean: ## Remove the container and local cache files
	docker container stop $(APP) || true
	docker container rm $(APP) || true
	@rm -rf ./__pycache__ ./tests/__pycache__ .ruff_cache .pytest_cache .coverage
	@rm -f .*~ *.pyc

.PHONY: help all requirements lint fmt test build run shell clean development-requirements lock upgrade pre-commit-install pre-commit-run pre-commit-update pre-commit-clean secrets-baseline
