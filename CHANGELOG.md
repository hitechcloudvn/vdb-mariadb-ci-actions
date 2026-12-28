# Changelog

All notable changes to this project are documented here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versions: [SemVer](https://semver.org/).

## [0.1.0] - 2026-12-29

### Added
- `setup-vdb-mariadb` composite action: MariaDB 10.11/11.4/11.8, per-run CA, TLS required, utf8mb4_uca1400_ai_ci, strict sql_mode, DSN output.
- `compat-matrix.yml` reusable workflow running a test command against 10.11, 11.4 and 11.8.
- Self-test workflow using both from this repository.
