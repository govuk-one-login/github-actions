#!/usr/bin/env bash
set -euo pipefail

STACK_NAME="${1:-}"
echo "🔍 Get current release version for $STACK_NAME..." >&2

CURRENT_RELEASE_VERSION=$(
  echo "${ALL_RELEASES:-}" |
    grep "^${STACK_NAME}/" |
    awk -F/ '{print $NF}' |
    sort -V |
    tail -n 1
) || true

if [[ -z $CURRENT_RELEASE_VERSION ]]; then
  echo "ℹ️ No existing releases found for stack '$STACK_NAME'. Defaulting to v0.0.0" >&2
  CURRENT_RELEASE_VERSION="v0.0.0"
else
  echo "ℹ️ Found current release version: $STACK_NAME/$CURRENT_RELEASE_VERSION" >&2
fi

echo "$CURRENT_RELEASE_VERSION"
