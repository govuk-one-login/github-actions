#!/usr/bin/env bash
set -euo pipefail

# this script checks for unreleased changes for stacks
# it finds the release date and time of the last successful release
# then checks if there are any changes that have been made since that date and time
# there should not be, unless a release failed which is the scenario we are checking for
# only files that would create a release are looked for i.e. test, readme updates are ignored
# if unreleased changes are found, the release is aborted and the unreleased changes need to be investigated
# after investigation the failed release(s) can be triggered manually using the Create new releases workflow
STACK_NAME="${1:-}"
CURRENT_RELEASE_VERSION="${2:-}"
PR_NUMBER="${3:-}"

excluded_dirs_files_regex='((^|/)(.*tests?)(/|$))|^[^/]*$|(^|/)README\.md$'
release_tag="$STACK_NAME/$CURRENT_RELEASE_VERSION"
unreleased_changes_found=false

echo "🔍 Check for unreleased changes since ${release_tag}" >&2

if [[ $CURRENT_RELEASE_VERSION == "v0.0.0" ]]; then
  echo "ℹ️ No prior release exists for ${STACK_NAME}, skipping unreleased changes check" >&2
  exit 0
fi

release_published_at=$(gh api "repos/${GITHUB_REPOSITORY}/releases/tags/${release_tag}" \
  -H "Accept: application/vnd.github+json" \
  -H "X-GitHub-Api-Version: 2022-11-28" 2> /dev/null |
  jq -r '.published_at')

pr_merged_at=$(gh pr view "$PR_NUMBER" -R "${GITHUB_REPOSITORY}" --json mergedAt --jq '.mergedAt' 2> /dev/null) || true

pr_numbers_since=$(gh api --paginate "search/issues?q=repo:${GITHUB_REPOSITORY}+type:pr+is:merged+base:main+merged:${pr_merged_at}..${release_published_at}+sort:created-asc" \
  -H "Accept: application/vnd.github+json" \
  -H "X-GitHub-Api-Version: 2022-11-28" 2> /dev/null |
  jq -r '.items[].number')

while read -r pr; do
  [[ -z $pr ]] && continue

  # Ignore the PR currently being released
  if [[ $pr == "$PR_NUMBER" ]]; then
    continue
  fi

  files_in_pr=$(gh api --paginate "repos/${GITHUB_REPOSITORY}/pulls/${pr}/files" \
    -H "Accept: application/vnd.github+json" \
    -H "X-GitHub-Api-Version: 2022-11-28" |
    jq -r '.[]? | .filename? // empty')

  if ! filtered_files_in_pr=$(echo "$files_in_pr" | grep -v -E "$excluded_dirs_files_regex"); then
    filtered_files_in_pr=""
  fi

  while read -r file; do
    [[ -z $file ]] && continue
    if [[ $file == "${STACK_NAME}/"* ]]; then
      echo "❌ PR #${pr} for stack ${STACK_NAME} was not previously released successfully" | tee -a "$GITHUB_STEP_SUMMARY" >&2
      unreleased_changes_found=true
      break
    fi

  done <<< "$filtered_files_in_pr"

done <<< "$pr_numbers_since"

if [[ $unreleased_changes_found == true ]]; then
  echo "❌ Unreleased changes found for stack ${STACK_NAME}" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
fi
echo "ℹ️ No unreleased changes since $STACK_NAME/$CURRENT_RELEASE_VERSION" >&2
