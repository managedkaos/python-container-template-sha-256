# Proposed Updates

Review date: 2026-12-07

**Status (2026-12-07):** Every item in sections 1–7 is done, except where noted. Changes to the CI/CD workflow still need to be confirmed by a GitHub Actions run on a pull request. The item under "For Consideration" is not started.

These are the findings from a review of the template, with a proposed fix for each. They are listed most urgent first. Version numbers were checked against the latest upstream releases on the review date.

## 1. Bugs that break things today

### 1.1 `main.py` crashes when run without an argument

- **Status:** Done. Added `main(argv)` with `argparse`, plus tests for running with and without an argument.
- **Finding:** `main.py` works out `input_value`, but then passes `sys.argv[1]` to `custom_function()` anyway (`main.py:22`). Running the script with no argument raises `IndexError: list index out of range`. Running the container with no argument (`docker run <image>`) crashes the same way.
- **Remediation:** Pass `input_value` to `custom_function()`. Better still, add a `main(argv)` function that uses `argparse`, so the entry point can be tested.

### 1.2 `.pre-commit-config.yaml` is missing

- **Status:** Done. Added `.pre-commit-config.yaml` with the standard checks, ruff, bandit and detect-secrets.
- **Finding:** `make pre-commit-run` and the CI lint job both call pre-commit, but the repository has no `.pre-commit-config.yaml`, so both fail.
- **Remediation:** Add a `.pre-commit-config.yaml` with these hooks:
  - ruff (lint and format)
  - bandit
  - detect-secrets
  - the standard `pre-commit-hooks` checks listed in the README: merge conflicts, YAML and JSON validation, large files, trailing whitespace and end-of-file fixes

### 1.3 The secrets baseline is regenerated on every run

- **Status:** Done. `pre-commit-install` no longer writes the baseline; `make secrets-baseline` does, on demand. The baseline is generated and CI only runs the hooks.
- **Finding:** The `pre-commit-install` target overwrites `.secrets.baseline` every time it runs, and CI runs that target. The secrets check then compares the code against a baseline generated from that same code, so it can never fail.
- **Remediation:** Generate the baseline once and commit it. You could add a `make secrets-baseline` target for this. In CI, only run `pre-commit run --all-files`.

### 1.4 The arm64 image build has no emulation

- **Status:** Done. Added `docker/setup-qemu-action` before the Buildx setup. Needs to be confirmed by a GitHub Actions run.
- **Finding:** The build job targets `linux/arm64` on an amd64 runner but never sets up `docker/setup-qemu-action`, so the arm64 `RUN pip install` step fails.
- **Remediation:** Add `docker/setup-qemu-action` before the Buildx setup. Or build each platform natively, with arm64 on `ubuntu-24.04-arm` runners, and merge the results into one multi-platform manifest.

### 1.5 The artifact name refers to a matrix that doesn't exist

- **Status:** Done. The artifact is now named `docker-metadata`. Needs to be confirmed by a GitHub Actions run.
- **Finding:** The "Archive metadata" step names its artifact with `${{ matrix.context }}`, but the job has no matrix, so the file is uploaded as `metadata-.json`.
- **Remediation:** Use a fixed name such as `metadata.json`, or add the matrix if more than one build context is planned.

### 1.6 The LICENSE year was changed backwards

- **Status:** Done. Used the range `2024-2026`.
- **Finding:** An uncommitted change in `LICENSE` moves the copyright year from 2026 back to 2024.
- **Remediation:** Revert the change, or use a range such as `2024-2026`.

## 2. Outdated versions

### 2.1 Python runtime (decision: 3.15)

- **Status:** Done. Python 3.15 in the Dockerfile, CI and `pyproject.toml`, plus a `.python-version` file.
- **Finding:** The Dockerfile, the CI workflow and `pyproject.toml` all target Python 3.14. The latest release is 3.15 (3.15.2, released October 2026). Python 3.14 receives bug fixes until 2027-10.
- **Remediation:** Move to Python 3.15 in all three places: the Dockerfile `FROM`, CI `python-version`, and `requires-python`, `classifiers` and ruff `target-version` in `pyproject.toml`. Before switching, check that your dependencies publish 3.15 wheels.
- **Decision:** Target Python 3.15. If uv is used (5.1), also pin the version in a `.python-version` file so local, CI and container builds all match.

### 2.2 GitHub Actions versions

