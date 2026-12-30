<p align="center"><img src="images/banner-en.png" alt="GitHub Actions for vDB MariaDB tests"></p>

# GitHub Actions for vDB MariaDB tests: showcase

**English** · [Tiếng Việt](SHOWCASE.vi.md) · [Back to README](../../README.md)

Start a TLS-only MariaDB in your CI job, or run your tests on all three vDB versions.

Download: [PowerPoint](vdb-mariadb-ci-actions-en.pptx) · [PDF](vdb-mariadb-ci-actions-en.pdf)

## Find database problems before you deploy

| Before | With this project |
| --- | --- |
| Tests use a plain-text database, production requires TLS | TLS is required, with a CA and certificate created for each run |
| Collation and sql_mode differ from the service | utf8mb4_uca1400_ai_ci and strict sql_mode from the start |
| A version upgrade is tested by hand | One workflow call runs your tests on 10.11, 11.4 and 11.8 |

## What the action sets up

<img src="images/features-en.png" alt="Three MariaDB versions; TLS per run; Version matrix; Ready DSN; Masked password; Extra settings">

## Inside one CI job

<img src="images/flow-en.png" alt="Job starts → Certificates → Server up → Outputs → Your tests">

## Two entry points

| Part | What it does |
| --- | --- |
| setup-vdb-mariadb/action.yml | Composite action: inputs, outputs and steps |
| setup-vdb-mariadb/setup.sh | Checks inputs, creates certificates, starts the container |
| workflows/compat-matrix.yml | Reusable workflow that repeats a test command per version |
| tests/check_server.py | Self-test for version, TLS and DSN |

## Add it to a workflow

1. Add the step to your job and pin a tag or commit SHA
2. Pass the dsn and ca-file outputs to your tests
3. Call compat-matrix.yml to cover the three versions

```yaml
steps:
- uses: actions/checkout@v4
- id: db
  uses: >-
    hitechcloudvn/vdb-mariadb-ci-actions/setup-vdb-mariadb@v0.1.0
  with:
    version: "11.4"
- run: npm test
  env:
    DATABASE_URL: ${{ steps.db.outputs.dsn }}
    DATABASE_SSL_CA: ${{ steps.db.outputs.ca-file }}
```

## Not the same as the real service

- **Linux runner with Docker.** The action starts a container on the runner
- **Similar, not identical.** No HA, no backups, other hardware and a self-signed CA. Check exact values with SHOW VARIABLES
- **CA path may need its own setting.** Some drivers do not read ssl-ca from a URL. Use the ca-file output

## Deck preview

[<img src="images/deck-en.png" alt="Deck preview">](vdb-mariadb-ci-actions-en.pdf)
