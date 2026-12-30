#!/usr/bin/env bash
# Win table from full AI matches, both sides of the map. usage: tools/matches.sh SEED...
cd "$(dirname "$0")/.."
for s in "$@"; do for p in "concord brood" "brood concord" "brood choir" "choir brood" "choir concord" "concord choir"; do echo "58 -s scripts/tests/match.gd -- $p $s ${MIN:-9}"; done; done | xargs -P ${P:-7} -L 1 tools/gd.sh | grep RESULT | python3 -c "
import sys,re,collections
w=collections.defaultdict(collections.Counter);T=[];D=collections.defaultdict(list)
for l in sys.stdin:
    m=re.match(r'RESULT (\w+) (\w+) seed=\d+ winner=(\w+) time=(\d+) lead=([-\d.]+)',l); w[' v '.join(sorted(m.group(1,2)))][m.group(3)]+=1; T.append(int(m.group(4))); D[' v '.join(sorted(m.group(1,2)))].append(float(m.group(5))*(1 if m.group(1)<m.group(2) else -1))
for k,v in sorted(w.items()): print(f'{k:20}',dict(v),' lead %+.2f'%(sum(D[k])/len(D[k])))
print('match minutes: %.0f to %.0f, average %.0f'%(min(T)/60,max(T)/60,sum(T)/len(T)/60))"
