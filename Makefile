# HWVAL Factory — developer Makefile.
#
# Unix/macOS: use GNU make directly.
# Windows:     use MSYS2/`make`, or the packaging/build-windows.ps1 script.
#
# Run `make` or `make help` for the target list.

SHELL := /bin/bash

# Windows: run every recipe under Git's POSIX bash, also from cmd.exe or
# PowerShell with only Git\cmd on PATH. Otherwise native make falls back to
# cmd.exe, which cannot run the recipes (quotes, pipes, find, rm -rf), and
# `sh scripts/...` is not found. Git's usr\bin goes first on PATH so find,
# sort and friends are the POSIX tools, not the Windows ones of the same name.
ifeq ($(OS),Windows_NT)
ifneq ($(origin SHELL),command line)
GIT_USR_BIN := $(firstword \
  $(if $(wildcard C:/Program?Files/Git/usr/bin/bash.exe),C:/Program?Files/Git/usr/bin) \
  $(if $(wildcard $(subst \,/,$(LOCALAPPDATA))/Programs/Git/usr/bin/bash.exe),$(subst \,/,$(LOCALAPPDATA))/Programs/Git/usr/bin) \
  $(if $(wildcard C:/msys64/usr/bin/bash.exe),C:/msys64/usr/bin))
ifneq ($(GIT_USR_BIN),)
SHELL := $(subst ?, ,$(GIT_USR_BIN))/bash.exe
export PATH := $(subst /,\,$(subst ?, ,$(GIT_USR_BIN)));$(PATH)
endif
endif
endif
.DEFAULT_GOAL := help

# Windows has no `python3` launcher (Git Bash resolves it to a Microsoft Store
# stub that exits non-zero), so the interpreter name differs per platform.
PYTHON ?= $(if $(filter Windows_NT,$(OS)),python,python3)
VENV ?= .venv
DATA_DIR ?= station-data
RUN_ARGS ?=

ifeq ($(OS),Windows_NT)
	VENV_BIN := $(VENV)/Scripts
	PY := $(VENV_BIN)/python.exe
	PATHSEP := ;
else
	VENV_BIN := $(VENV)/bin
	PY := $(VENV_BIN)/python
	PATHSEP := :
endif

PIP := $(PY) -m pip
INSTALL_STAMP := $(VENV)/.hwval-installed
DEV_STAMP := $(VENV)/.hwval-dev-installed
PACKAGING_STAMP := $(VENV)/.hwval-packaging-installed

# Source-tree runs work without an editable install.
export PYTHONPATH := src$(if $(PYTHONPATH),$(PATHSEP)$(PYTHONPATH))

.PHONY: help all rebuild venv install dev packaging-deps run demo smoke test \
	lint format typecheck check build package-linux package-macos \
	package-windows hostkit version clean clean-data clean-all \
	setup docker-install ci-image docker-image docker-build docker-test docker-lint

help: ## Show this help
	@echo "HWVAL Factory — common targets"
	@echo
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z0-9_-]+:.*## / {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo
	@echo "Variables: PYTHON=$(PYTHON) VENV=$(VENV) DATA_DIR=$(DATA_DIR)"
	@echo "Example:   make demo"

venv: $(PY) ## Create the virtual environment
	@echo "virtual environment: $(VENV)"

$(PY):
	$(PYTHON) -m venv $(VENV)
	$(PY) -m pip install --upgrade pip

$(INSTALL_STAMP): pyproject.toml requirements.txt | $(PY)
	$(PIP) install -e .
	@touch $(INSTALL_STAMP)

install: $(INSTALL_STAMP) ## Editable install into the virtualenv

$(DEV_STAMP): pyproject.toml requirements.txt | $(PY)
	$(PIP) install -e ".[dev]"
	@touch $(DEV_STAMP)

dev: $(DEV_STAMP) ## Install development tools (ruff, mypy, pytest extras)

$(PACKAGING_STAMP): pyproject.toml requirements.txt | $(PY)
	$(PIP) install -e ".[packaging]"
	@touch $(PACKAGING_STAMP)

packaging-deps: $(PACKAGING_STAMP) ## Install PyInstaller

run: install ## Launch the bench UI
	$(PY) -m hwval_factory --data-dir $(DATA_DIR) $(RUN_ARGS)

demo: install ## Launch the bench UI with a simulated board
	$(PY) -m hwval_factory --data-dir $(DATA_DIR) --simulate

smoke: install ## Print the version and build the bench window offscreen
	$(PY) -m hwval_factory --version
	QT_QPA_PLATFORM=offscreen $(PY) -m pytest -q tests/test_ui_smoke.py
	@echo "smoke: PASS"

hostkit: ## Vendor the canonical HWLINK bundle and regenerate the schema
	$(PYTHON) scripts/update_hostkit.py

test: dev ## Run the pytest contract and simulator suite
	$(PY) -m pytest

lint: dev ## Run ruff
	$(PY) -m ruff check src scripts/update_hostkit.py packaging/launcher.py

format: dev ## Format Python sources with ruff
	$(PY) -m ruff format src scripts/update_hostkit.py packaging/launcher.py

