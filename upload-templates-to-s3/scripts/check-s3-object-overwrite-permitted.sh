#!/usr/bin/env bash
set -euo pipefail

# Checks if an object in S3 can be overwritten.

S3_BUCKET_NAME="${1:-}"
S3_OBJECT_PREFIX="${2:-}"
S3_OBJECT_KEY="${3:-}"

# Append a trailing '/' only if S3_OBJECT_PREFIX is non-empty (and doesn't already end with one)
[[ -n $S3_OBJECT_PREFIX ]] && S3_OBJECT_PREFIX="${S3_OBJECT_PREFIX%/}/"
echo "Getting bucket configuration" 1>&2
if aws s3api get-object-lock-configuration --bucket "${S3_BUCKET_NAME}" > /dev/null 2>&1; then
  echo "Checking if S3 object exists..." 1>&2
  if aws s3api head-object --bucket "${S3_BUCKET_NAME}" --key "${S3_OBJECT_PREFIX}${S3_OBJECT_KEY}" > /dev/null 2>&1; then
    echo "file ${S3_BUCKET_NAME}${S3_OBJECT_PREFIX}${S3_OBJECT_KEY} exists" 1>&2
    exit 1
  fi
fi
