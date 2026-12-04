#!/usr/bin/env bash
set -euo pipefail

TEXT_TO_PARSE="$1"
START_MARKER="$2"
END_MARKER="$3"

RELEASE_NOTES=""
START_MARKER_COUNT="0"
END_MARKER_COUNT="0"

if ! START_MARKER_COUNT=$(echo "$TEXT_TO_PARSE" | grep -c "^$START_MARKER"); then
  echo "❌ '## Release Notes' section not present" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi
if [[ $START_MARKER_COUNT -gt 1 ]]; then
  echo "❌ '## Release Notes' section is present more than once" >&2
  exit 1
fi
START_MARKER_LINE_NUMBER=$(echo "$TEXT_TO_PARSE" | grep -n "^$START_MARKER" | cut -d: -f1)
if [[ -z $START_MARKER_LINE_NUMBER ]]; then
  echo "❌ '## Release Notes' section not present" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi
if ! END_MARKER_COUNT=$(echo "$TEXT_TO_PARSE" | grep -c "^$END_MARKER"); then
  echo "❌ '### _End Release Notes_' section not present" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi
if [[ $END_MARKER_COUNT -gt 1 ]]; then
  echo "❌ '### _End Release Notes_' section is present more than once" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi
END_MARKER_LINE_NUMBER=$(echo "$TEXT_TO_PARSE" | grep -n "^$END_MARKER" | cut -d: -f1)
if [[ -z $END_MARKER_LINE_NUMBER ]]; then
  echo "❌ '### _End Release Notes_' section not present" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
else
  END_MARKER_LINE_NUMBER=$((END_MARKER_LINE_NUMBER - 1))
fi
if ((START_MARKER_LINE_NUMBER > END_MARKER_LINE_NUMBER)); then
  echo "❌ '## Release Notes' section was found after the '### _End Release Notes_' section" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi

RELEASE_NOTES=$(echo "$TEXT_TO_PARSE" | sed -n "${START_MARKER_LINE_NUMBER},${END_MARKER_LINE_NUMBER}p")
if [[ -z $RELEASE_NOTES ]]; then
  echo "❌ No content found - '## Release Notes' not present" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi

echo "$RELEASE_NOTES"
