# python-container-template-sha-256

A template repo for containerized, single-script Python applications. It gives you a `main.py`, tests, linting, security checks, a hardened container image and a CI/CD pipeline that publishes signed images to GitHub Container Registry.

This version of the template uses Git's SHA-256 object format (`git rev-parse --show-object-format` returns `sha256`). It was seeded from the SHA-1 template at [managedkaos/python-container-template](https://github.com/managedkaos/python-container-template).

## Requirements

- [uv](https://docs.astral.sh/uv/) 0.13 or later. uv installs the Python version in `.python-version` (3.15) if you don't have it.
- Docker, to build and run the image
- GNU Make

## Quick start

```bash
make development-requirements   # Install dependencies from uv.lock
make pre-commit-install         # Install the git hooks
make test                       # Run the tests
make build                      # Lint, test and build the image
make run ARGS=hello             # Run the image
```

Run `make` with no arguments to list every target.

## Project layout

The template uses a flat layout for simple, one-script apps:

| File | Purpose |
|---|---|
| `main.py` | The application. Replace `custom_function()` with your code. |
| `test_main.py` | pytest tests for `main.py` |
| `pyproject.toml` | Project metadata, dependencies and tool settings (ruff, pytest, coverage, bandit) |
| `uv.lock` | Locked dependency versions. Commit it. |
| `.python-version` | The Python version used locally, in CI and in the image |
| `Dockerfile` | Multi-stage image build |
| `.dockerignore` | Allow-list of files sent to the Docker build |
| `.pre-commit-config.yaml` | Git hooks for linting and security checks |
| `.secrets.baseline` | Known, reviewed findings for detect-secrets |
| `.github/workflows/publish-image-to-ghcr.yml` | CI/CD pipeline |
| `.github/dependabot.yml` | Automatic dependency updates |

### Starting a new project from the template

1. Rename the project in `pyproject.toml` (`name`, `description`) and in the `LABEL` block in the `Dockerfile`.
2. Replace `custom_function()` in `main.py` and update `test_main.py`.
3. Add dependencies with uv, as described in the next section.
4. If your app needs more files in the image, add `!<path>` lines to `.dockerignore` and `COPY` them in the `Dockerfile`.

## Dependencies

Dependencies are declared in `pyproject.toml` and locked in `uv.lock`. Use uv to change them, rather than editing the files by hand:

```bash
uv add requests          # Add a runtime dependency
uv add --dev mypy        # Add a development dependency
uv remove requests       # Remove a dependency
make upgrade             # Upgrade everything in uv.lock to the latest versions
```

The `uv-lock` pre-commit hook fails if `uv.lock` is out of date with `pyproject.toml`. Run `make lock` to fix it.

### Using a virtualenv outside the project

By default, uv creates the environment in `.venv` in the project directory. If a virtualenv is active when you run `make`, the Makefile tells uv to use it instead by setting `UV_PROJECT_ENVIRONMENT`, even if the virtualenv is outside the project. For `uv` commands you run directly, set it in your shell:

```bash
export UV_PROJECT_ENVIRONMENT="$VIRTUAL_ENV"
```

`uv sync` makes the environment match `uv.lock` exactly and removes anything else, so use one virtualenv per project.

## Testing

```bash
make test
```

This runs pytest with branch coverage. The run fails if coverage drops below 90%. Change `fail_under` in `pyproject.toml` to adjust the threshold.

## Linting and pre-commit hooks

```bash
make lint      # Check with ruff
make fmt       # Format with ruff and apply automatic fixes
make pre-commit-run
```

These hooks run on every commit:

- **uv-lock:** checks that `uv.lock` matches `pyproject.toml`
- **ruff:** linting (including security and modernization rules) and formatting
- **bandit:** security checks
- **detect-secrets:** blocks commits that contain new secrets
- **Standard checks:** merge conflicts, YAML/JSON/TOML validation, large files, trailing whitespace and missing newlines at end of file

If detect-secrets flags something that isn't a secret, run `make secrets-baseline`, review the changes to `.secrets.baseline` and commit them. To update the hook versions, run `make pre-commit-update`.

## The container image

```bash
make build                  # Build <project-dir>:<date>-<short-sha>
make run                    # Run with the default input
make run ARGS=hello         # Pass arguments to main.py
```

The image is hardened:

- Both the Python and uv base images are pinned by digest.
- Debian security updates are applied at build time, so fixes released after the base image was published are included.
- Dependencies are installed from `uv.lock` in a builder stage. The final image contains only the virtual environment and `main.py`, with no uv and no dev tools.
- The app runs as the unprivileged `app` user (UID 10001).
- `main.py` is owned by root, so the app can't modify its own code.

### Debugging

The image runs the app and exits, so there is usually no running container to `docker exec` into. Start a new container with a shell instead:

```bash
make build
make shell
```

`make shell` runs `docker run --rm -it --entrypoint sh <image>`. The shell starts in `/app` as the `app` user. The script is executable and on `PATH`, so you can run it from any directory:

```bash
main.py hello
```

To explore the code interactively, start Python as the entry point instead:

```bash
docker run --rm -it --entrypoint python <image>
>>> import main
>>> main.custom_function("hello")
```

## CI/CD pipeline

The workflow in `.github/workflows/publish-image-to-ghcr.yml` runs on pushes to `main`, on version tags (`v*.*.*`), on pull requests to `main`, and manually.

1. **lint** and **test** run in parallel.
2. **build** runs after both pass:
   1. Builds a linux/amd64 copy of the image and scans it with [Grype](https://github.com/anchore/grype). The build fails on high or critical vulnerabilities that have a fix available.
   2. Builds the image for linux/amd64 and linux/arm64, with an SBOM and provenance attestation.
   3. Except for pull requests, pushes the image to `ghcr.io/<owner>/<repo>` and signs it with [cosign](https://github.com/sigstore/cosign) keyless signing.

Images are tagged with:

| Tag | When |
|---|---|
| Short and full commit SHA | Every push |
| Branch name (for example `main`) | Pushes to a branch |
| `1.2.3`, `1.2` and `latest` | Pushing a `v1.2.3` tag |

Release tag builds don't use the shared GitHub Actions cache, so released images never depend on cached layers.

To verify an image signature:

```bash
cosign verify ghcr.io/<owner>/<repo>@<digest> \
  --certificate-identity-regexp 'https://github.com/<owner>/<repo>/' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

All actions are pinned to commit SHAs. Dependabot opens weekly pull requests to update GitHub Actions, the Docker base images and the Python dependencies.

## Make targets

| Target | Description |
|---|---|
| `make help` | Display available targets (the default) |
| `make all` | Install dependencies, lint, test and build the image |
| `make requirements` | Install locked runtime dependencies |
| `make development-requirements` | Install locked runtime and development dependencies |
| `make lock` | Update `uv.lock` after editing `pyproject.toml` |
| `make upgrade` | Upgrade all locked dependencies to their latest versions |
| `make pre-commit-install` | Install the pre-commit git hooks |
| `make pre-commit-run` | Run all pre-commit hooks on every file |
| `make pre-commit-update` | Update hook versions and rerun pre-commit |
| `make pre-commit-clean` | Uninstall the pre-commit git hooks |
| `make secrets-baseline` | Regenerate `.secrets.baseline` for review and commit |
| `make lint` | Lint Python files with ruff |
| `make fmt` | Format Python files and apply ruff fixes |
| `make test` | Run the unit tests with pytest and coverage |
| `make build` | Lint, test and build the Docker image |
| `make run` | Run the built image; pass arguments with `ARGS=...` |
| `make shell` | Open a shell in the built image |
| `make clean` | Remove the container and local cache files |
