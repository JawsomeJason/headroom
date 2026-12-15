#!/usr/bin/env bats
# Every branch and exit code of bin/headroom, on captured macOS and Linux
# inputs. See fixtures/README.md for how each fixture was captured.

ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
HEADROOM="$ROOT/bin/headroom"

setup() {
	WORK="$(mktemp -d)"
	export PATH="$BATS_TEST_DIRNAME/stubs:$PATH"
	export HR_FIX="$WORK/fix"
	unset HEADROOM_NEED_GB HEADROOM_MAX_FRACTION HEADROOM_MIN_DISK_GB HEADROOM_PSI_MAX HEADROOM_PATTERN
}

teardown() {
	rm -rf "$WORK"
}

# mac NAME: a copy of a captured Mac that tests may edit, with the compiled helper stubbed.
mac() {
	cp -R "$BATS_TEST_DIRNAME/fixtures/macos/$1" "$HR_FIX"
	export HR_UNAME=Darwin
	export HEADROOM_FOOTPRINT_BIN="$BATS_TEST_DIRNAME/stubs/footprint"
	export HEADROOM_RESERVE_GB=0 # tests of other checks stay clear of the reserve
	echo 4294967296 >"$HR_FIX/footprint" # 4 GiB of agents unless a test says otherwise
}

# linux NAME: a copy of a captured /proc tree used as HEADROOM_PROC.
linux() {
	cp -R "$BATS_TEST_DIRNAME/fixtures/linux/$1" "$HR_FIX"
	export HR_UNAME=Linux
	export HEADROOM_PROC="$HR_FIX"
}

json() { printf '%s' "$output" | python3 -c "import json,sys; d=json.load(sys.stdin); print($1)"; }

# ---- contract: usage, version, exit 2 ----

@test "--help prints usage and exits 0" {
	run "$HEADROOM" --help
	[ "$status" -eq 0 ]
	[[ "$output" == Usage:\ headroom* ]]
	[[ "$output" == *"3  unsupported OS"* ]]
}

@test "--version prints the version and exits 0" {
	run "$HEADROOM" --version
	[ "$status" -eq 0 ]
	[[ "$output" =~ ^headroom\ [0-9]+\.[0-9]+\.[0-9]+$ ]]
}

@test "unknown flag exits 2 with a hint on stderr" {
	run "$HEADROOM" --bogus
	[ "$status" -eq 2 ]
	[[ "$output" == *"unknown argument: --bogus"* ]]
	[[ "$output" == *"headroom --help"* ]]
}

@test "--need without a value exits 2" {
	run "$HEADROOM" --need
	[ "$status" -eq 2 ]
}

@test "--need with a non-number exits 2" {
	run "$HEADROOM" --need four
	[ "$status" -eq 2 ]
	[[ "$output" == *"need must be a non-negative number"* ]]
}

@test "--max-fraction with two dots exits 2" {
	run "$HEADROOM" --max-fraction 1.2.3
	[ "$status" -eq 2 ]
}

@test "a bad HEADROOM_NEED_GB exits 2" {
	HEADROOM_NEED_GB=-1 run "$HEADROOM"
	[ "$status" -eq 2 ]
}

# ---- unsupported (exit 3) ----

@test "an unknown OS exits 3" {
	mac m4-ok
	HR_UNAME=FreeBSD run "$HEADROOM"
	[ "$status" -eq 3 ]
	[[ "$output" == *"unsupported OS"* ]]
}

@test "a Linux kernel without PSI exits 3" {
	linux linux-idle
	rm -r "$HR_FIX/pressure"
	run "$HEADROOM"
	[ "$status" -eq 3 ]
	[[ "$output" == *"no PSI"* ]]
}

# ---- macOS branches ----

@test "macOS: the default 3 GB reserve refuses a Mac with 4 GB reclaimable" {
	mac m4-ok
	unset HEADROOM_RESERVE_GB
	run "$HEADROOM"
	[ "$status" -eq 1 ]
	[[ "$output" =~ no:\ available\ [0-9.]+GB\ \<\ 4\+3GB ]]
}

@test "macOS: ok exits 0 and prints the counters then ok" {
	mac m4-ok
	run "$HEADROOM"
	[ "$status" -eq 0 ]
	[[ "${lines[0]}" == total=24.00GB\ agents=4.00GB\ level=1* ]]
	[ "${lines[1]}" = ok ]
}

@test "macOS: a real capture at level 2 (warn) is no" {
	mac m4-warn
	cp "$BATS_TEST_DIRNAME/fixtures/macos/m4-warn/footprint" "$HR_FIX/footprint"
	run "$HEADROOM" --json
	[ "$status" -eq 1 ]
	[ "$(json "d['reasons'][0]")" = pressure ]
	[ "$(json "d['counters']['pressure']['value']")" = 2 ]
}

@test "macOS: pressure level 2 (warn) alone is no" {
	mac m4-ok
	echo 2 >"$HR_FIX/pressure_level"
	run "$HEADROOM"
	[ "$status" -eq 1 ]
	[[ "$output" == *"no: memory pressure level 2"* ]]
}

@test "macOS: pressure level 4 (critical) is no" {
	mac m4-ok
	echo 4 >"$HR_FIX/pressure_level"
	run "$HEADROOM"
	[ "$status" -eq 1 ]
}

@test "macOS: agents over the RAM fraction is no (budget)" {
	mac m4-ok
	echo 38654705664 >"$HR_FIX/footprint" # 36 GiB: above 160% of 24 GB once 4 GB more is added
	run "$HEADROOM"
	[ "$status" -eq 1 ]
	[[ "$output" == *"no: agents 36.0GB + 4GB > 38.4GB"* ]]
}

