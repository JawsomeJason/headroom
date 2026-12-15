# headroom

Says whether this machine can take one more heavy process, such as an AI coding agent with a dev server and browser tests, without pushing it into memory pressure. Works on macOS and Linux (WSL counts as Linux).

```sh
headroom                     # this machine
headroom --need 6 --json     # a bigger process, machine-readable
ssh other-box headroom -q && start-worker
```

```
$ headroom
total=24.00GB agents=27.33GB level=1 available=8.50GB disk=23.66GB
ok
$ headroom   # the captured m4-warn fixture
total=24.00GB agents=32.97GB level=2 available=5.07GB disk=27.17GB
no: memory pressure level 2 (1 = normal); available 5.1GB < 4+3GB
```

## Usage

```
headroom [--json] [--quiet] [--need GB] [--help] [--version]
```

| Flag | Env var | Default | Meaning |
|---|---|---|---|
| `--need GB` | `HEADROOM_NEED_GB` | 4 | Memory the new process needs |
| `--reserve GB` | `HEADROOM_RESERVE_GB` | 3 macOS, 0 Linux | Reclaimable memory to keep free beyond `--need` |
| `--max-fraction PCT` | `HEADROOM_MAX_FRACTION` | 160 macOS, 80 Linux | Agents plus `--need` may use this % of RAM |
| `--min-disk GB` | `HEADROOM_MIN_DISK_GB` | 20 | Free space on `/` |
| `--psi-max PCT` | `HEADROOM_PSI_MAX` | 1 | Linux: largest PSI `some` avg10 |
| `--pattern REGEX` | `HEADROOM_PATTERN` | `claude\|node\|chrom\|vitest` | Process names or executable paths that count as agents |
| `--json` | | | One JSON object, [schema](schema/headroom.schema.json) version 1 |
| `-q, --quiet` | | | No text output; the exit code answers |

Flags beat environment variables, which beat the defaults. `man headroom` has the full page.

| Exit | Meaning |
|---|---|
| 0 | ok, there is room |
| 1 | no room (the reasons are printed, or listed in `reasons` with `--json`) |
| 2 | usage error |
| 3 | unsupported OS, or a Linux kernel without PSI |

## What it reads

| | macOS | Linux |
|---|---|---|
| Pressure | `kern.memorystatus_vm_pressure_level` must be 1 | `/proc/pressure/memory` PSI `some avg10` must be at most `--psi-max` |
| Reclaimable | `vm_stat` free + inactive + purgeable pages | `MemAvailable` in `/proc/meminfo` |
| Agent memory | physical footprint per process (resident plus compressed) | PSS from `/proc/<pid>/smaps_rollup` |

It never sums RSS, uses `memory_pressure`'s free percentage, or looks at swap free. RSS hides compressed pages and double counts shared ones. The free percentage can read 38% while 10 GB sits in swap. Swap free means little when macOS grows and shrinks swap on demand.

On Linux, processes owned by other users have unreadable `smaps_rollup` and count as zero unless you run as root.

## Calibration

Every default came from an experiment, in [`calibration/`](calibration). The limits are stated next to each result.

**RSS vs footprint.** On this 24 GB Mac with 12 Claude Code workers running, the processes matching the default pattern sum to 11 to 13 GB of RSS and 27 to 35 GB of footprint, because about 8 GB sits in the compressor. One `Orca Helper` process shows 46 MB RSS and 379 MB footprint. The footprint helper matches Apple's `footprint(1)` to the megabyte (478 MB and 379 MB for the two Orca pids I checked). RSS undercounts by 2 to 8 times, so the old RSS budget could not see the memory that causes pressure.

**Per-process GB.** A trace of 12 live workers (a `claude` process plus its children, 15 s samples for 4.5 minutes) peaked at a median 1.3 GB, p90 3.2 GB and max 4.3 GB of footprint. The default stays at 4 GB. It sits at the p90 and below the max, and it is an input, so `--need` is the knob.

