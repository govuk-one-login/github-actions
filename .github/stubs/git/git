#!/usr/bin/env bash
set -euo pipefail

# Mock `git diff --name-only ...` when MOCK_CHANGED_FILES is provided
if [[ ${1:-} == "diff" && ${2:-} == "--name-only" && -n ${MOCK_CHANGED_FILES:-} ]]; then
  printf '%s\n' "$MOCK_CHANGED_FILES"
  exit 0
fi

# Delegate all other git commands (e.g., actions/checkout or other git calls) to the real binary
REAL_GIT=$(PATH=$(echo "$PATH" | tr ':' '\n' | grep -v '\.github/stubs/git' | paste -sd: -) command -v git)
exec "$REAL_GIT" "$@"
