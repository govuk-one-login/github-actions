set -eu

stacks_file=${DELETED_STACKS_FILE:-}

if [[ ${1:-} == delete ]]; then
  while [[ ${2:-} ]]; do
    case $2 in
      --stack-name)
        shift
        stack_name=$2
        ;;
      --region)
        shift
        region=$2
        ;;
    esac
    shift
  done

  echo "Deleted stack $stack_name in region $region"

  deleted_stacks=()
  if [[ $stacks_file ]]; then
    touch "$stacks_file"
    mapfile -t deleted_stacks < "$stacks_file"
    echo "$stack_name" >> deleted_stacks
  fi

  deleted_stacks+=("$stack_name")
  echo "DELETED_STACKS=${deleted_stacks[*]}" >> "$GITHUB_ENV"
  echo "DELETED_STACKS_REGION=$region" >> "$GITHUB_ENV"
  exit 0
fi

if [[ ${1:-} == package ]]; then
  s3_bucket=""
  s3_prefix=""
  template_file=""
  output_template_file=""
  signing_profiles=""
  metadata=""
  region=""

  for arg in "$@"; do
    echo "ARG: $arg"
    case $arg in
      --s3-bucket=*)
        s3_bucket="${arg#*=}"
        ;;
      --s3-prefix=*)
        s3_prefix="${arg#*=}"
        ;;
      --template-file=*)
        template_file="${arg#*=}"
        ;;
      --output-template-file=*)
        output_template_file="${arg#*=}"
        ;;
      --signing-profiles=*)
        signing_profiles="${arg#*=}"
        ;;
      --metadata=*)
        metadata="${arg#*=}"
        ;;
      --region=*)
        region="${arg#*=}"
        ;;
    esac
  done

  code_uri="s3://${s3_bucket}/${s3_prefix:+$s3_prefix/}1234567890abcdefg"

  # Creates a dummy template file as an output of sam package
  cat > "$output_template_file" << EOF
AWSTemplateFormatVersion: '2010-09-09'
Transform: AWS::Serverless-2016-10-31
Description: Test template for package-application action
Resources:
  TestFunction:
    Type: AWS::Serverless::Function
    Properties:
      Handler: index.handler
      Runtime: nodejs20.x
      CodeUri: ${code_uri}
EOF

  {
    echo "SAM_PACKAGE_S3_BUCKET=$s3_bucket"
    echo "SAM_PACKAGE_S3_PREFIX=$s3_prefix"
    echo "SAM_PACKAGE_TEMPLATE=$template_file"
    echo "SAM_PACKAGE_OUTPUT_TEMPLATE=$output_template_file"
    echo "SAM_PACKAGE_SIGNING_PROFILES=$signing_profiles"
    echo "SAM_PACKAGE_METADATA=$metadata"
    echo "SAM_PACKAGE_REGION=$region"
  } >> "$GITHUB_ENV"
  exit 0
fi

echo "Unknown command: $*"
exit 1
