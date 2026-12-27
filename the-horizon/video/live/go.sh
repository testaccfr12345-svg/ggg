#!/bin/bash
# go.sh <name> <WxH> <scale> <shots> [more args]
cd /tmp/claude-0/s/616169558719/scratchpad/promo/sc/live/run; n=$1; w=$2; d=$3; s=$4; shift 4; mkdir -p o_$n/rec; rm -f o_$n/rec/*.png
export RUSTUDIO_CACHE_DIR=/tmp/claude-0/s/616169558719/scratchpad/promo/sc/live/cache RUSTUDIO_OFFLINE=1 RUSTUDIO_NO_UPDATE_CHECK=1 RUSTUDIO_NO_DIALOG=1 RUSTUDIO_DETERMINISTIC=1 RUSTUDIO_PERF_QUALITY=manual RUSTUDIO_HEADLESS_HZ=2000 RUSTUDIO_STUDIO_DOWNLOAD_DIR=/tmp/claude-0/s/616169558719/scratchpad/studio HOME=/tmp/claude-0/s/616169558719/scratchpad/promo/sc/live/home
mkdir -p $HOME; export RUSTUDIO_DRAW=${DRAW:-9998-9999} RUSTUDIO_REC=$PWD/o_$n/rec
/home/user/rs2/target/agent/rustudio ${PLACE:-../island.rbxl} --headless --play-only --from-play --fixed-dt ${DT:-1/30} --window $w --device-scale $d --shots $s --screenshot o_$n/f.png --log o_$n/log.txt --result o_$n/r.json "$@" > o_$n/out.txt 2>&1
echo "exit $? ${SECONDS}s"; tail -2 o_$n/out.txt