- **Status:** Done. All actions upgraded to the latest releases listed in the table. The release notes for each skipped major version were reviewed; the only relevant change is the Node 24 runtime, which needs Actions Runner 2.327.1 or later. Needs to be confirmed by a GitHub Actions run.
- **Finding:** Every action in the workflow is at least one major version behind.

  | Action | Current | Latest |
  |---|---|---|
  | `actions/checkout` | v5 | v7 (v7.0.1) |
  | `actions/setup-python` | v6 | v7 (v7.1.0) |
  | `actions/upload-artifact` | v4 | v7 (v7.0.2) |
  | `docker/setup-buildx-action` | v3 | v4 (v4.4.1) |
  | `docker/login-action` | v3 | v4 (v4.8.0) |
  | `docker/metadata-action` | v5 | v6 (v6.2.0) |
  | `docker/build-push-action` | v6 | v7 (v7.4.0) |

- **Remediation:** Upgrade to the latest major versions, and review each action's release notes for breaking changes.

### 2.3 Actions are referenced by version tags

- **Status:** Done. Every action is pinned to a full commit SHA with a version comment, and `.github/dependabot.yml` keeps the pins current.
- **Finding:** Each action is referenced by a version tag such as `@v5`. Tags can be moved to point at different code, so a compromised or retagged action would run in CI without notice.
- **Remediation:** Pin each action to a full commit SHA and note the version in a comment, for example `actions/checkout@<sha> # v7.0.1`. Add Dependabot or Renovate to keep the pins up to date.

## 3. Container hardening (`Dockerfile`)

### 3.1 The base image isn't pinned

- **Status:** Done. Both stages use `python:3.15-slim@sha256:...`, and the uv image is pinned by digest too. Dependabot updates both.
- **Finding:** `FROM python:3.14-slim` is a tag that changes over time, so builds can't be reproduced.
- **Remediation:** Pin the image by digest (`python:3.15-slim@sha256:...`) and let Dependabot update the digest.

### 3.2 The container runs as root

- **Status:** Done. The container runs as the `app` user (UID and GID 10001), and the app files are owned by root.
- **Finding:** The Dockerfile never sets a user, so the application runs as root.
- **Remediation:** Create a non-root user and switch to it with `USER` before the `ENTRYPOINT`.

### 3.3 Python environment variables aren't set

- **Status:** Done.
- **Finding:** The Python and pip environment variables commonly used in containers aren't set.
- **Remediation:** Set `PYTHONDONTWRITEBYTECODE=1`, `PYTHONUNBUFFERED=1` and `PIP_DISABLE_PIP_VERSION_CHECK=1`.

### 3.4 There's a redundant step, and the app is copied into a system directory

- **Status:** Done. The app is in `/app`. For debugging, `main.py` also has a shebang, is copied with mode 755 and `/app` is on `PATH`, so `main.py` runs from any directory in a shell. The entry point stays `python /app/main.py`.
- **Finding:** `RUN mkdir /work` does nothing useful, because `WORKDIR` already creates the directory. `main.py` is copied into `/usr/local/bin`, which is a system directory.
- **Remediation:** Remove the `mkdir` step. Copy the application into a dedicated directory such as `/app`.

### 3.5 It's a single-stage build

- **Status:** Done. The builder stage installs the locked runtime dependencies with uv into `/opt/venv`, and the runtime stage gets only that environment and `main.py`.
- **Finding:** Dependencies are installed in the same image that ships, along with any build tools they pull in.
- **Remediation:** Use a multi-stage build. Install dependencies into a virtual environment in a builder stage, then copy only that environment and the application into a slim runtime stage.

### 3.6 There's no `.dockerignore`

- **Status:** Done. Uses an allow-list: everything is excluded except `main.py`, `pyproject.toml`, `uv.lock` and `.python-version`.
- **Finding:** With no `.dockerignore`, the whole working directory is sent as the build context, including `.git`, caches and local virtual environments, and any of it could end up in the image.
- **Remediation:** Add a `.dockerignore` that excludes `.git`, `.venv`, `__pycache__`, `.ruff_cache`, test files and other development-only files.

### 3.7 There are no OCI labels

- **Status:** Done. Added `title`, `description` and `licenses` labels; metadata-action adds the rest in CI.
- **Finding:** Images built locally carry no OCI metadata labels.
- **Remediation:** Add basic `LABEL org.opencontainers.image.*` entries. In CI, metadata-action already provides most of them.

### 3.8 Debian security fixes lag behind the base image

