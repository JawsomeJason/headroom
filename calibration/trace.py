"""Sample per-worker memory. A worker is a `claude` process plus its descendants.
Usage: trace.py SECONDS INTERVAL > trace.csv   (needs ./footprint-tree)"""
import collections, re, subprocess, sys, time
dur, step = int(sys.argv[1]), int(sys.argv[2])
print("t,claude_pid,procs,footprint_gb,rss_gb")
t0 = time.time()
while time.time() - t0 < dur:
    rows = [l.split(None, 4) for l in subprocess.check_output(["./footprint-tree"], text=True).splitlines()]
    kids = collections.defaultdict(list)
    info = {}
    for pid, ppid, fp, rss, name in rows:
        pid, ppid = int(pid), int(ppid)
        kids[ppid].append(pid)
        info[pid] = (int(fp), int(rss), name)
    for pid, (fp, rss, name) in info.items():
        if not re.fullmatch(r"\d+\.\d+\.\d+", name):  # Claude Code's proc_name is its version
            continue
        stack, tot_fp, tot_rss, n = [pid], 0, 0, 0
        while stack:
            p = stack.pop(); stack += kids[p]
            tot_fp += info[p][0]; tot_rss += info[p][1]; n += 1
        print(f"{int(time.time()-t0)},{pid},{n},{tot_fp/2**30:.2f},{tot_rss/2**30:.2f}", flush=True)
    time.sleep(step)
