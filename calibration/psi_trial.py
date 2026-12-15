import sys,time,threading
base=float(sys.argv[1]); work=float(sys.argv[2])
def psi():
    d={}
    for l in open('/proc/pressure/memory'):
        k,*r=l.split(); d[k]={a.split('=')[0]:float(a.split('=')[1]) for a in r}
    return d
def avail():
    for l in open('/proc/meminfo'):
        if l.startswith('MemAvailable'): return int(l.split()[1])/1048576
def hold(gb,stop):
    b=bytearray(int(gb*2**30)); 
    while not stop.is_set():
        for i in range(0,len(b),4096): b[i]=1
        time.sleep(0.5)
stop=threading.Event()
if base>0: threading.Thread(target=hold,args=(base,stop),daemon=True).start()
time.sleep(18)
p=psi(); a=avail()
print(f"pre base={base} avail={a:.2f} some10={p['some']['avg10']} full10={p['full']['avg10']}",flush=True)
t0=p['some']['total']; f0=p['full']['total']
threading.Thread(target=hold,args=(work,stop),daemon=True).start()
mx_s=mx_f=0
for _ in range(20):
    time.sleep(1); q=psi(); mx_s=max(mx_s,q['some']['avg10']); mx_f=max(mx_f,q['full']['avg10'])
q=psi()
print(f"post base={base} work={work} some_stall_s={(q['some']['total']-t0)/1e6:.2f} full_stall_s={(q['full']['total']-f0)/1e6:.2f} max_some10={mx_s} max_full10={mx_f} avail_end={avail():.2f}",flush=True)
stop.set()
