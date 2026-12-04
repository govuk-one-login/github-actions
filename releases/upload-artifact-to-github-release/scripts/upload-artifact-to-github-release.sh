#!/usr/bin/env bash
set -euo pipefail

declare -a ARTIFACT_FILES=()
STACK_NAME="${STACK_NAME:-}"

if [[ -z $STACK_NAME ]]; then
  STACK_NAME="${RELEASE_TAG%%/*}"
fi

while IFS= read -r pattern || [[ -n $pattern ]]; do
  pattern=$(echo "$pattern" | xargs)
  [[ -z $pattern ]] && continue

  for file in "$STACK_NAME"/$pattern; do
    # Only include non-empty regular files
    if [[ -f $file && -s $file ]]; then
      ARTIFACT_FILES+=("$file")
    fi
  done

done <<< "$ARTIFACT_PATHS"

if [[ ${#ARTIFACT_FILES[@]} -gt 0 ]]; then
  echo "ℹ️ Uploading artifacts to release $RELEASE_TAG" >&2
  GH_TOKEN="$GH_APP_TOKEN" gh release upload "${RELEASE_TAG}" "${ARTIFACT_FILES[@]}" --clobber
else
  echo "ℹ️ No artifacts to upload to release $RELEASE_TAG" >&2
fi
