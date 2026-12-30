<p align="center"><img src="docs/presentation/images/banner-en.png" alt="GitHub Actions for vDB MariaDB tests: Start a TLS-only MariaDB in your CI job, or run your tests on all three vDB versions"></p>

# GitHub Actions for vDB MariaDB tests

**English** · [Tiếng Việt](README.vi.md)

A composite action and a reusable workflow for teams whose application runs on HiTechCloud vDB MariaDB. The action starts MariaDB 10.11, 11.4 or 11.8 in Docker with settings close to the managed service; the workflow repeats your test command for each version. Everything runs on the GitHub runner: no credentials, no connection to HiTechCloud.

> Independent project by HiTechCloud. Not an official product of, and not endorsed by, the MariaDB Foundation or MariaDB plc. MariaDB is a trademark of MariaDB plc / MariaDB Foundation.

**Showcase**: [features, flow, components](docs/presentation/SHOWCASE.md) · **Overview deck**: [PowerPoint](docs/presentation/vdb-mariadb-ci-actions-en.pptx), [PDF](docs/presentation/vdb-mariadb-ci-actions-en.pdf)

<p align="center"><img src="docs/presentation/images/features-en.png" alt="What the action sets up: Three MariaDB versions; TLS per run; Version matrix; Ready DSN; Masked password; Extra settings"></p>

## How it works

<p align="center"><img src="docs/presentation/images/flow-en.png" alt="Job starts → Certificates → Server up → Outputs → Your tests"></p>

## What is included

* **`setup-vdb-mariadb`**: composite action: starts MariaDB 10.11 / 11.4 / 11.8 in Docker
  with a per-run CA and server certificate, TLS required (`require_secure_transport=ON`),
  `utf8mb4` + `utf8mb4_uca1400_ai_ci`, strict `sql_mode`, an application user with
  `REQUIRE SSL`; outputs a DSN.
* **`compat-matrix.yml`**: reusable workflow: runs your test command once per version
  (default `["10.11", "11.4", "11.8"]`).

Pin a release tag (`@v0.1.0`) or a commit SHA. No credentials are needed: everything runs
on the GitHub runner, nothing connects to HiTechCloud.

## setup-vdb-mariadb

```yaml
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - id: db
        uses: hitechcloudvn/vdb-mariadb-ci-actions/setup-vdb-mariadb@v0.1.0
        with:
          version: "11.4"
      - run: npm test
        env:
          DATABASE_URL: ${{ steps.db.outputs.dsn }}
          DATABASE_SSL_CA: ${{ steps.db.outputs.ca-file }}
```

| Input | Default | |
|---|---|---|
| `version` | `11.4` | `10.11`, `11.4` or `11.8` |
| `database` / `user` | `app` / `app` | `[A-Za-z0-9_]` |
| `password` | random | masked in logs |
| `port` | `3306` | bound to `127.0.0.1`; use different ports for several instances |
| `tls` | `true` | `false` allows plain-text connections |
| `max-connections` | `200` | |
| `extra-config` | | extra `[mariadb]` lines |
| `wait-timeout` | `180` | seconds |

| Output | Example |
|---|---|
| `dsn` | `mariadb://app:***@127.0.0.1:3306/app?ssl-ca=/home/runner/work/_temp/vdb-mariadb-3306/certs/ca.pem` |
| `host`, `port`, `database`, `user`, `password` | split values |
| `ca-file` | CA to verify the server certificate (host name `localhost` or `127.0.0.1`) |
| `container`, `server-version` | `vdb-mariadb-3306`, `11.4.x-MariaDB-…` |

Drivers that do not read `ssl-ca` from a URL need the CA path passed separately
(`ca-file`). Verify the certificate in your test configuration the same way you do in
production: vDB requires TLS.

## compat-matrix.yml

```yaml
jobs:
  mariadb-compat:
    uses: hitechcloudvn/vdb-mariadb-ci-actions/.github/workflows/compat-matrix.yml@v0.1.0
    with:
      python-version: "3.12"
      setup-command: pip install -e ".[test]"
      test-command: pytest -m db
      # versions: '["11.4", "11.8"]'   # default: all three vDB versions
```

The test command gets `VDB_DSN`, `VDB_HOST`, `VDB_PORT`, `VDB_DATABASE`, `VDB_USER`,
`VDB_PASSWORD`, `VDB_SSL_CA` and `VDB_MARIADB_VERSION`. Other inputs: `tls`,
`node-version`, `working-directory`, `runs-on`, `timeout-minutes`, `actions-ref` (ref of this
repository used for the action; keep it equal to the ref in `uses:`).

## Differences from a real vDB service

Same MariaDB major version and the settings above, but not the same server: no HA, no
backups, different hardware, a self-signed CA instead of the service CA, and a single
`app` account with full rights on its database. Check exact variable values on your
service with `SHOW VARIABLES` and pass them through `extra-config` if your tests depend on
them.

## CI

[![CI](https://github.com/hitechcloudvn/vdb-mariadb-ci-actions/actions/workflows/ci.yml/badge.svg)](https://github.com/hitechcloudvn/vdb-mariadb-ci-actions/actions/workflows/ci.yml)

## License

Apache-2.0, see [LICENSE](LICENSE).

## Project documents

[License](LICENSE) · [Notices](NOTICE) · [Security policy](SECURITY.md) · [Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Support](SUPPORT.md) · [Changelog](CHANGELOG.md)