typecheck: dev ## Run mypy in strict mode
	$(PY) -m mypy --strict src

check: lint typecheck ## Lint and type-check

build: packaging-deps ## Build the PyInstaller bundle
	$(PY) -m PyInstaller --clean --noconfirm packaging/hwval-factory.spec

all: build ## Build the default target (same as build)

rebuild: clean ## Clean, then rebuild
	@"$(MAKE)" --no-print-directory build

package-linux: dev ## Build the Linux .deb/AppImage via packaging/build-linux.sh
	@if [ "$(OS)" = "Windows_NT" ] || [ "$$(uname -s)" = "Darwin" ]; then \
		echo "package-linux: run this target on Linux"; \
	else \
		PATH="$(CURDIR)/$(VENV_BIN):$$PATH" bash packaging/build-linux.sh; \
	fi

package-macos: dev ## Build the macOS .app/.dmg via packaging/build-macos.sh
	@if [ "$$(uname -s)" != "Darwin" ]; then \
		echo "package-macos: run this target on macOS"; \
	else \
		bash packaging/build-macos.sh; \
	fi

package-windows: dev ## Build the Windows MSI on Windows
	@if [ "$(OS)" != "Windows_NT" ]; then \
		echo "package-windows: run this target on Windows"; \
	else \
		powershell -ExecutionPolicy Bypass -File packaging/build-windows.ps1; \
	fi

version: ## Print the application version
	$(PYTHON) -c "import sys; sys.path.insert(0, 'src'); from hwval_factory import __version__; print(__version__)"

clean: ## Remove build/test caches (keeps runtime data)
	rm -rf build dist .ruff_cache .mypy_cache .pytest_cache
	$(PYTHON) -c "import pathlib, shutil; [shutil.rmtree(p, ignore_errors=True) for p in pathlib.Path('.').rglob('__pycache__') if '.venv' not in p.parts and '.git' not in p.parts]"

clean-data: ## Remove local bench data
	rm -rf $(DATA_DIR)

clean-all: clean clean-data ## Remove caches, runtime data and the virtualenv
	rm -rf $(VENV)

# Host prerequisites. Docker is installed if missing; buildx and toolchains
# are fetched through Docker into $$HOME.
.PHONY: setup docker-install
setup: docker-install ## Prepare host: Docker (installed if missing), buildx, emulation
	@docker buildx version >/dev/null 2>&1 || { \
		echo "Installing docker buildx plugin into $$HOME/.docker/cli-plugins..."; \
		mkdir -p "$$HOME/.docker/cli-plugins" && \
		c=$$(docker create docker/buildx-bin /buildx) && \
		docker cp "$$c:/buildx" "$$HOME/.docker/cli-plugins/docker-buildx" && \
		docker rm "$$c" >/dev/null; }
	@echo "Host is ready."

docker-install: ## Install Docker if missing, add the user to docker group, verify access
	@bash scripts/docker-install.sh

# Containerised build/test/lint (no host Python packages, no sudo).
.PHONY: ci-image docker-build docker-test docker-lint
ci-image: docker-install ## Build the CI container if missing (docker/ci.Dockerfile)
	@docker image inspect factory-station-ci >/dev/null 2>&1 || docker build -t factory-station-ci -f docker/ci.Dockerfile docker

docker-image: ci-image ## Alias: build the CI Docker image only if missing

docker-build: ci-image ## Run make build inside the CI container
	docker run --rm -u $$(id -u):$$(id -g) -e HOME=/tmp -e QT_QPA_PLATFORM=offscreen -v $(CURDIR):$(CURDIR) -w $(CURDIR) factory-station-ci make build

docker-test: ci-image ## Run make test inside the CI container
	docker run --rm -u $$(id -u):$$(id -g) -e HOME=/tmp -e QT_QPA_PLATFORM=offscreen -v $(CURDIR):$(CURDIR) -w $(CURDIR) factory-station-ci make test

docker-lint: ci-image ## Run make lint inside the CI container
	docker run --rm -u $$(id -u):$$(id -g) -e HOME=/tmp -e QT_QPA_PLATFORM=offscreen -v $(CURDIR):$(CURDIR) -w $(CURDIR) factory-station-ci make lint

# Standard fleet target: run the same stages as .basecamp.yml locally.
.PHONY: ci
ci: ## Run the Basecamp pipeline stages locally (setup, build, test, lint)
	@./bootstrap.sh

# Release targets (moved here from the old .gitlab-ci.yml so .basecamp.yml is the single CI definition).
.PHONY: package release
package: build
	@mkdir -p dist
	ci/package.py --name factory-station --version "$$(ci/version.sh)" requirements.txt build-requirements.txt README.md LICENSE dist

release: package
	@[ -n "$$GITHUB_RELEASE_TOKEN" ] || { echo "release: GITHUB_RELEASE_TOKEN is not set"; exit 1; }
	GITHUB_TOKEN="$$GITHUB_RELEASE_TOKEN" python3 ci/github_release.py --tag "$$(git describe --tags --abbrev=0 2>/dev/null || echo v$$(ci/version.sh))" --version "$$(ci/version.sh)" dist/*
