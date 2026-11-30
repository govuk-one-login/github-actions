#!/usr/bin/env bash
set -euo pipefail

# Uploads template to S3 following the naming convention used by Dev Platform.

REPO_TEMPLATE="${1:-}"
S3_BUCKET_NAME="${2:-}"
S3_OBJECT_PREFIX="${3:-}"
S3_OBJECT_KEY="${4:-}"
REPO_TEMPLATE_VERSION="${5:-}"
S3_OBJECT_METADATA_PARAM="${6:-}"

declare retention_date
declare system_info
declare template_major
declare template_minor
declare status=0

template_major=$(echo "${REPO_TEMPLATE_VERSION}" | cut -d "." -f 1)
template_minor=$(echo "${REPO_TEMPLATE_VERSION}" | cut -d "." -f 2)

# fix so can be run locally as well on github
system_info=$(uname -a)
if [[ $system_info =~ Darwin ]]; then
  retention_date=$(date -v+1y -u +"%Y-%m-%dT%H:%M:%SZ")
elif [[ $system_info =~ Linux ]]; then
  retention_date=$(date -u -d "+1 year" +"%Y-%m-%dT%H:%M:%SZ")
fi

if [[ $S3_OBJECT_KEY == *.yaml || $S3_OBJECT_KEY == *.yml ]]; then
  s3_object_name="${S3_OBJECT_KEY%.*}"
  s3_object_extension="${S3_OBJECT_KEY##*.}"
else
  echo "Object is not in yaml format"
  exit 1
fi

# Append a trailing '/' only if S3_OBJECT_PREFIX is non-empty (and doesn't already end with one)
[[ -n $S3_OBJECT_PREFIX ]] && S3_OBJECT_PREFIX="${S3_OBJECT_PREFIX%/}/"

if [[ ${S3_OBJECT_METADATA_PARAM} == '' ]]; then
  aws s3 cp "${REPO_TEMPLATE}" "s3://${S3_BUCKET_NAME}/${S3_OBJECT_PREFIX}${s3_object_name}-${template_major}.${s3_object_extension}" \
    --content-type "application/yaml" || status=$?
  aws s3 cp "${REPO_TEMPLATE}" "s3://${S3_BUCKET_NAME}/${S3_OBJECT_PREFIX}${s3_object_name}-${template_major}.${template_minor}.${s3_object_extension}" \
    --content-type "application/yaml" || status=$?
  aws s3 cp "${REPO_TEMPLATE}" "s3://${S3_BUCKET_NAME}/${S3_OBJECT_PREFIX}${s3_object_name}-${REPO_TEMPLATE_VERSION}.${s3_object_extension}" \
    --content-type "application/yaml" || status=$?
else
  aws s3 cp "${REPO_TEMPLATE}" "s3://${S3_BUCKET_NAME}/${S3_OBJECT_PREFIX}${s3_object_name}-${template_major}.${s3_object_extension}" \
    --metadata "${S3_OBJECT_METADATA_PARAM}" --content-type "application/yaml" || status=$?
  aws s3 cp "${REPO_TEMPLATE}" "s3://${S3_BUCKET_NAME}/${S3_OBJECT_PREFIX}${s3_object_name}-${template_major}.${template_minor}.${s3_object_extension}" \
    --metadata "${S3_OBJECT_METADATA_PARAM}" --content-type "application/yaml" || status=$?
  aws s3 cp "${REPO_TEMPLATE}" "s3://${S3_BUCKET_NAME}/${S3_OBJECT_PREFIX}${s3_object_name}-${REPO_TEMPLATE_VERSION}.${s3_object_extension}" \
    --metadata "${S3_OBJECT_METADATA_PARAM}" --content-type "application/yaml" || status=$?
fi

echo "Checking if object lock is enabled for bucket" 1>&2
if aws s3api get-object-lock-configuration --bucket "${S3_BUCKET_NAME}" > /dev/null 2>&1; then
  echo "Setting object retention for ${S3_OBJECT_PREFIX}${s3_object_name}-${REPO_TEMPLATE_VERSION}.${s3_object_extension}" 1>&2
  aws s3api put-object-retention \
    --bucket "${S3_BUCKET_NAME}" \
    --key "${S3_OBJECT_PREFIX}${s3_object_name}-${REPO_TEMPLATE_VERSION}.${s3_object_extension}" \
    --retention "{\"Mode\": \"GOVERNANCE\", \"RetainUntilDate\": \"$retention_date\"}" > /dev/null 2>&1
else
  echo "Object lock configuration not found or not enabled for bucket" 1>&2
fi

exit $status