- **Status:** Done. With the step added, a local Grype scan using the CI settings passes. All the OpenSSL findings and the other Debian findings are gone. The remaining findings are in the Python interpreter, are medium severity or lower, and don't block the build.
- **Finding:** The first CI scan failed on high-severity OpenSSL vulnerabilities (OpenSSL 3.5.9, fixed in 3.5.10). Debian had already published the fixed packages, but `python:3.15-slim` hadn't been republished with them, so the latest digest still had the vulnerable version.
- **Remediation:** Add `apt-get update && apt-get upgrade -y --no-install-recommends` to the runtime stage, and delete the package lists afterwards. The trade-off is reproducibility: builds of the same commit can differ by the Debian updates available on the day they're built. The base image digest stays pinned.

## 4. CI/CD (`.github/workflows/publish-image-to-ghcr.yml`)

### 4.1 Permissions are broader than needed

- **Status:** Done. Needs to be confirmed by a GitHub Actions run.
- **Finding:** The workflow doesn't set top-level `permissions`, so every job gets the repository's default token permissions.
- **Remediation:** Set the top-level permissions to `contents: read`. Grant `packages: write` and `id-token: write` only on the build job.

### 4.2 Every pull request runs twice

- **Status:** Done. Pushes run only on `main` and `v*.*.*` tags, PRs only against `main`, and outdated PR runs are cancelled. Needs to be confirmed by a GitHub Actions run.
- **Finding:** The workflow triggers on both `push` and `pull_request` for every branch, so each PR runs twice, and outdated runs aren't cancelled.
- **Remediation:** Limit `push` to `main` and version tags. Add a `concurrency` group with `cancel-in-progress: true`.

### 4.3 Images aren't signed, and no provenance or SBOM is attached

- **Status:** Done. Added `provenance: mode=max`, `sbom: true` and keyless signing with cosign. Needs to be confirmed by a GitHub Actions run.
- **Finding:** The build job grants `id-token: write`, with a comment about sigstore and fulcio, but nothing signs the image. The image also has no provenance attestation and no SBOM.
- **Remediation:** Add keyless signing with cosign (`sigstore/cosign-installer`, latest v4.1.4), and set `provenance: true` and `sbom: true` on `docker/build-push-action`. If you don't want signing, remove the `id-token: write` permission.

### 4.4 Releases don't get version tags

- **Status:** Done. Added both semver tag rules; metadata-action also adds `latest` for release tags. Needs to be confirmed by a GitHub Actions run.
- **Finding:** Images are tagged only with the commit SHA and branch name. A release tag such as `v1.2.3` doesn't produce a matching image tag.
- **Remediation:** Add `type=semver,pattern={{version}}` and `type=semver,pattern={{major}}.{{minor}}` to the metadata-action `tags` input.

### 4.5 Jobs run in sequence without caching

- **Status:** Done. Lint and test run in parallel, with uv, pre-commit and Docker layer caching. The duplicate install was removed. Needs to be confirmed by a GitHub Actions run.
- **Finding:** The test job waits for lint, although the two don't depend on each other, and dependencies are reinstalled from scratch in every job. The lint job also installs the development requirements twice, once directly and again through `make pre-commit-install`.
- **Remediation:** Run lint and test in parallel, with build depending on both. Turn on pip or uv caching in `setup-python`, and remove the duplicate install.

### 4.6 Images aren't scanned for vulnerabilities

- **Status:** Done. Scans an amd64 build with Grype (`anchore/scan-action`) before pushing, failing on fixable high or critical vulnerabilities. Grype was chosen over `trivy-action`, whose release tags were reportedly hijacked in a 2026 supply-chain attack. Needs to be confirmed by a GitHub Actions run.
- **Finding:** Images are pushed without a vulnerability scan.
- **Remediation (optional):** Scan the image with Trivy or Grype before pushing, and fail on critical or high findings.

### 4.7 There's a typo in a step name

- **Status:** Done.
- **Finding:** One step is named "Disply metadata".
- **Remediation:** Rename it to "Display metadata".

### 4.8 zizmor findings (found after 4.1–4.7)

- **Status:** Done. Needs to be confirmed by a GitHub Actions run.
- **Finding:** A zizmor scan of the updated workflow reported:
  - `artipacked`: checkout leaves the token in the workspace.
  - `template-injection`: a step output is expanded directly in a shell script.
  - `cache-poisoning`: caches are used in a workflow that publishes images.
- **Remediation:**
  - Set `persist-credentials: false` on every checkout.
  - Pass the metadata file path through an environment variable.
  - Mark the lint and test caches as reviewed with `# zizmor: ignore[cache-poisoning]` comments, because they never feed the published image.
  - Build release tags without the shared GitHub Actions cache.
  - Rerun zizmor to confirm the ignore comments are on lines it honors.

## 5. Python tooling

### 5.1 Dependencies aren't pinned (decision: adopt uv)

