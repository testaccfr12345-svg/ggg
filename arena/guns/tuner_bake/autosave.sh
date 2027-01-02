#!/bin/bash
# Auto-save GunTuner values: while Play runs, bake live values into the repo scripts every 20 s.
# When Play stops (play -> edit), install the baked scripts into the place and save it, then commit + push.
cd /tmp/claude-0/s/616169558719/scratchpad/mcp
PLACE=/private/var/mobile/Containers/Data/Application/4DE5F5E4-C0A7-4E05-9ACD-5A0A0DCA2C6A/Documents/TheHit.rbxl
last=""
end=$((SECONDS+7000))
while [ $SECONDS -lt $end ]; do
  if [ -f autosave.pause ]; then sleep 5; continue; fi
  mode=$(timeout 25 env T=15 ./bee.sh session_info '{}' 2>/dev/null | grep -o '"mode": "[a-z]*"' | head -1 | cut -d'"' -f4)
  if [ "$mode" = "play" ]; then
    timeout 60 python3 bake_all.py >/dev/null 2>&1
    last=play
  elif [ "$mode" = "edit" ] && [ "$last" = "play" ]; then
    echo "$(date +%T) play stopped -> install + save"
    for f in UziClient AKClient PistolClient GunTuner; do timeout 60 python3 inst2.py LocalScript:SPS:$f=/home/user/ggg/arena/guns/$f.client.lua >/dev/null 2>&1; done
    timeout 60 python3 inst2.py ModuleScript:RS:GunConfig=/home/user/ggg/arena/guns/GunConfig.lua >/dev/null 2>&1
    timeout 90 env T=60 ./bee.sh save_place "{\"file\":\"$PLACE\",\"copy\":false}" | grep -o 'Saved to'
    (cd /home/user/ggg && if [ -n "$(git status --porcelain arena/guns)" ]; then git add arena/guns && git commit -qm "Auto-save tuned gun values

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_016cECwzAB2t9FNRT7y45JhN" && git push -q && echo "$(date +%T) committed"; fi)
    last=edit
  fi
  sleep 20
done
