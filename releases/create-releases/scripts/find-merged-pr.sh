#!/usr/bin/env bash
set -euo pipefail

echo "🔍 Finding merged PR number for SHA: ${GITHUB_SHA}..."

PR_NUMBER=$(gh pr list \
  --search "$GITHUB_SHA" \
  --state merged \
  --json number \
  --jq '.[0].number // empty' 2> /dev/null) || {
  echo "❌ Failed to query GitHub API for PR number" | tee -a "$GITHUB_STEP_SUMMARY"
  exit 1
}

if [[ -z $PR_NUMBER ]]; then
  echo "❌ No merged PR found for SHA \`${GITHUB_SHA}\`" | tee -a "$GITHUB_STEP_SUMMARY"
  exit 1
fi

echo "ℹ️ Found merged PR #${PR_NUMBER}"

echo "pr-number=${PR_NUMBER}" >> "$GITHUB_OUTPUT"
