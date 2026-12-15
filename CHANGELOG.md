# Changelog

Format follows [Keep a Changelog](https://keepachangelog.com), versions follow [semver](https://semver.org).

## [0.2.0] - 2026-12-15

### Added
- Linux support (WSL included): PSI for pressure, `MemAvailable`, and per-process PSS.
- Contract: `--json` (versioned schema), `--quiet`, `--need`, `--reserve`, `--max-fraction`, `--min-disk`, `--psi-max`, `--pattern`, matching `HEADROOM_*` environment variables, `--help`, `man headroom`.
- Exit codes: 0 ok, 1 no room, 2 usage error, 3 unsupported OS.
- macOS footprint helper (`proc_pid_rusage`), with a `top` fallback.
- bats tests on captured fixtures, shellcheck, shfmt, GitHub Actions on macOS and Ubuntu.

### Changed
- Agent memory is physical footprint (macOS) or PSS (Linux), not the RSS of every process whose command line matched.
- Processes match on name or executable path. Claude Code's macOS process name is its version number, so the old command-line match was the only thing that found it.
- Defaults calibrated from traces (see README): macOS reserve 3 GB and 160% of RAM, Linux 80% of RAM.
- The reason list names every failing check, not only the first.
- `available` counts fractional GB instead of truncating.
- The counters line prints `level=` (macOS) or `psi_some_avg10=` (Linux).

## [0.1.1] - earlier
- macOS only. Printed counters, then `ok` or `no: <reason>`.