- **Status:** Done. Also added the `uv-lock` pre-commit hook, `make lock` and `make upgrade`, and Makefile support for an active virtualenv outside the project (`UV_PROJECT_ENVIRONMENT`). CI uses `astral-sh/setup-uv`, and Dependabot's `pip` entry is now `uv`.
- **Finding:** `requirements.txt` and `development-requirements.txt` list packages without versions, so each build can install different versions of bandit, ruff and pre-commit.
- **Remediation:** Switch to `uv`, with dependencies declared in `pyproject.toml` and locked in `uv.lock`. uv is the 2026 standard, and it makes both CI and Docker builds faster and reproducible. If you'd rather stay on pip, use `pip-tools` (`pip-compile --generate-hashes`).
- **Decision:** Adopt uv. This means:
  - Replace `requirements.txt` and `development-requirements.txt` with `[project.dependencies]` and a `dev` dependency group in `pyproject.toml`, locked in a committed `uv.lock`.
  - Makefile targets use `uv sync` and `uv run`.
  - CI uses `astral-sh/setup-uv` (pinned by SHA, see 2.3) with caching, and runs `uv sync --locked`.
  - The Dockerfile copies the `uv` binary from the official uv image (pinned by digest), then runs `uv sync --locked --no-dev` in the builder stage (3.5).
  - Because the layout is flat (5.4), uv is configured as an app, not an installable package: `[tool.uv] package = false`.

### 5.2 `pyproject.toml` is incomplete

- **Status:** Done. Still open: the bandit config skips `B101` (assert) everywhere. With ruff's `S` rules now in place, consider limiting the skip to tests or removing it.
- **Finding:**
  - The `[project]` table has no `version`, which PEP 621 requires unless the version is declared `dynamic`.
  - Dependencies are kept in separate requirements files rather than in `pyproject.toml`.
  - The ruff configuration ignores `E203`, a Black and flake8 holdover that does nothing in ruff.
  - The ruff configuration selects only a few rule sets.
