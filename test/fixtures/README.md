# Fixtures

Plain command output, so a reviewer can read each one.

| Fixture | Source |
|---|---|
| `macos/m4-warn` | Captured on a 24 GB Apple Silicon Mac (macOS 27.2) while it sat at pressure level 2 (warn), by `test/capture-macos.sh`. Real `sysctl`, `vm_stat`, `df -Pk /`, `ps` and `top` output (rows trimmed to agent-like processes, workspace names in `ps` made up) and the footprint helper's byte count. |
| `macos/m4-ok` | `m4-warn` with `pressure_level` changed to 1. This is the one derived fixture; the machine never held level 1 and low reclaimable memory together long enough to capture a clean one. |
| `linux/linux-idle` | Captured by `test/capture-linux.sh` in a Docker Desktop VM (Linux 7.0.14-linuxkit, aarch64) with two real `node` processes running and 75 s after the last memory load, so PSI had decayed to 0. |
| `linux/linux-pressure` | Same VM, captured immediately after a 7.5 GB hot-memory run: real PSI `some avg10=17.25`. |

Tests that need other branches (level 4, low disk, big footprint, no PSI) edit one value of a captured fixture in a temp copy and say so in the test.
Not covered: a real WSL2 capture. WSL2 uses the same `/proc` files, but that is not verified here.
