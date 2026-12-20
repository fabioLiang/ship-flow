#!/usr/bin/env bash
set -euo pipefail

# Template: copy to scripts/verify-gates.sh and adjust commands for your stack.
# Drop-in examples for non-Node stacks:
#   Python: ruff check . && pytest
#   Rust:   cargo check --locked && cargo test --locked
#   Go:     go vet ./... && go test ./...

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

REPO_BASE_PATH="${VITE_BASE_PATH:-/<repo-slug>/}"

echo "========================================"
echo "[1/4] Typecheck / static analysis"
echo "========================================"
pnpm -r typecheck

echo ""
echo "========================================"
echo "[2/4] Core unit & contract tests"
echo "========================================"
pnpm test

echo ""
echo "========================================"
echo "[3/4] Production build (root path)"
echo "========================================"
pnpm build

echo ""
echo "========================================"
echo "[4/4] Production build (subpath: ${REPO_BASE_PATH})"
echo "      (Remove or replace if not deploying to a subpath)"
echo "========================================"
VITE_BASE_PATH="${REPO_BASE_PATH}" pnpm build

echo ""
echo "========================================"
echo "PASS: All configured Hard Gates passed."
echo "========================================"