@test "macOS: little reclaimable memory is no (available)" {
	mac m4-ok
	run "$HEADROOM" --need 6
	[ "$status" -eq 1 ]
	[[ "$output" == *"available"* ]]
}

@test "macOS: low disk is no" {
	mac m4-ok
	run "$HEADROOM" --min-disk 40
	[ "$status" -eq 1 ]
	[[ "$output" =~ no:\ disk\ [0-9.]+GB\ \<\ 40GB ]]
}

@test "macOS: every failing check is listed" {
	mac m4-ok
	echo 2 >"$HR_FIX/pressure_level"
	run "$HEADROOM" --min-disk 40 --json
	[ "$status" -eq 1 ]
	[ "$(json "','.join(d['reasons'])")" = "pressure,disk" ]
}

@test "macOS: without the compiled helper, top gives the same footprint sum" {
	mac m4-ok
	export HEADROOM_FOOTPRINT_BIN=/nonexistent
	run "$HEADROOM" --json
	got=$(json "d['counters']['agents_gb']")
	pids=$(awk '/claude|node|chrom|vitest/{printf " %s", $1}' "$HR_FIX/ps")
	expect=$(awk -v pids="$pids " '/^PID/{on=1;next} on&&index(pids," "$1" "){m=$2; sub(/[+-]$/,"",m); u=substr(m,length(m)); v=m+0; if(u=="G")v*=1024; else if(u=="K")v/=1024; s+=v} END{printf "%.2f", s/1024}' "$HR_FIX/top")
	[ "$got" = "$expect" ]
}

@test "macOS: --pattern changes which processes count" {
	mac m4-ok
	export HEADROOM_FOOTPRINT_BIN=/nonexistent
	run "$HEADROOM" --json --pattern '^nothing-matches-this$'
	[ "$(json "d['counters']['agents_gb']")" = "0.0" ] || [ "$(json "d['counters']['agents_gb']")" = "0" ]
	[ "$status" -eq 0 ]
}

# ---- Linux branches ----

@test "Linux: ok exits 0 and reports PSI" {
	linux linux-idle
	run "$HEADROOM"
	[ "$status" -eq 0 ]
	[[ "${lines[0]}" == *psi_some_avg10=* ]]
	[ "${lines[1]}" = ok ]
}

@test "Linux: PSS of matching processes is summed from smaps_rollup" {
	linux linux-idle
	run "$HEADROOM" --json
	expect=$(for d in "$HR_FIX"/[0-9]*; do grep -qE 'claude|node|chrom|vitest' "$d/comm" && awk '/^Pss:/{s+=$2} END{print s}' "$d/smaps_rollup"; done | awk '{s+=$1} END{printf "%.2f", s/1048576}')
	[ "$(json "d['counters']['agents_gb']")" = "$expect" ]
	[ "$(awk -v e="$expect" 'BEGIN{print (e>0)}')" = 1 ]
}

@test "Linux: PSI above the threshold is no" {
	linux linux-pressure
	run "$HEADROOM"
	[ "$status" -eq 1 ]
	[[ "$output" == *"no: memory PSI some avg10"* ]]
}

@test "Linux: --psi-max raises the PSI threshold" {
	linux linux-pressure
	run "$HEADROOM" --psi-max 100 --need 0
	[[ "$output" != *PSI* ]]
}

@test "Linux: MemAvailable below --need is no (available)" {
	linux linux-idle
	run "$HEADROOM" --need 1000 --max-fraction 100
	[ "$status" -eq 1 ]
	[[ "$output" == *"available"* ]]
}

@test "Linux: agents over the RAM fraction is no (budget)" {
	linux linux-idle
	run "$HEADROOM" --max-fraction 0
	[ "$status" -eq 1 ]
	[[ "$output" == *"no: agents"* ]]
}

@test "Linux: low disk is no" {
	linux linux-idle
	run "$HEADROOM" --min-disk 100000
	[ "$status" -eq 1 ]
	[[ "$output" == *"disk"* ]]
}

# ---- flags, env, output formats ----

@test "--json matches the documented schema" {
	mac m4-ok
	run "$HEADROOM" --json
	[ "$status" -eq 0 ]
	printf '%s' "$output" | python3 "$BATS_TEST_DIRNAME/check_schema.py" "$ROOT/schema/headroom.schema.json"
}

@test "--json on Linux matches the documented schema" {
	linux linux-pressure
	run "$HEADROOM" --json
	[ "$status" -eq 1 ]
	printf '%s' "$output" | python3 "$BATS_TEST_DIRNAME/check_schema.py" "$ROOT/schema/headroom.schema.json"
	[ "$(json "d['ok']")" = False ]
	[ "$(json "d['reasons'][0]")" = pressure ]
}

@test "--quiet prints nothing and keeps the exit code" {
	mac m4-ok
	run "$HEADROOM" --quiet
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	echo 2 >"$HR_FIX/pressure_level"
	run "$HEADROOM" -q
	[ "$status" -eq 1 ]
	[ -z "$output" ]
}

@test "--need=GB form and the env var both set the need" {
	mac m4-ok
	run "$HEADROOM" --need=7 --json
	[ "$(json "d['thresholds']['need_gb']")" = 7 ]
	HEADROOM_NEED_GB=3 run "$HEADROOM" --json
	[ "$(json "d['thresholds']['need_gb']")" = 3 ]
}

@test "a flag beats the env var" {
	mac m4-ok
	HEADROOM_NEED_GB=3 run "$HEADROOM" --need 5 --json
	[ "$(json "d['thresholds']['need_gb']")" = 5 ]
}
