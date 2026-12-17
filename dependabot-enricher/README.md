# FIRE-64 dependabot-tester

This is for a firebreak project.

The repo contains an npm lockfile which contains known-bad versions of `ansi-regex` and `@grpc/grpc-js-xds`. Dependabot should pick up the vulnerabilities.

[dependabot-enricher.yaml](./.github/workflows/dependabot-enricher.yaml) is intended to decorate Dependabot Pull Requests with information that helps developers prioritise vulnerability patches.  It uses a GitHub App -- [dependabot-enricher
](https://github.com/organizations/govuk-one-login-staging/settings/installations/185817485) -- to authenticate with the GitHub API.

See [FIRE-64](https://govukverify.atlassian.net/browse/FIRE-64)
