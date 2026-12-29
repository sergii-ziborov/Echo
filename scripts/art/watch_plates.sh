#!/bin/bash
# Export one static background per city with the game's iOS renderer.
set -euo pipefail
cd "$(dirname "$0")/../.."
phone="${IOS_SIM_ID:?Specify an iOS Simulator with a current Echo Debug app installed}"
app="com.sergiiziborov.Echo"
folder="EchoWatch/Towns"
mkdir -p "$folder"
data=$(xcrun simctl get_app_container "$phone" "$app" data)
stamp=$(mktemp)
xcrun simctl launch --terminate-running-process "$phone" "$app" -santa rov -watchPlates
for ((i=0; i<180; i++)); do
    if [[ "$data/Documents/town-saf.jpg" -nt "$stamp" ]]; then break; fi
    sleep 1
done
python3 - "$data/Documents" "$folder" "$stamp" <<'PY'
from pathlib import Path
import json, sys, shutil
src, output, stamp = map(Path, sys.argv[1:])
photos = [src / f"town-{code}.jpg" for code, *_ in json.load(open("docs/cities/catalog-v3.json"))]
assert len(photos) == 30 and all(p.is_file() and p.stat().st_mtime_ns > stamp.stat().st_mtime_ns for p in photos)
for photo in photos:
    shutil.copyfile(photo, output / photo.name)
stamp.unlink()
print("Exported", len(photos), "watchOS backgrounds")
PY
