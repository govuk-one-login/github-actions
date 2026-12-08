#!/usr/bin/env bash
set -euo pipefail

# this script increments a version string using Semantic Versioning
UPDATE_TYPE="${1:-}"
CURRENT_RELEASE_VERSION="${2:-}"

echo "ℹ️ Increment version for $CURRENT_RELEASE_VERSION and update type $UPDATE_TYPE" >&2
current_version="${CURRENT_RELEASE_VERSION#v}" # Strip the leading v

# Build array from version string.
IFS="." read -r -a a <<< "$current_version"

if [ "MAJOR" == "$UPDATE_TYPE" ]; then
  a[0]=$((++a[0]))
  a[1]=0
  a[2]=0
elif [[ "MINOR" == "$UPDATE_TYPE" ]]; then
  a[1]=$((++a[1]))
  a[2]=0
elif [[ "PATCH" == "$UPDATE_TYPE" ]]; then
  a[2]=$((++a[2]))
else
  echo "❌ Update type needs to be MAJOR, MINOR or PATCH." | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi

NEW_RELEASE_VERSION="v${a[0]}.${a[1]}.${a[2]}" # Add back the leading v and build version string
echo "ℹ️ Version incremented to $NEW_RELEASE_VERSION" >&2
echo "$NEW_RELEASE_VERSION"
