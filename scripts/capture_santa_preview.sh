#!/bin/bash
# The checked edit points refer to our December 28, 2026 simulator takes.
# Set the times to the first visible, stable game frame when using new takes.
set -euo pipefail
cd "$(dirname "$0")/.."
rov="${ROV_TAKE:-build/recordings/rov${TAKE_SUFFIX:-}.mov}"
nyc="${NYC_TAKE:-build/recordings/nyc${TAKE_SUFFIX:-}.mov}"
ffmpeg -v error -y -nostdin -threads 2 -ss "${ROV_START:-8.15}" -t 7.4 -i "$rov" \
 -threads 2 -ss "${NYC_STAR:-15.4}" -t 5.8 -i "$nyc" \
 -threads 2 -ss "${NYC_FIVE:-24.3}" -t 8.3 -i "$nyc" \
 -i Echo/Christmas/Sound/Solstice.m4a \
 -filter_complex_threads 2 -filter_complex \
 '[0:v]fps=30,setpts=PTS-STARTPTS[a];[1:v]fps=30,setpts=PTS-STARTPTS[b];[2:v]fps=30,setpts=PTS-STARTPTS[c];[a][b][c]concat=n=3:v=1:a=0,scale=886:1920,setsar=1,format=yuv420p[v];[3:a]atrim=duration=21.5,afade=t=in:d=0.25,afade=t=out:st=20.1:d=1.4,volume=0.78[m]' \
 -map '[v]' -map '[m]' -c:v libx264 -profile:v high -level:v 4.1 -threads 4 -preset veryfast -b:v 10500k -maxrate 12M -bufsize 20M -r 30 \
 -c:a aac -ar 48000 -ac 2 -b:a 256k -movflags +faststart docs/santa/AppPreview.mp4
