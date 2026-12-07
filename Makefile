APP = $(notdir $(CURDIR))
TAG = $(shell echo "$$(date +%F)-$$(git rev-parse --short HEAD)")

help: ## Display available targets
	@awk 'BEGIN {FS = ":.*## "}; /^[a-zA-Z0-9_-]+:.*## / {printf "\033[36m%-28s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

all: requirements lint test build ## Install dependencies, lint, test, and build the image

requirements: ## Install runtime dependencies from requirements.txt
	pip install --quiet --upgrade --requirement requirements.txt

development-requirements: requirements ## Install runtime and development dependencies
	pip install --quiet --upgrade --requirement development-requirements.txt

pre-commit-install: development-requirements ## Install the pre-commit git hooks
	pre-commit install

secrets-baseline: development-requirements ## Regenerate .secrets.baseline for review and commit
	detect-secrets scan --exclude-files '^\.secrets\.baseline$$' > .secrets.baseline

pre-commit-update: development-requirements ## Update hook versions and rerun pre-commit
	pre-commit autoupdate
	$(MAKE) pre-commit-run

pre-commit-run: development-requirements ## Run all pre-commit hooks on every file
	pre-commit run --all-files

pre-commit-clean: ## Uninstall the pre-commit git hooks
	pre-commit uninstall

lint: ## Lint Python files with ruff
	ruff check *.py

fmt: ## Format Python files and apply ruff fixes
	ruff format *.py
	ruff check --fix *.py

test: ## Run the unit tests
	python3 -m unittest --verbose --failfast

build: lint test ## Lint, test, and build the Docker image
	docker build --tag $(APP):$(TAG) .

shell: ## Open a shell in the image built by make build
	docker run --rm -it --entrypoint sh $(APP):$(TAG)

clean: ## Remove the container and local cache files
	docker container stop $(APP) || true
	docker container rm $(APP) || true
	@rm -rf ./__pycache__ ./tests/__pycache__ .ruff_cache
	@rm -f .*~ *.pyc

.PHONY: help all requirements lint fmt test build shell clean development-requirements pre-commit-install pre-commit-run pre-commit-update pre-commit-clean secrets-baseline
