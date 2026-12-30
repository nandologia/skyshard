D=[]
import sys,re
for l in sys.stdin:
    m=re.match(r"RESULT (\w+) (\w+) seed=(\d+) winner=(\w+) time=(\d+) lead=([-\d.]+)",l)
    if m: D.append((float(m[6])*(1 if m[1]<m[2] else -1),m[4]))
import collections
print("lead %+.2f"%(sum(d for d,_ in D)/len(D)),[round(d,1) for d,_ in D],dict(collections.Counter(w for _,w in D)))
