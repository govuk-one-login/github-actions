# Release Actions

Shared actions for managing the release process of products across Digital Identity repositories.

---

## `check-release-notes`

### Summary

Validates that a PR includes release notes when changes are made to tracked product directories. Fails if release notes are required but missing, or if they are present but not required.

### Requirements

- Must run on a `pull_request` or `push` to `main` event (or `workflow_dispatch` with `PR_NUMBER` set)
- If the PR contains changes to release-tracked files, the PR body must contain a release notes section in the following format, where `<PATCH|MINOR|MAJOR>` is exactly one of those three values, e.g.:

  ```
  ## Release Notes PATCH
  Your release notes here.
  ### _End Release Notes_
  ```

### Caveats

- Only one of `config` or `config-file` should be provided, not both.
- Without a `config` or `config-file`, all changed directories are considered release-tracked.
- If all changed files are covered by `exclude-patterns`, no release will be created and release notes are not required — the `## Release Notes` section can be left as the PR template default.
- When using the inline `config` input, the value must use the YAML block scalar `|` to preserve newlines. When using `config-file`, the file must include a top-level `config:` key.

**`config-file` format** (e.g. `release-config.yaml`):

```yaml
config:
  - my-product:
  - my-other-product:
      name: my-other-product # Release tag name. Defaults to the key (my-other-product)
      path: src # Directory that triggers a release. Defaults to the key (my-other-product)
      exclude-patterns: # Glob patterns to exclude, additive to the global exclude-patterns input
        - tests/**
```

`name` and `path` are independent — `name` controls the release tag (e.g. `my-product/v1.0.0`), and `path` controls which directory triggers a release. For example, changes in `src` can trigger a release tagged `my-product/v1.0.0` rather than `src/v1.0.0`.

`exclude-patterns` can be set both as an action input (applying globally to all products) and per product in the config. Per-product patterns are appended to the global ones — e.g. use the global input to exclude `tests/**` across all products, and the per-product `exclude-patterns` to exclude files specific to that product.

**Inline `config` format**:

```yaml
- name: Check release notes
  uses: govuk-one-login/github-actions/releases/check-release-notes@main
  with:
    exclude-patterns: |
      tests/**
    config: |
      - my-product:
      - my-other-product:
          name: my-other-product
          path: src
          exclude-patterns:
            - docs/**
```

### How to use it

```yaml
- name: Check release notes
  uses: govuk-one-login/github-actions/releases/check-release-notes@main
  with:
    config-file: ./release-config.yaml
    exclude-patterns: |
      .github/**
      **/README.md
```

| Input              | Required | Description                                                         |
| ------------------ | -------- | ------------------------------------------------------------------- |
| `exclude-patterns` | No       | Glob patterns of files/directories to exclude from release tracking |
| `config`           | No       | Inline YAML config string defining tracked products                 |
| `config-file`      | No       | Path to a YAML config file defining tracked products                |
| `pr-body`          | No       | Override the PR body (used for testing)                             |
| `pr-number`        | No       | Override the PR number (used for testing)                           |

---

## `create-releases`

### Summary

Creates GitHub releases for each product modified in a merged PR. Reads release notes from the PR body, determines the version bump type (`MAJOR`, `MINOR`, or `PATCH`), and publishes a new semver release tag per product.

### Requirements

- A GitHub App token (`gh-app-token`) is required — the built-in `GITHUB_TOKEN` cannot trigger downstream workflows.
- The PR body must contain a valid release notes section (see `check-release-notes` format above).
- Typically run on `push` to `main`.

### Caveats

- Only one of `config` or `config-file` should be provided, not both.
- If all changed files are covered by `exclude-patterns`, no release will be created and release notes are not required — the `## Release Notes` section can be left as the PR template default.
- When using the inline `config` input, the value must use the YAML block scalar `|` to preserve newlines. When using `config-file`, the file must include a top-level `config:` key.

**`config-file` format** (e.g. `release-config.yaml`):

```yaml
config:
  - my-product:
  - my-other-product:
      name: my-other-product # Release tag name. Defaults to the key (my-other-product)
      path: src # Directory that triggers a release. Defaults to the key (my-other-product)
      exclude-patterns: # Glob patterns to exclude, additive to the global exclude-patterns input
        - tests/**
```

`name` and `path` are independent — `name` controls the release tag (e.g. `my-product/v1.0.0`), and `path` controls which directory triggers a release. For example, changes in `src` can trigger a release tagged `my-product/v1.0.0` rather than `src/v1.0.0`.

`exclude-patterns` can be set both as an action input (applying globally to all products) and per product in the config. Per-product patterns are appended to the global ones — e.g. use the global input to exclude `tests/**` across all products, and the per-product `exclude-patterns` to exclude files specific to that product.

