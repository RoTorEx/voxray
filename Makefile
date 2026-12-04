.PHONY: install deps-update cargo-target-dir dist-dir build typecheck lint fmt test check run version install-local release release-tag release-push release-publish

PROJECT_NAME := $(notdir $(CURDIR))
BIN_NAME := voxray
CONSTRUCTION_SIDE := $(HOME)/construction_side
CARGO_TARGET_DIR := $(CONSTRUCTION_SIDE)/$(PROJECT_NAME)/target
DIST_DIR ?= $(CONSTRUCTION_SIDE)/$(PROJECT_NAME)/dist
INSTALL_DIR ?= $(or $(VOXRAY_INSTALL_DIR),$(HOME)/.voxray)
export CARGO_TARGET_DIR
export DIST_DIR

install:
	cargo fetch --locked

deps-update:
	cargo update

cargo-target-dir:
	@mkdir -p "$(CARGO_TARGET_DIR)"

dist-dir:
	@mkdir -p "$(DIST_DIR)"

build: cargo-target-dir
	cargo build --release --locked

typecheck: cargo-target-dir
	cargo check --locked --all-targets

lint: cargo-target-dir
	cargo clippy --locked --all-targets --all-features -- -D warnings

fmt:
	cargo fmt --all

test: cargo-target-dir
	cargo test --locked --all-targets

check: cargo-target-dir
	cargo fmt --all -- --check
	cargo check --locked --all-targets
	cargo clippy --locked --all-targets --all-features -- -D warnings
	cargo test --locked --all-targets
	cargo build --release --locked
	python3 scripts/check-jobs.py "$(CARGO_TARGET_DIR)/release/$(BIN_NAME)"
	python3 scripts/check-google-auth.py "$(CARGO_TARGET_DIR)/release/$(BIN_NAME)"

run: cargo-target-dir
	cargo run --locked --

version: cargo-target-dir
	cargo run --locked -- --version

install-local: build
	sh scripts/install-local.sh "$(CARGO_TARGET_DIR)/release/$(BIN_NAME)" "$(INSTALL_DIR)"

release:
	sh scripts/release.sh

release-tag:
	@branch="$$(git branch --show-current)"; \
	test "$$branch" = "main" || { echo "ERROR: release tag must be created from main, not $$branch" >&2; exit 1; }; \
	test -z "$$(git status --porcelain)" || { echo "ERROR: commit or remove local changes before tagging" >&2; exit 1; }; \
	version="$$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)"; \
	test -n "$$version" || { echo "ERROR: could not read version from Cargo.toml" >&2; exit 1; }; \
	! git rev-parse --verify "refs/tags/v$$version" >/dev/null 2>&1 || { echo "ERROR: tag v$$version already exists" >&2; exit 1; }; \
	git tag -a "v$$version" -m "Release $$version"; \
	echo "Created annotated tag v$$version"

release-push:
	@set -eu; \
	branch="$$(git branch --show-current)"; \
	test "$$branch" = "main" || { echo "ERROR: releases must be pushed from main, not $$branch." >&2; exit 1; }; \
	version="$$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)"; \
	tag="v$$version"; \
	git rev-parse -q --verify "refs/tags/$$tag" >/dev/null || { echo "ERROR: missing $$tag. Run make release." >&2; exit 1; }; \
	test -z "$$(git status --porcelain)" || { echo "ERROR: release push requires a clean worktree and index." >&2; exit 1; }; \
	test "$$(git cat-file -t "refs/tags/$$tag")" = tag || { echo "ERROR: $$tag must be annotated." >&2; exit 1; }; \
	test "$$(git rev-parse HEAD)" = "$$(git rev-parse "refs/tags/$$tag^{commit}")" || { echo "ERROR: $$tag must point to HEAD." >&2; exit 1; }; \
	git push --no-follow-tags origin refs/heads/main:refs/heads/main; \
	git push --no-follow-tags origin "refs/tags/$$tag:refs/tags/$$tag"

release-publish: cargo-target-dir dist-dir
	@set -e; \
	test "$$(uname -s)" = "Darwin" || { echo "ERROR: release artifacts are supported on Apple Silicon macOS only" >&2; exit 1; }; \
	test "$$(uname -m)" = "arm64" || { echo "ERROR: release artifacts require Apple Silicon, got $$(uname -m)" >&2; exit 1; }; \
	arch="aarch64"; \
	archive="$(BIN_NAME)-macos-$$arch.tar.gz"; \
	cargo build --release --locked; \
	tar -czf "$(DIST_DIR)/$$archive" -C "$(CARGO_TARGET_DIR)/release" "$(BIN_NAME)" -C "$(CURDIR)" config.example.toml; \
	cd "$(DIST_DIR)"; \
	shasum -a 256 "$$archive" > "$$archive.sha256"; \
	echo "Created $(DIST_DIR)/$$archive"
