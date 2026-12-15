"""False-ok / false-no table for the macOS candidates.
Truth for a sample at time t: the machine reached pressure level >= 2 within the
next 30 s (what starting one more process would have run into).
A candidate says "ok" when level == 1, metric + need <= frac% of RAM, and
available >= need + reserve.  Usage: analyze.py mac-trace.csv"""
import csv, sys

HORIZON = 30
rows = [{k: float(v) for k, v in r.items()} for r in csv.DictReader(open(sys.argv[1]))]
ahead = max(1, round(HORIZON / (rows[1]["t"] - rows[0]["t"])))
truth = [any(rows[j]["level"] >= 2 for j in range(i, min(len(rows), i + ahead + 1))) for i in range(len(rows))]
P, F = sum(truth), len(truth) - sum(truth)
print(f"{len(rows)} samples: {P} reach pressure within {HORIZON}s, {F} stay calm\n")
print("| candidate | metric | max % RAM | need GB | reserve GB | false-ok | false-no |")
print("|---|---|---|---|---|---|---|")
CANDS = [
    ("level only", "agents_rss_gb", 1e9, 0, 0),
    ("old default (RSS)", "agents_rss_gb", 80, 4, 0),
    ("RSS, 100%", "agents_rss_gb", 100, 4, 0),
    ("footprint, 80%", "agents_footprint_gb", 80, 4, 0),
    ("footprint, 100%", "agents_footprint_gb", 100, 4, 0),
    ("footprint, 120%", "agents_footprint_gb", 120, 4, 0),
    ("footprint, 140%, reserve 3", "agents_footprint_gb", 140, 4, 3),
    ("footprint, 150%, reserve 3", "agents_footprint_gb", 150, 4, 3),
    ("footprint, 120%, need 2", "agents_footprint_gb", 120, 2, 3),
    ("footprint, 120%, need 6", "agents_footprint_gb", 120, 6, 3),
    ("footprint, 120%, reserve 2", "agents_footprint_gb", 120, 4, 2),
    ("footprint, 120%, reserve 3", "agents_footprint_gb", 120, 4, 3),
    ("footprint, 120%, reserve 4", "agents_footprint_gb", 120, 4, 4),
    ("**chosen**: footprint, 160%, reserve 3", "agents_footprint_gb", 160, 4, 3),
    ("footprint, 160%, need 6, reserve 3", "agents_footprint_gb", 160, 6, 3),
    ("footprint, 160%, need 2, reserve 3", "agents_footprint_gb", 160, 2, 3),
    ("footprint, 160%, reserve 4", "agents_footprint_gb", 160, 4, 4),
    ("footprint, 180%, reserve 3", "agents_footprint_gb", 180, 4, 3),
]
for name, m, frac, need, res in CANDS:
    fo = fn = 0
    for r, t in zip(rows, truth):
        ok = r["level"] == 1 and r[m] + need <= r["total_gb"] * frac / 100 and r["avail_gb"] >= need + res
        fo += ok and t
        fn += (not ok) and (not t)
    print(f"| {name} | {m[7:-3]} | {frac if frac < 1e8 else '-'} | {need} | {res} | {fo}/{P} | {fn}/{F} |")
