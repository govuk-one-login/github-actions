#!/usr/bin/env bash
set -euo pipefail

run_release_process() {
  # this is the main function to handle the processing to create a new release

  echo "🚀 Starting Release Processing..."

  CONFIG="${CONFIG:-}"
  CONFIG_FILE="${CONFIG_FILE:-}"
  base_dir="$(dirname "${BASH_SOURCE[0]}")"
  if ! CONFIG=$("$base_dir/../../check-release-notes/scripts/load-release-config.sh" "${CONFIG}" "${CONFIG_FILE}"); then
    echo "❌ Error loading product specific config" | tee "$GITHUB_STEP_SUMMARY"
    exit 1
  fi

  for STACK_NAME in ${ALL_MODIFIED_STACKS}; do
    PRODUCT_NAME=$(echo "$CONFIG" | yq "(.[] | select(has(\"$STACK_NAME\")).$STACK_NAME.name) // \"$STACK_NAME\"")
    base_dir="$(dirname "${BASH_SOURCE[0]}")"
    echo "🟢 --- Processing release: ${PRODUCT_NAME} ---"
    if ! CURRENT_RELEASE_VERSION=$("$base_dir/get-current-release.sh" "$PRODUCT_NAME"); then
      echo "❌ Get Current Release failed for ${PRODUCT_NAME}"
      exit 1
    fi
    if ! "$base_dir/check-unreleased-changes.sh" "$PRODUCT_NAME" "$CURRENT_RELEASE_VERSION" "$PR_NUMBER"; then
      echo "❌ Check Unreleased Changes failed for ${PRODUCT_NAME}"
      exit 1
    fi
    if ! NEW_RELEASE_VERSION=$("$base_dir/version-increment.sh" "$UPDATE_TYPE" "$CURRENT_RELEASE_VERSION"); then
      echo "❌ Release Version Increment failed for ${PRODUCT_NAME}"
      exit 1
    fi
    if ! "$base_dir/create-new-release.sh" "$STACK_NAME" "$PRODUCT_NAME" "$NEW_RELEASE_VERSION" "$PR_NUMBER"; then
      echo "❌ Create New Release Failed for ${PRODUCT_NAME}/${NEW_RELEASE_VERSION}"
      exit 1
    fi
    echo "✅ --- Finished processing release: ${PRODUCT_NAME} ---"
  done

  echo "🎉 Release process completed successfully"
}

run_release_process
