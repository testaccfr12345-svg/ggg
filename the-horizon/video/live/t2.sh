#!/bin/bash
# t2.sh n tag frames dur server client
cd /tmp/claude-0/s/616169558719/scratchpad/promo/sc/live/run; rm -f o_q$1$2/rec/*.png; TAG=$2 FR=$3 LIM=${LIM:-55} ./shot.sh $1 $4 test "$5" "$6" > l_$1$2.txt 2>&1