**Inline `config` format**:

```yaml
- name: Create releases
  uses: govuk-one-login/github-actions/releases/create-releases@main
  with:
    exclude-patterns: |
      tests/**
    config: |
      - my-product:
      - my-other-product:
          name: my-other-product
          path: src
          exclude-patterns:
            - docs/**
```

### How to use it

```yaml
- name: Create releases
  uses: govuk-one-login/github-actions/releases/create-releases@main
  with:
    gh-app-token: ${{ secrets.GH_APP_TOKEN }}
    config-file: ./release-config.yaml
    artifact-paths: |
      template.yaml
    exclude-patterns: |
      .github/**
      **/README.md
```

| Input              | Required | Description                                                               |
| ------------------ | -------- | ------------------------------------------------------------------------- |
| `gh-app-token`     | Yes      | GitHub App token used to create releases and trigger downstream workflows |
| `artifact-paths`   | No       | Glob patterns of artifacts to upload to the release                       |
| `exclude-patterns` | No       | Glob patterns of files/directories to exclude from release tracking       |
| `pre-release`      | No       | Mark the release as a pre-release. Defaults to `false`                    |
| `latest-release`   | No       | Mark the release as latest. Defaults to `true`                            |
| `publish-release`  | No       | Publish immediately rather than creating a draft. Defaults to `true`      |
| `config`           | No       | Inline YAML config string defining tracked products                       |
| `config-file`      | No       | Path to a YAML config file defining tracked products                      |

---

## `upload-artifact-to-github-release`

### Summary

Uploads one or more artifact files to an existing GitHub release.

### Requirements

- The target release must already exist.
- `release-tag` must match an existing release tag (e.g. `my-product/v1.0.0`).

### Caveats

- If `gh-app-token` is not provided, the action falls back to `GITHUB_TOKEN`. In this case, uploading artifacts will not trigger downstream workflows.

### How to use it

```yaml
- name: Upload artifact to GitHub release
  uses: govuk-one-login/github-actions/releases/upload-artifact-to-github-release@main
  with:
    artifact-paths: template.yaml
    release-tag: ${{ env.RELEASE_TAG }}
    gh-app-token: ${{ secrets.GH_APP_TOKEN }}
```

| Input             | Required | Description                                                              |
| ----------------- | -------- | ------------------------------------------------------------------------ |
| `artifact-paths`  | Yes      | Glob patterns of artifacts to upload                                     |
| `release-tag`     | Yes      | The release tag to upload to (e.g. `my-product/v1.2.3`)                  |
| `gh-app-token`    | No       | GitHub App token. Falls back to `GITHUB_TOKEN` if not provided           |
| `pull-repository` | No       | Whether to checkout the repository before uploading. Defaults to `false` |

---

## `upload-templates-to-s3`

### Summary

Uploads a CloudFormation template to S3. Optionally publishes versioned copies alongside the unversioned one, and prevents overwriting an already-published versioned template.

### Requirements

- AWS credentials must be available, either via `aws-role-arn` or pre-configured in the environment.

### Caveats

- If `template-version` is provided and a versioned object already exists at that key in S3, the action will fail to prevent accidental overwrites.
- An unversioned template is uploaded (e.g. `template.yaml`) and major, minor and patch versioned templates are also uploaded (e.g. `template-v1.yaml`, `template-v1.2.yaml`, `template-v1.2.0.yaml`) when `template-version` is set.

### How to use it

```yaml
- name: Upload template to S3
  uses: govuk-one-login/github-actions/releases/upload-templates-to-s3@main
  with:
    template: template.yaml
    destination-bucket-name: my-deployment-bucket
    s3-prefix: my-product
    template-version: ${{ env.RELEASE_VERSION }}
    aws-role-arn: ${{ secrets.DEPLOYER_ROLE_ARN }}
```

| Input                     | Required | Description                                                              |
| ------------------------- | -------- | ------------------------------------------------------------------------ |
| `template`                | Yes      | Path to the template file to upload                                      |
| `destination-bucket-name` | Yes      | S3 bucket to upload to                                                   |
| `aws-role-arn`            | No       | IAM role ARN to assume. If not provided, uses existing credentials       |
| `aws-region`              | No       | AWS region. Defaults to `eu-west-2`                                      |
| `s3-prefix`               | No       | S3 key prefix for the uploaded object                                    |
| `s3-object-key`           | No       | S3 object key. Defaults to `template.yaml`                               |
| `s3-metadata`             | No       | Newline-delimited `key=value` pairs to set as S3 object metadata         |
| `template-version`        | No       | Semver version string. When set, a versioned copy is also uploaded       |
| `pull-repository`         | No       | Whether to checkout the repository before uploading. Defaults to `false` |
