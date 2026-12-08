#!/usr/bin/env bash
set -euo pipefail

# this script creates a new release in Github
# it first creates in in draft mode
# then it uploads the modified template.yaml to the release as an asset
# it then publishes the release (if the publish-release input i.e PUBLISH_RELEASE env var is 'true')
# publishing the release will then start the Upload Templates workflow (upload-templates.yaml)
# the Upload Templates workflow will upload versioned template files to the template storage bucket
STACK_NAME="${1:-}"
PRODUCT_NAME="${2:-}"
NEW_RELEASE_VERSION="${3:-}"
PR_NUMBER="${4:-}"

release="${PRODUCT_NAME}/${NEW_RELEASE_VERSION}"
base_dir="$(dirname "${BASH_SOURCE[0]}")"

echo "ℹ️ Create new $PRODUCT_NAME release" >&2

target_ref=$(gh pr view "$PR_NUMBER" \
  --json baseRefName,mergeCommit \
  --jq 'select(.baseRefName == "main") | .mergeCommit.oid')
if [[ -z $target_ref || $target_ref == "null" ]]; then
  echo "❌ Could not find merged commit for PR #${PR_NUMBER}" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi

# if there are artifact paths for the product over write the global artifact paths
CONFIG="${CONFIG:-}"
PRODUCT_ARTIFACT_PATHS=""

if [[ -n $CONFIG ]]; then
  PRODUCT_PATH=$(echo "$CONFIG" | yq '
    .[]
    | to_entries[]
    | select(.key == "'"$STACK_NAME"'")
    | select(.value["path"] != null)
    | .value["path"]
  ')

  # remove any trailing slashes
  PRODUCT_PATH=$(echo "$PRODUCT_PATH" | xargs | sed 's|/*$||')
  # if there is no product path the default is the stack name as the path
  if [[ -z $PRODUCT_PATH || $PRODUCT_PATH == "null" ]]; then
    PRODUCT_PATH="$STACK_NAME"
  fi

  PRODUCT_ARTIFACT_PATHS=$(echo "$CONFIG" | yq '
    .[]
    | to_entries[]
    | select(.key == "'"$PRODUCT_PATH"'")
    | select(.value["artifact-paths"] != null)
    | .value["artifact-paths"]
  ')
fi
if [[ -n ${PRODUCT_ARTIFACT_PATHS// /} ]]; then
  # shellcheck disable=SC2034
  ARTIFACT_PATHS="$PRODUCT_ARTIFACT_PATHS"
fi

# use the Github App token to create the release, upload the template.yaml and publish the release
GH_TOKEN="$GH_APP_TOKEN" \
  gh release create "$release" \
  --title "$release" \
  --notes "${RELEASE_NOTES}" \
  --target "$target_ref" \
  --draft=true \
  --generate-notes

if ! RELEASE_TAG="$release" "$base_dir/../../upload-artifact-to-github-release/scripts/upload-artifact-to-github-release.sh"; then
  echo "❌ Error uploading artifact to release" | tee -a "$GITHUB_STEP_SUMMARY"
  exit 1
fi

if [ "$PUBLISH_RELEASE" = true ]; then
  echo "ℹ️ Publish release $release" >&2
  GH_TOKEN="$GH_APP_TOKEN" \
    gh release edit "${release}" \
    --draft=false \
    ${PRE_RELEASE:+--prerelease="$PRE_RELEASE"} \
    ${LATEST_RELEASE:+--latest="$LATEST_RELEASE"}
  echo "✅  Created and published new $PRODUCT_NAME release" | tee -a "$GITHUB_STEP_SUMMARY" >&2
else
  echo "✅  Created new $PRODUCT_NAME release in draft mode" | tee -a "$GITHUB_STEP_SUMMARY" >&2
fi
