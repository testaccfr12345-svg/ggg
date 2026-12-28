#!/bin/bash
# setup.sh [folder] : makes the voice studio on a Linux machine (x86-64, no GPU). Default folder ~/voice_studio.
# Downloads about 3 GB, needs about 7 GB of disk. Start it again when it stopped: finished steps are skipped.
# Only that folder is written to. Nothing is sent anywhere, only downloads (huggingface.co, github.com, pypi.org, pytorch.org, crates.io, apt).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(mkdir -p "${1:-${VOICE_ROOT:-$HOME/voice_studio}}" && cd "${1:-${VOICE_ROOT:-$HOME/voice_studio}}" && pwd)
JOBS=${JOBS:-2}
mkdir -p "$ROOT"/{models,src,logs,cache}
export UV_CACHE_DIR=${UV_CACHE_DIR:-$ROOT/cache/uv} PIP_CACHE_DIR=${PIP_CACHE_DIR:-$ROOT/cache/pip} HF_HUB_DISABLE_TELEMETRY=1
say() { echo "[$(date -u +%H:%M:%S)] $*"; }

# ---- 0 the machine
miss=""
for t in git cmake g++ cargo ffmpeg curl python3; do command -v $t >/dev/null || miss="$miss $t"; done
[ -n "$miss" ] && { echo "Please install first:$miss"; exit 1; }
has=$(ffmpeg -hide_banner -filters 2>/dev/null; ffmpeg -hide_banner -encoders 2>/dev/null)
for f in rubberband libvorbis; do
  case "$has" in *"$f"*) ;; *) echo "This ffmpeg has no $f"; exit 1 ;; esac
done

# ---- 1 Python
if [ ! -f "$ROOT/venv/.ready" ]; then
  say "Python packages"
  if command -v uv >/dev/null; then
    [ -d "$ROOT/venv" ] || uv venv -q --python python3 "$ROOT/venv"
    I="uv pip install -q --python $ROOT/venv/bin/python"
  else
    [ -d "$ROOT/venv" ] || python3 -m venv "$ROOT/venv"
    I="$ROOT/venv/bin/python -m pip install -q"
  fi
  $I --index-url https://download.pytorch.org/whl/cpu torch==2.16.0 torchaudio==2.11.1
  $I -r "$HERE/requirements.txt"
  $I --no-deps speechbrain==1.1.2 HyperPyYAML==1.2.3 ruamel.yaml==0.19.1
  touch "$ROOT/venv/.ready"
fi

# ---- 2 models, with a checksum
grep -v '^#' "$HERE/models.txt" | while IFS='|' read -r f url size sha; do
  f=$ROOT/models/$(echo $f); url=$(echo $url); size=$(echo $size); sha=$(echo $sha)
  [ -f "$f" ] && [ "$(stat -c %s "$f")" = "$size" ] && [ -f "$f.ok" ] && continue
  mkdir -p "$(dirname "$f")"
  for i in 1 2 3 4 5 6 7 8 9 10; do
    [ -f "$f" ] && [ "$(stat -c %s "$f")" = "$size" ] && break
    say "download $(basename "$f")"
    curl -sS -L -C - --retry 3 --connect-timeout 20 --speed-limit 2000 --speed-time 20 -o "$f" "$url" || sleep 2
  done
  [ "$(sha256sum "$f" | cut -d' ' -f1)" = "$sha" ] || { echo "$f is damaged, delete it and start again"; exit 1; }
  touch "$f.ok"
done

# ---- 3 sources at a fixed commit
get() { # folder address commit
  [ -d "$ROOT/src/$1/.git" ] || { say "source $1"; git init -q "$ROOT/src/$1"; git -C "$ROOT/src/$1" remote add origin "$2"; }
  git -C "$ROOT/src/$1" rev-parse -q --verify HEAD >/dev/null || { git -C "$ROOT/src/$1" fetch -q --depth 1 origin "$3"; git -C "$ROOT/src/$1" checkout -q FETCH_HEAD; }
}
get zac-1 https://github.com/Zyphra/ZAC-1 1e3f95af35c3d1f41a56b54cbefbeec10551063f
get speechmos https://github.com/tarepan/SpeechMOS ed25eacbfa42b99156c36ebec67a733b5dbb9b79
get zonos3-mini https://github.com/Zyphra/ZONOS3-Mini 9d9dfaae33f8b8303f22966e7b047fb976f261b2
Z=$ROOT/src/zonos3-mini
[ -f "$Z/third_party/zyphra-textnorm/Cargo.toml" ] && [ -f "$Z/servers/ggml/ggml/CMakeLists.txt" ] || {
  say "source of ggml and the text normaliser"
  git -C "$Z" submodule update -q --init --depth 1 servers/ggml/ggml third_party/zyphra-textnorm; }
grep -q ZONOS3_RETURN_CODES "$Z/servers/ggml/src/server/generate.cpp" || git -C "$Z" apply "$HERE/engine.patch"

[ "${STOP_AFTER:-}" = sources ] && { say "stopped before the build, as asked"; exit 0; }

# ---- 4 the speech server
if [ ! -x "$Z/servers/ggml/build/zonos3-server" ] || [ ! -f "$Z/servers/ggml/build/.ready" ]; then
  B=()
  if [ ! -d "$ROOT/src/openblas/usr" ]; then
    mkdir -p "$ROOT/src/openblas/deb"
    (cd "$ROOT/src/openblas/deb" && apt-get download libopenblas0-pthread libopenblas-pthread-dev >/dev/null 2>&1 && for d in *.deb; do dpkg -x "$d" ..; done) \
      || say "no OpenBLAS package, the server gets slower"
  fi
  L=$ROOT/src/openblas/usr/lib/x86_64-linux-gnu/openblas-pthread
  [ -e "$L/libopenblas.so" ] && B=(-DGGML_BLAS=ON -DGGML_BLAS_VENDOR=OpenBLAS "-DBLAS_LIBRARIES=$L/libopenblas.so"
    "-DBLAS_INCLUDE_DIRS=$ROOT/src/openblas/usr/include/x86_64-linux-gnu/openblas-pthread" "-DCMAKE_BUILD_RPATH=$L")
  say "building the speech server (10 to 20 minutes, log: $ROOT/logs/build.log)"
  # the full release profile of the Rust part takes for ever, a light one is as good here
  export CARGO_BUILD_JOBS=$JOBS CARGO_PROFILE_RELEASE_LTO=off CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16 CARGO_PROFILE_RELEASE_OPT_LEVEL=1
  G=(); command -v ninja >/dev/null && G=(-G Ninja)
  (cd "$Z/servers/ggml" && nice cmake -B build "${G[@]}" -DCMAKE_BUILD_TYPE=Release "${B[@]}" && nice cmake --build build -j "$JOBS" --target zonos3-server) \
    > "$ROOT/logs/build.log" 2>&1 || { tail -20 "$ROOT/logs/build.log"; exit 1; }
  touch "$Z/servers/ggml/build/.ready"
fi

# ---- 5 does it speak?
say "test: one line"
echo '[{"id": "TEST_1", "who": "YOU", "text": "You see it before. Who is next.", "mood": "quiet"}]' > "$ROOT/test.json"
VOICE_ROOT=$ROOT python3 "$HERE/say.py" "$ROOT/test.json" "$ROOT/test" --redo --threads "$JOBS"
say "ready. Folder: $ROOT   (other tools find it by themselves if it is ~/voice_studio, else set VOICE_ROOT)"
