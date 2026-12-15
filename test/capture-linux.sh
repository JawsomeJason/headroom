#!/bin/sh
# Copy the /proc files headroom reads into DIR (a fake /proc root).
# Usage: capture-linux.sh DIR   (run on a real Linux box or container)
set -eu
d=$1
mkdir -p "$d/pressure"
cp /proc/meminfo "$d/meminfo"
cp /proc/pressure/memory "$d/pressure/memory"
for p in /proc/[0-9]*; do
	[ -r "$p/smaps_rollup" ] && [ -r "$p/comm" ] || continue
	mkdir -p "$d/${p#/proc/}"
	cp "$p/comm" "$p/cmdline" "$p/smaps_rollup" "$d/${p#/proc/}/"
done
df -Pk / >"$d/df"
uname -srm >"$d/uname"
