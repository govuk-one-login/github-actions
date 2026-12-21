# `package-application`

### Summary

Runs `sam package` to upload Lambda function code and layer dependencies to S3 and produce a packaged CloudFormation template with resolved S3 URIs.

### Requirements

- AWS credentials must be available, either via `aws-role-arn` or pre-configured in the environment.
- The SAM CLI must be installed, or a version specified via `sam-version`.

### Caveats

- If `output-template-file` is not set, the input `template-file` is overwritten with the packaged output.
- Code signing via `signing-profile-name` requires the SAM build output to be present at `.aws-sam/build/template.yaml`.

### How to use it

```yaml
- name: Package application
  uses: govuk-one-login/github-actions/sam/package-application@main
  with:
    template-file: template.yaml
    destination-bucket-name: my-deployment-bucket
    output-template-file: cf-template.yaml
    s3-prefix: my-product
    aws-role-arn: ${{ secrets.DEPLOYER_ROLE_ARN }}
```

| Input                     | Required | Description                                                                    |
| ------------------------- | -------- | ------------------------------------------------------------------------------ |
| `template-file`           | Yes      | Path to the SAM template to package                                            |
| `destination-bucket-name` | Yes      | S3 bucket where Lambda artifacts are uploaded                                  |
| `output-template-file`    | No       | Output path for the packaged template. Defaults to overwriting `template-file` |
| `s3-prefix`               | No       | S3 key prefix for uploaded artifacts                                           |
| `s3-metadata`             | No       | Newline-delimited `key=value` pairs to set as S3 object metadata               |
| `aws-role-arn`            | No       | IAM role ARN to assume. If not provided, uses existing credentials             |
| `aws-region`              | No       | AWS region. Defaults to `eu-west-2`                                            |
| `sam-version`             | No       | SAM CLI version to install. Uses the system version if not specified           |
| `signing-profile-name`    | No       | AWS Signer profile name for signing Lambda functions and layers                |
| `pull-repository`         | No       | Whether to checkout the repository before packaging. Defaults to `false`       |
