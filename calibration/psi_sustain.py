import sys,time,threading
gb=float(sys.argv[1])
def psi():
    d={}
    for l in open('/proc/pressure/memory'):
        k,*r=l.split(); d[k]={a.split('=')[0]:float(a.split('=')[1]) for a in r}
    return d
stop=threading.Event()
def hold():
    b=bytearray(int(gb*2**30))
    while not stop.is_set():
        for i in range(0,len(b),4096): b[i]=1
threading.Thread(target=hold,daemon=True).start()
s=[];f=[]
for t in range(50):
    time.sleep(1); q=psi()
    if t>=25: s.append(q['some']['avg10']); f.append(q['full']['avg10'])
print(f"sustained hold={gb}GB some10_mean={sum(s)/len(s):.2f} some10_max={max(s):.2f} full10_mean={sum(f)/len(f):.2f}",flush=True)
