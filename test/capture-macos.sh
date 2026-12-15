#!/bin/sh
# Capture the commands headroom reads on macOS into fixtures/macos/<name>/.
# Usage: capture-macos.sh NAME   (run on a real Mac; fixtures are plain output)
set -eu
d=$(dirname "$0")/fixtures/macos/$1
mkdir -p "$d"
sysctl -n hw.memsize >"$d/hw.memsize"
sysctl -n kern.memorystatus_vm_pressure_level >"$d/pressure_level"
vm_stat >"$d/vm_stat"
df -Pk / >"$d/df"
# Keep the header and agent-like rows only, so other process names stay private.
# shellcheck disable=SC2009
ps -axo pid=,comm= | grep -E 'claude|node|chrom|vitest|/zsh$|/login$|launchd$' >"$d/ps"
top -l 1 -stats pid,mem | awk 'NR==FNR{k[$1]=1;next} /^PID/{on=1} !on || /^PID/ || ($1 in k)' "$d/ps" - >"$d/top"
"$(dirname "$0")/../libexec/headroom-footprint" 'claude|node|chrom|vitest' >"$d/footprint"
sw_vers >"$d/sw_vers"
