#!/usr/bin/env bash
set -euo pipefail

: "${PR_NUMBER:?}" # The Pull Request number (required)
: "${PR_BODY:?}"   # The Pull Request message (required)

CONFIG="${CONFIG:-}"
CONFIG_FILE="${CONFIG_FILE:-}"
base_dir="$(dirname "${BASH_SOURCE[0]}")"
if ! CONFIG=$("$base_dir/load-release-config.sh" "${CONFIG}" "${CONFIG_FILE}"); then
  echo "❌ Error loading product specific config" | tee "$GITHUB_STEP_SUMMARY"
  exit 1
fi

PATHS=""
if [ -n "$CONFIG" ]; then
  PATHS=$(echo "$CONFIG" | yq e 'to_entries | .[] | .value.path // .key' - | sed 's|/*$||')
fi

EXCLUDE_PATTERNS="${EXCLUDE_PATTERNS:-}"
EXTRA_EXCLUDE_PATTERNS=""
# Single quotes are required to prevent Bash from expanding the yq internal variable ($prefix)
# shellcheck disable=SC2016
EXTRA_EXCLUDE_PATTERNS=$(echo "$CONFIG" | yq '
  .[]
  | to_entries[]
  | select(.value["exclude-patterns"] != null)
  | ((.value.path // .key) | sub("/+$", "")) as $prefix
  | .value["exclude-patterns"]
  | (.. | select(tag == "!!str"))
  | split("\n")
  | .[]
  | select(. != "")
  | $prefix + "/" + .
')
EXTRA_EXCLUDE_PATTERNS="$(echo "${EXTRA_EXCLUDE_PATTERNS:-}" | tr -d '\r' | sed '/^[[:space:]]*$/d')"
EXCLUDE_PATTERNS="$(echo "${EXCLUDE_PATTERNS:-}" | tr -d '\r' | sed '/^[[:space:]]*$/d')"

if [[ -n ${EXTRA_EXCLUDE_PATTERNS:-} ]]; then
  if [[ -n ${EXCLUDE_PATTERNS} ]]; then
    EXCLUDE_PATTERNS="${EXCLUDE_PATTERNS}"$'\n'"${EXTRA_EXCLUDE_PATTERNS}"
  else
    EXCLUDE_PATTERNS="${EXTRA_EXCLUDE_PATTERNS}"
  fi
fi

START_MARKER="## Release Notes"
END_MARKER="### _End Release Notes_"

all_modified_stacks=""
require_release_notes=false
changed_dirs=""
changed_files=""

if [ -n "$EXCLUDE_PATTERNS" ]; then
  # strip single and double quotes, trim whitespace, remove blank lines, and join with pipes '|'
  CLEAN_EXCLUDE_PATTERNS=$(echo "$EXCLUDE_PATTERNS" |
    tr -d "'\"" |
    awk '{$1=$1; print}' |
    grep -v '^$' |
    tr '\n' '|' |
    sed 's/|$//')
else
  CLEAN_EXCLUDE_PATTERNS=""
fi
if [ -n "$CLEAN_EXCLUDE_PATTERNS" ]; then
  excluded_dirs_files_regex="@(${CLEAN_EXCLUDE_PATTERNS})"
else
  excluded_dirs_files_regex=""
fi

if [[ $GITHUB_EVENT_NAME == "pull_request" ]]; then
  changes=$(git diff --name-only origin/main...HEAD)
elif [[ $GITHUB_EVENT_NAME == "push" && $GITHUB_REF == "refs/heads/main" ]]; then
  changes=$(git diff --name-only HEAD~1 HEAD)
elif [[ $GITHUB_EVENT_NAME == "workflow_dispatch" ]]; then
  if [[ -z ${PR_NUMBER:-} ]]; then
    echo "❌ Missing required PR_NUMBER environment variable for workflow_dispatch" | tee "$GITHUB_STEP_SUMMARY"
    exit 1
  fi
  changes=$(gh pr view "$PR_NUMBER" --json files --jq '.files[].path')
else
  echo "❌ Unsupported event type or branch for release notes check" | tee "$GITHUB_STEP_SUMMARY"
  exit 1
fi

# Determine which directories are involved in this PR
while IFS= read -r file; do
  [ -z "$file" ] && continue
  # disable SC2053 because we are using extended globbing for pattern matching
  # shellcheck disable=SC2053
  if [ -z "$excluded_dirs_files_regex" ] || [[ $file != $excluded_dirs_files_regex ]]; then
    changed_files+="${file}"$'\n'

    # Extract directory path (preserve relative depth for accurate folder matching)
    if [[ $file == *"/"* ]]; then
      changed_dir="${file%/*}"
    else
      changed_dir="$file"
    fi
    changed_dirs+="${changed_dir}"$'\n'
  fi
done <<< "$changes"

# Validate changes against configured PATHS
require_release_notes=false
if [[ -n $changed_dirs ]]; then
  # remove duplicate directory names
  changed_dirs=$(echo "$changed_dirs" | sort -u | grep -v '^$')
fi

while IFS= read -r changed_dir; do
  [[ -z $changed_dir ]] && continue
  should_include=false
  product_path=""

  if [[ -z $PATHS ]]; then
    # Default behavior - include all directories if no config is provided
    should_include=true
    product_path="$changed_dir"
  else
    while IFS= read -r path; do
      [[ -z $path ]] && continue
      # Strip quotes and trim surrounding whitespace
      path=$(echo "$path" | sed -E 's/^['\''"]+//; s/['\''"]+$//' | xargs)

      # Check direct directory match or subdirectory
      if [[ $changed_dir == "$path" || $changed_dir == "$path"/* ]]; then
        should_include=true
        product_path="$path"
        break
      fi

      # Check if path is nested deeper inside the changed directory
      if [[ $path == "$changed_dir"/* ]]; then
        while IFS= read -r changed_file; do
          [[ -z $changed_file ]] && continue
          if [[ $changed_file == "$path" || $changed_file == "$path"/* ]]; then
            should_include=true
            product_path="$path"
            break 2
          fi
        done <<< "$changed_files"
      fi
    done <<< "$PATHS"
  fi

  if [[ $should_include == "true" ]]; then
    require_release_notes=true

    # Resolve the stack name (name field, or key, or changed_dir) from the matched path
    stack_entry=$(echo "$CONFIG" | yq e "to_entries | .[] | select((.value.path // .key) == \"${product_path:-$changed_dir}\") | .value.name // .key" - 2> /dev/null)
    stack_entry="${stack_entry:-${product_path:-$changed_dir}}"

    if [[ -z $all_modified_stacks ]]; then
      all_modified_stacks="${stack_entry}"
    elif [[ " $all_modified_stacks " != *" ${stack_entry} "* ]]; then
      all_modified_stacks="${all_modified_stacks} ${stack_entry}"
    fi
  fi
done <<< "$changed_dirs"
# Attempt to get the release notes section, its content and the release type
release_notes=""
update_type=""
if release_notes=$("$base_dir/parse-pr-for-release-notes.sh" "$PR_BODY" "$START_MARKER" "$END_MARKER"); then
  # The release notes section is present as it was parsed successfully.
  release_notes_content=$(echo "$release_notes" | sed "s/^${START_MARKER}.*$//" | xargs)
  if ! update_type=$("$base_dir/set-release-update-type.sh" "$release_notes"); then
    release_notes_content=""
  fi
else
  release_notes_content=""
fi

# Bullet list of the products (stack names) that require a release
stacks_list=""
if [[ -n $all_modified_stacks ]]; then
  # Word splitting is intended: stack names are space separated
  # shellcheck disable=SC2086
  stacks_list=$(printf -- '- %s\n' $all_modified_stacks)
fi

if [[ $require_release_notes == true ]] && [[ -n $release_notes_content ]]; then
  {
    echo "✅ Release Notes are required and have been provided"
    echo ""
    echo "📦 Products requiring a release:"
    echo "$stacks_list"
  } | tee "$GITHUB_STEP_SUMMARY"

elif [[ $require_release_notes == true ]] && [[ -z $release_notes_content ]]; then
  {
    echo "❌ Release Notes are missing from PR"
    echo ""
    echo "📦 Products requiring a release:"
    echo "$stacks_list"
  } | tee "$GITHUB_STEP_SUMMARY"
  exit 1

elif [[ $require_release_notes == false ]] && [[ -n $release_notes_content ]]; then
  echo "❌ Release Notes should not be included in PR - no release related files have been modified" | tee "$GITHUB_STEP_SUMMARY"
  exit 1

elif [[ $require_release_notes == false ]] && [[ -z $release_notes_content ]]; then
  echo "✅ No release related files have been modified — Release Notes not required" | tee "$GITHUB_STEP_SUMMARY"
  exit 0
fi

{
  echo "ALL_MODIFIED_STACKS=${all_modified_stacks}" >> "$GITHUB_OUTPUT"
  echo "UPDATE_TYPE=${update_type}" >> "$GITHUB_OUTPUT"
  echo "RELEASE_NOTES<<EOF_RELEASE_NOTES"
  echo "${release_notes}"
  echo "EOF_RELEASE_NOTES"
} >> "$GITHUB_OUTPUT"
