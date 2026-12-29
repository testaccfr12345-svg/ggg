cd /tmp/claude-0/s/616169558719/scratchpad/lob; L=/tmp/claude-0/s/616169558719/scratchpad/promo/sc/live
export RUSTUDIO_NO_UPDATE_CHECK=1 RUSTUDIO_NO_DIALOG=1 RUSTUDIO_CACHE_DIR=$L/cache RUSTUDIO_STUDIO_DOWNLOAD_DIR=/tmp/claude-0/s/616169558719/scratchpad/studio HOME=$L/home RUSTUDIO_FORCE_QUALITY=21
timeout 400 /home/user/rs2/target/agent/rustudio TheHorizonLobby.rbxl --headless --play-only --from-play --no-core-ui --window 1280x720 --device-scale 1.5 --screenshot ${O:-t}.png --shots $SH $CK --log log2.txt --result r.json $X > out2.txt 2>&1; echo CAPDONE >> out2.txt
