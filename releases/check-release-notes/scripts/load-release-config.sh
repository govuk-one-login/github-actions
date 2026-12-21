#!/usr/bin/env bash
#
# Loads the release config from either an input variable or a file.
# The input parameter CONFIG is expected to contain a YAML like config
# data structure structure and CONFIG_FILE is expected to contain the
# path to a file, containing a YAML like config data structure, e.g.
#
# config:
#  - budget-alerts:
#  - build-notifications:
#  - canary-circuit-breaker:
set -euo pipefail

CONFIG="${CONFIG:-}"
CONFIG_FILE="${CONFIG_FILE:-}"

if [[ -n ${CONFIG} && -n ${CONFIG_FILE} ]]; then
  echo "❌ Inputs 'config' and 'config-file' cannot both be specified" | tee -a "$GITHUB_STEP_SUMMARY" >&2
  exit 1
elif [[ -n ${CONFIG} ]]; then
  CONFIG=$(echo "$CONFIG" | yq e 'if has("config") then .config[] else .[] end' -)
  echo "ℹ️ Loaded product specific config from input parameter" >&2
elif [[ -n ${CONFIG_FILE} ]]; then
  CONFIG=$(yq e 'if has("config") then .config[] else .[] end' < "${CONFIG_FILE}")
  echo "ℹ️ Loaded product specific config from file: ${CONFIG_FILE}" >&2
else
  echo "️ℹ️ No product specific config specified" >&2
fi

echo "$CONFIG"
