# headroom

Tells you whether this Mac can take one more heavy process, such as an AI coding agent with a dev server and browser tests, without pushing it into memory pressure.

```sh
headroom             # this Mac
ssh other-mac headroom
```

It prints the numbers, then `ok` (exit 0) or `no: <reason>` (exit 1):

```
total=24GB agents=10GB pressure=1 available=7GB disk=30GB budget=19GB
ok
```

## What it checks

| Check | Passes when |
|---|---|
| Memory pressure | macOS reports level 1 (normal) |
| Reclaimable RAM | free + inactive + purgeable is at least 4 GB |
| Budget | running agent processes + 4 GB stay under 80% of RAM |
| Disk | at least 20 GB free on `/` |

It skips two common signals on purpose. `memory_pressure`'s free percentage can read 38% while 10 GB sits in swap. And "swap free" means little, because macOS grows and shrinks its swap files on demand.

## Install

```sh
brew install jawsomejason/tap/headroom
```

macOS only.
