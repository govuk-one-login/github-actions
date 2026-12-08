#!/usr/bin/env bash
set -euo pipefail

echo "🔍 Get PR body for PR #${PR_NUMBER}..."

# this script retrieves the pull request body for a given pull request number
PR_BODY=$(gh api "/repos/{owner}/{repo}/pulls/${PR_NUMBER}" --jq .body) || {
  echo "❌ Failed to get pull request body for PR #$PR_NUMBER" | tee -a "$GITHUB_STEP_SUMMARY"
  exit 1
}
echo "ℹ️ Found PR body for PR #${PR_NUMBER}"

{
  echo "pr-body<<EOF"
  echo "$PR_BODY"
  echo "EOF"
} >> "$GITHUB_OUTPUT"
