#!/bin/bash
echo 0 > /proc/sys/kernel/sched_autogroup_enabled 2>/dev/null || true   # without this "nice" does nothing between our jobs
# setup_machine.sh b|c|d [step]: makes another computer ready to build, play and photograph the game (about 15 minutes, most of it the engine).
# Needs: this repo at /home/user/ggg, read access to the private repo testaccfr12345-svg/roblox-test (add_repo), cargo, python3.13, ffmpeg.
# Every step can be run again. Without a step: all of them, the engine build goes on in the background (log: $Z/setup_engine.log).
M=$1; STEP=$2
Z=/tmp/claude-0/s/397983799441/scratchpad   # the same folder as on the first computer, so that every path in the notes is right
C=/home/user/ggg/arena/ch1
[ -s /swap1 ] || (fallocate -l 6G /swap1 && chmod 600 /swap1 && mkswap /swap1 && swapon /swap1) >/dev/null 2>&1 || true   # no more jobs killed for memory
mkdir -p $Z/rig/home $Z/store $Z/runs $Z/slots $Z/show; echo -n "$M" > $Z/machine.txt
do_work() { # work files of the older sessions + state of today
  P=/home/user/roblox-test
  [ -d $P/.git ] || git clone -q --depth 1 https://github.com/testaccfr12345-svg/roblox-test $P
  git -C $P pull -q --no-rebase
  [ -f $Z/hit/m1/PLAN.md ] || (mkdir -p $Z/hit && unzip -oq $P/thehit_work/thehit_work.zip -d $Z/hit && grep -rlIZ "/tmp/claude-0/s/616169558719/scratchpad" $Z/hit | xargs -0 sed -i "s#/tmp/claude-0/s/616169558719/scratchpad#$Z/hit#g")
  unzip -oq $P/thehit_work/ch1_state.zip -d $Z; echo "work files ok"
}
do_tools() { # luau and blender
  mkdir -p $Z/luau $Z/bl; cd $Z/luau
  [ -x luau ] || { curl -sSL -o l.zip https://github.com/luau-lang/luau/releases/download/0.730/luau-ubuntu.zip && unzip -oq l.zip; }
  [ -x luau-lsp ] || { curl -sSL -o s.zip https://github.com/JohnnyMorganz/luau-lsp/releases/download/1.70.0/luau-lsp-linux-x86_64.zip && unzip -oq s.zip; }
  [ -s globalTypes.d.luau ] || curl -sSL -o globalTypes.d.luau https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
  [ -d $Z/bl/venv ] || { python3.13 -m venv $Z/bl/venv && $Z/bl/venv/bin/pip -q install bpy==5.3.1 numpy pillow; }
  echo "luau and blender ok"
}
do_engine() { # Rustudio, headless
  R=/home/user/rustudio-org/rustudio
  apt-get install -y libasound2-dev libudev-dev mesa-vulkan-drivers libvulkan1 >/dev/null 2>&1 || { apt-get update >/dev/null 2>&1; apt-get install -y libasound2-dev libudev-dev mesa-vulkan-drivers libvulkan1 >/dev/null 2>&1; }
  [ -d $R/.git ] || { mkdir -p /home/user/rustudio-org && GIT_LFS_SKIP_SMUDGE=1 git clone -q --depth 1 https://github.com/rustudio-org/rustudio $R; }
  cd $R && [ -x target/agent/rustudio ] || cargo build --profile agent -p rustudio 2>&1 | tail -3
  HOME=$Z/rig/home RUSTUDIO_NO_UPDATE_CHECK=1 RUSTUDIO_NO_DIALOG=1 $R/target/agent/rustudio --install-studio-content 2>&1 | tail -1
  echo "engine ok"
}
do_store() { cd $C && python3 tools/assets.py fill 2>&1 | tail -3; python3 tools/assets.py check | tail -3; echo "store ok"; }
if [ -n "$STEP" ]; then do_$STEP; exit; fi
do_work; do_tools
nohup bash $0 $M engine > $Z/setup_engine.log 2>&1 &
do_store
echo "Everything but the engine is ready. Wait until $Z/setup_engine.log says 'engine ok', then: python3 $C/tools/build.py $Z/show/m1.rbxl --map Map_M1"
