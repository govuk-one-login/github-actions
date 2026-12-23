#!/usr/bin/env bash
# vim:shiftwidth=2
#
# Wrapper around shellcheck for actionlint and jactionlint (see .pre-commit-config.yaml).
#
# Some shellcheck builds print nothing at all for --format=json when they find nothing (for example when the file is
# empty or /dev/null). actionlint and jactionlint then stop with
#   could not parse JSON output from shellcheck: unexpected end of JSON input
# This wrapper runs the real shellcheck with the same arguments and, only when JSON was requested and the output is
# empty, prints the valid "no findings" document instead. Everything else (other formats, non-empty output, stderr,
# stdin, the exit status) is passed through unchanged.
#
# The empty document is "[]" for --format=json and {"comments":[]} for --format=json1, which is what shellcheck itself
# prints when there are no findings. A bare "{}" would not do: both linters read --format=json output as a list and
# reject an object ("cannot unmarshal object into Go value of type []...shellcheckError").
#
# Usage:  shellcheck-wrapper.sh [shellcheck arguments]       (e.g. actionlint -shellcheck <this script>)
# Environment:
#   SHELLCHECK_REAL   command or path of the real shellcheck (default: shellcheck)

set -o errexit
set -o pipefail
set -o nounset

real="${SHELLCHECK_REAL:-shellcheck}"

if ! command -v "$real" > /dev/null 2>&1; then
  echo "$(basename "$0"): shellcheck not found: $real" >&2
  exit 127
fi

# Find the requested output format: --format=json, --format json, -f json or -fjson.
format=""
previous=""
for argument in "$@"; do
  if [[ "$previous" == "-f" || "$previous" == "--format" ]]; then
    format="$argument"
  else
    case "$argument" in
      --format=*) format="${argument#--format=}" ;;
      -f?*) format="${argument#-f}" ;;
    esac
  fi
  previous="$argument"
done

unset SHELLCHECK_OPTS

# cat << X > jtm.out
# real: '$real'
# format: '$format'
# SHELLCHECK_OPTS: '$SHELLCHECK_OPTS'
# arg: '$@'
# X

# Only the JSON formats need fixing; leave everything else untouched.
case "$format" in
  json | json1) ;;
  *) exec "$real" "$@" ;;
esac

# cat > "jtm.tmp"
# input=$( cat jtm.tmp )
# cat << X >> jtm.out
# Now doing it with stdin:
# ---
# $input
# ---
# X

# The real shellcheck exits non-zero when it reports findings: that is a result, not an error of this wrapper.
status=0
output=$("$real" --color=never "$@" ) || status=$?

if [[ -z "${output//[[:space:]]/}" ]]; then
  case "$format" in
    json) output='[]' ;;
    json1) output='{"comments":[]}' ;;
  esac
fi

# cat << X >> jtm.out
# output: '$output'
# status: '$status'
# X
# printf '%s\n' "$output" >> jtm.out

printf '%s\n' "$output"
exit "$status"
