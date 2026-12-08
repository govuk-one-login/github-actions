#!/usr/bin/env bash
set -euo pipefail

echo "🔍 Fetching a list of all releases..."

ALL_RELEASES=$(gh api --paginate "/repos/${GITHUB_REPOSITORY}/releases" \
  -H "Accept: application/vnd.github+json" \
  -H "X-GitHub-Api-Version: 2022-11-28" 2> /dev/null |
  jq -r '.[].name // empty') || {
  echo "❌ Failed to query GitHub API for release list" | tee -a "$GITHUB_STEP_SUMMARY"
  exit 1
}

echo "ℹ️ Found a list of all releases..."
{
  echo "ALL_RELEASES<<EOF_RELEASES"
  echo "$ALL_RELEASES"
  echo "EOF_RELEASES"
} >> "$GITHUB_OUTPUT"
