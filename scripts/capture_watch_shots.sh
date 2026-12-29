#!/usr/bin/env bash
# Real watchOS Simulator frames. No compositing, progress writes or remote input.
set -euo pipefail
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app/Contents/Developer ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
cd "$(dirname "$0")/.."
device="${WATCH_SIM_ID:-$(xcrun simctl list devices available -j | python3 -c 'import json,sys; rows=[d for k,v in json.load(sys.stdin)["devices"].items() if "watchOS" in k for d in v]; print(next((d["udid"] for d in rows if d["state"]=="Booted"),rows[0]["udid"] if rows else ""))')}"
: "${device:?Please provide a watchOS Simulator in WATCH_SIM_ID}"
out="${WATCH_OUTPUT:-docs/santa/captures/watch}"
derived="${WATCH_DD:-build/WatchDD}"
bundle="com.sergiiziborov.Echo.watchkitapp"
mkdir -p "$out" "$derived"
if [[ "${WATCH_SKIP_BUILD:-0}" != 1 ]]; then
  xcodebuild build -project Echo.xcodeproj -scheme EchoWatch -configuration Debug \
    -destination "platform=watchOS Simulator,id=$device" -derivedDataPath "$derived" -jobs 3 ONLY_ACTIVE_ARCH=YES \
    >"$derived/capture-build.log" 2>&1 || { tail -40 "$derived/capture-build.log"; exit 1; }
fi
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$derived/Build/Products/Debug-watchsimulator/EchoWatch.app"
container="$(xcrun simctl get_app_container "$device" "$bundle" data)"
capture() {
  local language="$1" scene="$2" name="$3"
  shift 3
  local marker="$container/Documents/watch-capture-$scene"
  if [[ -f "$marker" ]]; then unlink "$marker"; fi
  xcrun simctl launch --terminate-running-process "$device" "$bundle" -AppleLanguages "($language)" \
     -AppleLocale "${language}_$( [[ "$language" == ru ]] && echo RU || echo US )" -wrist-capture "$@"
  for ((i=0; i<120; i++)); do
    if [[ -f "$marker" ]]; then
      sleep 1.5
      xcrun simctl io "$device" screenshot "$out/$name-$language.png"
      return
    fi
    sleep 0.5
  done
  echo "Timed out waiting for $scene in watchOS Simulator" >&2
  exit 1
}
for language in ${WATCH_LANGUAGES:-en ru}; do
  capture "$language" home home
  capture "$language" album album -wrist-maps
  capture "$language" settings settings -wrist-settings
  capture "$language" flight rov -wrist-map 1 -wrist-autopilot -wrist-stop 340
  capture "$language" flight nyc -wrist-map 29 -wrist-autopilot -wrist-stop 550
done
if [[ "${WATCH_VIDEO:-0}" == 1 ]]; then
  xcrun simctl launch --terminate-running-process "$device" "$bundle" -AppleLanguages '(en)' \
     -AppleLocale en_US -wrist-map 1 -wrist-autopilot
  xcrun simctl io "$device" recordVideo --codec=h264 --force "$out/rov-watch.mp4" >"$derived/video.log" 2>&1 &
  recorder=$!
  trap 'kill -INT "$recorder" 2>/dev/null || true' EXIT
  for ((i=0; i<60; i++)); do
    if grep -q 'Recording started' "$derived/video.log"; then break; fi
    sleep 0.5
  done
  grep -q 'Recording started' "$derived/video.log" || { cat "$derived/video.log"; exit 1; }
  sleep 13
  kill -INT "$recorder"
  wait "$recorder"
  trap - EXIT
fi
xcrun simctl terminate "$device" "$bundle" || true
