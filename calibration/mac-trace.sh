#!/bin/sh
# Sample this Mac's counters every INTERVAL seconds for DURATION seconds.
# Usage: mac-trace.sh DURATION INTERVAL > mac-trace.csv
echo "t,level,total_gb,avail_gb,agents_footprint_gb,agents_rss_gb,compressor_gb"
t0=$(date +%s)
while [ $(($(date +%s) - t0)) -lt "$1" ]; do
	j=$("$(dirname "$0")/../bin/headroom" --json)
	rss=$(ps -axo rss=,comm= | awk '/claude|node|chrom|vitest/{s+=$1} END{printf "%.2f", s/1048576}')
	comp=$(vm_stat | awk '/page size of/{ps=$8} /occupied by compressor/{printf "%.2f", $5*ps/1073741824}')
	echo "$j" | python3 -c "
import json,sys; d=json.load(sys.stdin); c=d['counters']
print(f\"$(($(date +%s) - t0)),{c['pressure']['value']},{c['total_gb']},{c['available_gb']},{c['agents_gb']},$rss,$comp\")"
	sleep "$2"
done
