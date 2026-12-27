#!/bin/bash
# shot.sh <n> <dur> <test|final> [server prefix] [client prefix]
cd /tmp/claude-0/s/616169558719/scratchpad/promo/sc/live/run; n=$1; d=$2; m=$3
(echo "$4"; cat lib_s.luau s_kit.luau s_base2.luau s_cine.luau) > q$n$TAG.s.luau; (echo "local SHOT=$n $5"; cat lib_c.luau lib_a.luau cine.luau) > q$n$TAG.c.luau
eval $(python3 - $d $m $FR <<'P'
import sys
d=float(sys.argv[1]);t0=9.1;w=[f'{x/10:.1f}-{x/10+.02:.2f}' for x in range(50,90,4)]
n=round(d*30)
if sys.argv[2]=='test': w+=[f'{t0+i/30-.005:.3f}-{t0+i/30+.02:.3f}' for i in (range(0,n,max(1,n//8)) if not len(sys.argv)>3 else map(int,sys.argv[3].split("_")))]
else: w.append(f'{t0-.01:.3f}-{t0+d+.05:.3f}')
print(f'export DRAW={",".join(w)}; E={t0+d+.1:.2f}')
P
)
[ $m = test ] && SZ="540x960 1" || SZ="540x960 2"
PLACE=../vid.rbxl timeout ${LIM:-600} ./go.sh q$n$TAG $SZ $E --luau server s_boot.luau@0.2 --luau client c_boot.luau@0.3 --luau server q$n$TAG.s.luau@2.4 --luau client q$n$TAG.c.luau@3.1
grep -E "SRV (ERR|ship)|CL (ERR|raft)|--luau" o_q$n$TAG/log.txt o_q$n$TAG/out.txt | sed 's/  —.*//' | cut -c1-220 | sort -u | head -5
rm -f $(ls o_q$n$TAG/rec/*.png | awk -F/ '{n=$NF; sub(".png","",n); if (n+0<90900) print $0}')
