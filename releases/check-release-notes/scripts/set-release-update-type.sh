#!/usr/bin/env bash
set -euo pipefail

RELEASE_NOTES=$1
UNRELEASED_CHANGES=$(echo "$RELEASE_NOTES" | grep -m 1 "^## Release Notes") >&2
UPDATE_TYPE_REGEX='^## Release Notes (MAJOR|MINOR|PATCH)'
if [[ $UNRELEASED_CHANGES =~ $UPDATE_TYPE_REGEX ]]; then
  UPDATE_TYPE="${BASH_REMATCH[1]}"
  echo "ℹ️ Release Note contains update type ${UPDATE_TYPE}" >&2
else
  echo "❌ Release Note doesn't contain update type" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi

# check to ensure release note isnt just header and/or footer text
VALID_CONTENT=false
while IFS= read -r line; do
  trimmed_line=$(echo "$line" | xargs)
  if [[ -n $trimmed_line ]]; then
    if ! [[ $trimmed_line =~ ^## ]]; then
      VALID_CONTENT=true
      break
    fi
  fi
done <<< "$RELEASE_NOTES"
if ! $VALID_CONTENT; then
  echo "❌ Release Note doesn't contain valid information" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi

echo "$UPDATE_TYPE"