**macOS decision rule.** 59 samples, 10 s apart, from one Mac that hovered on the edge of "warn": 38 reached pressure level 2 within 30 s, 21 stayed calm. A candidate says ok when pressure is level 1, agents + need fit in the fraction of RAM, and available is at least need + reserve.

| Candidate (metric, max % RAM, need, reserve) | False-ok | False-no |
|---|---|---|
| Level only | 5/38 | 0/21 |
| Old default: RSS, 80%, 4 GB, 0 | 5/38 | 0/21 |
| Footprint, 80%, 4 GB, 0 | 0/38 | 21/21 |
| Footprint, 120%, 4 GB, 3 GB | 0/38 | 21/21 |
| Footprint, 140%, 4 GB, 3 GB | 0/38 | 12/21 |
| Footprint, 160%, need 2, reserve 3 | 5/38 | 0/21 |
| **Footprint, 160%, 4 GB, 3 GB (default)** | **0/38** | **9/21** |
| Footprint, 160%, 4 GB, 4 GB | 0/38 | 17/21 |

Footprint passes 100% of RAM here because compressed pages count, so an 80% cap says no every time. The sharp separator on this trace is available memory: calm samples had at least 5.6 GB, pressure samples up to 6.9 GB. Hence the 3 GB macOS reserve. Caveats: one Mac, 59 correlated samples, and the second Mac was not reachable from the test machine. Treat the numbers as a baseline, and rerun [`calibration/analyze.py`](calibration/analyze.py) on a trace from your own machine.

**Linux PSI.** In a Docker Desktop VM (Linux 7.0, 7.75 GiB RAM, 1 GB swap) a 2 GB worker started on top of 0 to 7 GB of hot memory:

| Already held | MemAvailable at start | PSI some avg10 at start | Result |
|---|---|---|---|
| 0 GB | 7.22 GB | 0.00 | fine |
| 3 GB | 4.19 GB | 0.00 | fine |
| 5 GB | 2.17 GB | 0.00 | fine |
| 6 GB | 1.19 GB | 0.00 | 0.78 s stall, PSI peaked at 4.36 |
| 6.5 GB | 0.77 GB | 0.16 | container died |
| 7 GB | 0.33 GB | 0.49 | container died |

| Rule on the 6 starts | False-ok | False-no |
|---|---|---|
| MemAvailable at least need | 0/3 | 0/3 |
| PSI some avg10 at most 0.1 | 1/3 | 0/3 |
| PSI some avg10 at most 1 | 3/3 | 0/3 |
| PSI some avg10 at most 5 | 3/3 | 0/3 |
| Old RSS budget: held + need at most 80% of RAM | 0/3 | 1/3 |

PSI is zero until the machine is already stalling: holding 7.0 GB showed 0.00, holding 7.5 GB showed 13.7 average and 38 peak. So PSI is a backstop for a machine that is already thrashing, and `MemAvailable` makes the call. No benign sample passed 0.17 and one real stall peaked at 4.36, so 1 is the default: anything from 0.5 to 4 separates the same samples in this data. I could not match it to macOS "warn" directly. The Mac and the VM cannot be compared on one scale, and inducing "warn" on a shared Mac was not safe. The Mac did reach "warn" by itself during the work, and that capture is a test fixture.

**sh vs compiled.** Plain POSIX sh cannot read `ri_phys_footprint`. The compiled helper (45 lines of C using `proc_pid_rusage`) takes 7 ms and the whole command 29 ms. The sh fallback, which parses `top -l 1` and gives the same number to within 0.03 GB, takes 650 ms. The old RSS pipeline took 39 ms. Choice: sh script plus a macOS-only helper that Homebrew builds, with `top` as the fallback when the helper is absent. Linux needs no binary.

## Install

```sh
brew install jawsomejason/tap/headroom
```

On macOS Homebrew compiles the helper with the Xcode command line tools. Linux (Homebrew on Linux, or copy `bin/headroom`) needs only sh, awk and grep.

## Development

```sh
make lint   # shellcheck and shfmt
make test   # bats, on captured macOS and Linux inputs
```

Fixtures and how they were captured: [`test/fixtures/README.md`](test/fixtures/README.md).

## License

MIT
