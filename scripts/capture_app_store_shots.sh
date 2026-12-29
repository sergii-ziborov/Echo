#!/bin/bash
# Records the live SpriteKit scene on the selected simulator. The pilot only
# supplies input to the production fixed-step world, and never persists scores.
set -euo pipefail
cd "$(dirname "$0")/.."
phone="${IOS_SIM_ID:?Specify an available iOS Simulator UUID}"
app="${ECHO_DEBUG_APP:-$PWD/build/DD/Build/Products/Debug-iphonesimulator/Echo.app}"
id=com.sergiiziborov.Echo
out="${CAPTURE_DIRECTORY:-docs/santa}"
mkdir -p "$out/screens" "$out/flights" "$out/frames" build/recordings
xcrun simctl bootstatus "$phone" -b >/dev/null
xcrun simctl install "$phone" "$app"
launch() { xcrun simctl launch --terminate-running-process "$phone" "$id" "$@" >/dev/null; }
shot() {
  local file="$1"
  shift
  launch "$@"
  sleep "${CAPTURE_DELAY:-10}"
  xcrun simctl io "$phone" screenshot --type=jpeg "$file"
}
movie() {
  local tag="$1" length="$2"
  shift 2
  local raw="build/recordings/$tag${TAKE_SUFFIX:-}.mov"
  xcrun simctl io "$phone" recordVideo --force --codec=h264 "$raw" >"build/recordings/$tag.log" 2>&1 &
  rec=$!
  sleep 1
  launch "$@" -flightTrace
  sleep "$length"
  kill -INT "$rec"
  wait "$rec" || true
  ffmpeg -y -loglevel error -i "$raw" -filter:v "fps=30,scale=720:-2" -c:v libx264 -preset veryfast -threads 3 -crf 19 -movflags +faststart "$out/flights/$tag.mp4"
}
case "${1:-all}" in
  stills|all)
    shot "$out/screens/home.jpg"
    shot "$out/screens/atlas.jpg" -atlas 1
    shot "$out/screens/home-ru.jpg" -AppleLanguages '(ru)' -AppleLocale ru_RU
    shot "$out/screens/atlas-ru.jpg" -atlas 1 -AppleLanguages '(ru)' -AppleLocale ru_RU
    shot "$out/screens/rov-before.jpg" -santa rov -freeze 0
    shot "$out/screens/rov.jpg" -santa rov -freeze 350
    shot "$out/screens/nyc.jpg" -santa nyc -freeze 650
    shot "$out/screens/ven.jpg" -santa ven -freeze 354
    shot "$out/screens/jet.jpg" -santa yqb -freeze 657
    shot "$out/screens/nyc-five.jpg" -santa nyc -freeze 1306
  ;;
esac
case "${1:-all}" in
  movies|all)
    movie rov 32 -santa rov -fly
    movie nyc 44 -santa nyc -fly -via
    movie rewind 34 -santa rov -fly -mistake
    movie intercept 38 -santa yqb -fly
    movie geometry 25 -santa rov -fly -colliders
  ;;
esac
case "${1:-all}" in
  sheet|all)
    data=$(xcrun simctl get_app_container "$phone" "$id" data)
    mkdir -p "$out/before"
    for phase in before frames; do
      stamp=$(mktemp)
      if [[ "$phase" == before ]]; then
        last="$data/Documents/before-saf.jpg"
        launch -santa rov -citySheet -beforeSheet
      else
        last="$data/Documents/30-saf.jpg"
        launch -santa rov -citySheet
      fi
      for ((attempt=0; attempt<240; attempt++)); do
        if [[ "$last" -nt "$stamp" ]]; then break; fi
        sleep 1
      done
      python3 - "$phase" "$data/Documents" "$out" "$stamp" <<'PYTHON'
import json, pathlib, shutil, sys
phase, source, out, stamp = sys.argv[1:]
for n, (code, *_) in enumerate(json.load(open("docs/cities/catalog-v3.json")), 1):
    filename = f"{n:02}-{code}.jpg"
    before = phase == "before"
    path = pathlib.Path(source) / (f"before-{code}.jpg" if before else filename)
    if path.stat().st_mtime_ns <= pathlib.Path(stamp).stat().st_mtime_ns:
        raise SystemExit(f"Stale frame {path}")
    shutil.copyfile(path, pathlib.Path(out) / phase / (f"{code}.jpg" if before else filename))
pathlib.Path(stamp).unlink()
PYTHON
    done
    ffmpeg -y -loglevel error -pattern_type glob -i "$out/frames/*.jpg" -vf 'scale=320:-2,tile=6x5:padding=6:margin=6:color=0x132f48' -frames:v 1 -q:v 2 "$out/contact.jpg"
  ;;
esac
