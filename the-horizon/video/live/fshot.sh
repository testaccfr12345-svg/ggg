#!/bin/bash
# fshot.sh <n> <tag> <frames|all> <dur> <server prefix> <client prefix> [args...]
cd /tmp/claude-0/s/616169558719/scratchpad/promo/sc/live/run; n=$1; g=$2; fr=$3; d=$4; sp=$5; cp=$6; shift 6; N=f$n$g; rm -f o_$N/rec/*.png
(echo "local SHOT=$n $sp"; cat lib_s.luau s_kit.luau s_base2.luau sf.luau; [ -f sx_$n.luau ] && cat sx_$n.luau) > $N.s.luau; (echo "local SHOT=$n $cp"; cat lib_c.luau lib_a.luau cf.luau; [ -f cx_$n.luau ] && cat cx_$n.luau) > $N.c.luau
eval $(python3 - $d $fr ${START:-6} <<'P'
import sys
d=float(sys.argv[1]);st=float(sys.argv[3]);t0=round((st+3.1)*30)/30;w=[f'{t0-4.1+x*.4:.2f}-{t0-4.1+x*.4+.02:.2f}' for x in range(10)]
n=round(d*30)
if sys.argv[2]!='all': w+=[f'{t0+i/30-.005:.3f}-{t0+i/30+.02:.3f}' for i in map(int,sys.argv[2].split('_'))]
else: w.append(f'{t0-.01:.3f}-{t0+d+.05:.3f}')
print(f'export DRAW={",".join(w)}; E={t0+d+.1:.2f}; K={int((t0-.02)*10000)}')
P
)
[ $fr = all ] && SZ="540x960 2" || SZ="540x960 1"
PLACE=../vid.rbxl timeout ${LIM:-55} ./go.sh $N $SZ $E --luau server s_boot.luau@0.2 --luau client c_boot.luau@0.3 --luau server $N.s.luau@2.4 --luau client $N.c.luau@3.1 "$@" > l_$N.txt 2>&1
(grep -E "exit|Killed" l_$N.txt; grep -hE "SRV ERR|CL (ERR|deck)|--luau" o_$N/log.txt o_$N/out.txt | sed 's/  —.*//' | cut -c1-200 | sort -u | head -4) | paste -sd' '
[ -z "$KEEP" ] && for f in o_$N/rec/*.png; do b=$(basename $f .png); [ $((10#$b)) -lt $K ] && rm -f $f; done; ls o_$N/rec | wc -l