- **Remediation:**
  - Add `version`.
  - Move dependencies into `[project.dependencies]` and `[dependency-groups]`.
  - Remove `ignore = ["E203"]`.
  - Add the ruff rule sets `UP`, `B`, `S` (bandit's checks, built into ruff), `SIM` and `RUF`. The current code already passes all of them.

### 5.3 Testing is limited (decision: adopt pytest)

- **Status:** Done. Coverage must stay at or above 90% (`fail_under = 90`).
- **Finding:** The tests use `unittest`, don't measure coverage, and don't test the command-line entry point, which is why finding 1.1 went unnoticed.
- **Remediation:** Switch to pytest with pytest-cov, and add tests for the entry point, both with and without an argument.
- **Decision:** Adopt pytest. This means:
  - Add `pytest` and `pytest-cov` to the `dev` dependency group.
  - Configure them under `[tool.pytest.ini_options]` in `pyproject.toml`.
  - Rewrite `test_main.py` as plain pytest functions, keeping it in the root.
  - `make test` runs `uv run pytest`.

### 5.4 Project layout (decision: keep it flat)

- **Status:** No change needed. The layout stays flat, as decided.
- **Context:** All code is in `main.py` and `test_main.py` at the repository root. A `src/` layout with a package, a `tests/` directory and a `[project.scripts]` entry point was considered.
- **Decision:** Keep the flat layout. This template is meant for simple, one-script apps that need a quick start with a `main.py` and tests. A `src/` layout would add packaging steps, a build backend and an install-before-test step without much benefit at that size.
- **Notes:** The other updates should keep working with the flat layout:
  - Keep `COPY main.py` in the Dockerfile and the `.dockerignore` from 3.6. Also exclude `test_*.py` from the image.
  - If pytest is adopted (5.3), it finds `test_main.py` in the root without extra configuration.
  - If uv is adopted (5.1), use `uv init --app`-style settings (no build backend, `package = false` under `[tool.uv]`).
  - Revisit this decision if an app built from the template grows past a few modules.

## 6. Makefile and README

### 6.1 Makefile target names don't match

- **Status:** Done, together with the section 1 fixes.
- **Finding:** The target is defined as `x_pre-commit-clean`, but `.PHONY` and the README call it `pre-commit-clean`. The `all` target is missing from `.PHONY`.
- **Remediation:** Rename the target to `pre-commit-clean` and add `all` to `.PHONY`.

### 6.2 Some Makefile targets are missing

- **Status:** Done. Added `make run` (pass arguments with `ARGS=...`) and `make shell`. `secrets-baseline` and the `clean` updates were done in 1.3 and 5.3.
- **Finding:** No target runs the built image or creates the secrets baseline. The `clean` target doesn't remove pytest or coverage files.
- **Remediation:** Add `run` (`docker run --rm $(APP):$(TAG)`) and `secrets-baseline` targets. Have `clean` also remove `.pytest_cache` and `.coverage`.

### 6.3 The README is out of date

- **Status:** Done. Rewrote the README to cover the current tooling, the image, debugging, the CI/CD pipeline and every make target.
- **Finding:** The README says the pre-commit hooks use Black, isort and flake8, but the tooling is ruff. It also misspells "includings", and it doesn't explain how to build and run the image or what the CI pipeline does.
- **Remediation:** Update the tooling descriptions to ruff, fix the typo, and add sections on building and running the container and on the CI/CD pipeline.

## 7. Project context

### 7.1 SHA-256 object format (known starting point)

- **Status:** Done. The README now states the SHA-256 purpose and links to the SHA-1 seed template.
- **Context:** The purpose of this project is to create a version of the template that uses Git's SHA-256 object format (`git rev-parse --show-object-format` returns `sha256`). It was seeded from the SHA-1 template at <https://github.com/managedkaos/python-container-template>. The SHA-256 format is intentional and is not a finding.
- **Notes:** The rest of the toolchain works with 64-character object IDs, including pre-commit, the short-SHA image tags in the Makefile and the metadata-action `type=sha` tags. The `format=long` image tag will be 64 characters rather than 40, which is within the 128-character limit for Docker tags. When you make the README changes in 6.3, consider stating the SHA-256 purpose in the README too. The current uncommitted README change removed it.

## Decisions

- **Python version:** 3.15 (see 2.1).
- **Dependency management:** uv (see 5.1).
- **Test framework:** pytest with pytest-cov (see 5.3).
- **Project layout:** flat (see 5.4).

## For Consideration

### Add zizmor as a pre-commit hook

- **Status:** Not started.
- **Context:** [zizmor](https://docs.zizmor.sh/) is a static analysis tool for GitHub Actions. It found credential persistence, template injection and cache-poisoning risks in `publish-image-to-ghcr.yml`. Those have been fixed or marked as reviewed with inline `# zizmor: ignore[...]` comments.
- **Proposal:** Run zizmor on every commit so new workflow changes are checked before they're pushed. Add this to `.pre-commit-config.yaml`:

  ```yaml
  - repo: https://github.com/zizmorcore/zizmor-pre-commit
    rev: v1.33.1
    hooks:
      - id: zizmor
  ```

  The hook checks `.github/workflows/*.yml`, `.github/dependabot.yml` and `.pre-commit-config.yaml`. Because CI already runs `pre-commit run --all-files`, the lint job would run it too.
- **Trade-offs:**
  - By default the hook runs in offline mode. Offline mode skips checks that need the GitHub API, including the check that each pinned SHA is a real commit in that action's repository rather than an impostor commit from a fork. For those checks, run `GH_TOKEN=$(gh auth token) uvx zizmor .github/workflows/` locally from time to time, or pass a token to the hook in CI.
  - zizmor reports some findings at low confidence. Expect to add an occasional `# zizmor: ignore[<rule>]` comment, with a note saying why the finding doesn't apply.

### Rebuild the image on a schedule

- **Status:** Not started.
- **Context:** The vulnerability scan (4.6) and the Debian security updates (3.8) only run when the image is built. A published image doesn't change, so new vulnerabilities disclosed after it's built go unpatched until someone pushes a new commit.
- **Proposal:** Add a weekly `schedule` trigger to `publish-image-to-ghcr.yml`. Scheduled runs build from `main`, so each week `main` is rebuilt with current Debian updates, rescanned and republished:

  ```yaml
  on:
    schedule:
      - cron: "17 6 * * 1"   # Mondays at 06:17 UTC
  ```

- **Trade-offs:**
  - **Tags:** a scheduled build republishes the `main` and commit SHA tags with a new digest. Anyone who pulls by tag gets the patched image, but the same SHA tag now points to different image contents over time. Anyone who needs a fixed image should pull by digest.
  - **Failures:** if a new high-severity vulnerability has no fix yet, the scheduled run fails and nothing is published. That's the intended signal, but someone needs to watch for failed runs.
  - **Release tags:** a scheduled run doesn't rebuild release tags such as `1.2.3`. To patch a release, cut a new patch release.
  - **Inactive repositories:** GitHub disables scheduled workflows after 60 days without repository activity, so a template copy nobody touches stops rebuilding.
