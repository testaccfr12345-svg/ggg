#!/bin/bash
cd /tmp/claude-0/s/616169558719/scratchpad/promo/sc/live/run
L(){ seq -s_ 0 $1; }
export LIM=110; B="local HOUR=15.5 local BASE=true local SHIP={118,62,200}"; Z="local TF={0,0,0}"; K="local TF={46,-10,45}"
CK=""; for t in 7.0 7.55 8.1 8.65 9.2 9.75 10.3; do CK="$CK --click 270,480@$t"; done
a(){ START=5.35 ./fshot.sh 1 p $(L 36) 1.25 "" "local ST=5.35 local TF={4,-20,125}"
 ./t2.sh 3 p $(L 42) 1.45 "local HOUR=9.5" "$Z"
 ./t2.sh 5 p $(L 30) 1.05 "local HOUR=9.5" "$Z"
 ./fshot.sh 7 p $(L 24) 0.85 "" "$Z"
 ./t2.sh 9 p $(L 63) 2.15 "local HOUR=9.5" "local TF={0,-16,180}"
 ./fshot.sh 105 p $(L 16) 0.6 "" ""
 ./t2.sh 12 p $(L 78) 2.65 "$B" "$K"
 ./t2.sh 14 p $(L 42) 1.45 "$B" "$K"
 ./t2.sh 16 p $(L 30) 1.05 "local HOUR=15.5" "$Z"; }
b(){ ./t2.sh 2 p $(L 30) 1.05 "local HOUR=9.5" "local TF={0,-46,180}"
 ./fshot.sh 4 p $(L 42) 1.45 "" "$Z"
 ./fshot.sh 6 p $(L 42) 1.45 "" "$Z" $CK
 ./fshot.sh 8 p $(L 39) 1.35 "" "$Z"
 ./fshot.sh 10 p $(L 20) 0.7 "" "" --key tab@7.0 --click 246,237@8.3 --click 307,446@9.4
 ./fshot.sh 11 p $(L 27) 0.95 "" "$K"
 ./fshot.sh 13 p $(L 48) 1.65 "" "$Z"
 ./fshot.sh 15 p $(L 42) 1.45 "" "$K"
 ./t2.sh 17 p $(L 72) 2.45 "local HOUR=15.5 local SHIP={34,2,75}" "$Z"; }
a > pa.txt 2>&1 & b > pb.txt 2>&1 & wait; echo done > pdone.txt
