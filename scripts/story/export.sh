#!/bin/bash
# Create an offline film with switchable game audio and two subtitled preview copies.
set -euo pipefail
cd "$(dirname "$0")/../.."
dst=Echo/Christmas/Story
mkdir -p "$dst" build/story docs/santa/story
audio() {
  for kind in music effects; do
    python3 scripts/story/mix.py --stem "$kind"
    ffmpeg -v error -y -i "build/story/minute-$kind.wav" -c:a aac -b:a 160k -movflags +faststart "$dst/minute-$kind.m4a"
  done
  python3 scripts/story/mix.py
}
film() {
  swiftc scripts/story/finish.swift -o build/story/finish
  for src in tilly:0029:TillyPortrait watch:0048:MinuteDial flight:0043:EchoSleigh; do
    IFS=: read -r shot num artwork <<<"$src"
    cp "build/story/$shot/frame-$num.png" "$dst/$artwork.png"
  done
  ffmpeg -v error -y -i "$dst/TillyPortrait.png" -vf 'scale=288:512' -frames:v 1 -q:v 2 EchoWatch/TillyWrist.jpg
  for language in clean ru en; do
    if [[ "$language" == clean ]]; then
      args=(-an)
      file="$dst/Minute.mp4"
    else
      args=(-i build/story/mix.wav -c:a aac -b:a 192k)
      file="docs/santa/story/Minute-$language.mp4"
    fi
    build/story/finish "$language" | ffmpeg -v error -y -f rawvideo -pixel_format rgba -video_size 540x960 -framerate 12 -i pipe:0 \
      "${args[@]}" -c:v libx264 -threads 4 -profile:v high -r 24 -pix_fmt yuv420p -crf 16 -preset fast -movflags +faststart "$file"
    ffprobe -v error -show_entries format=duration,size:stream=codec_name,width,height -of compact "$file"
  done
}
if [[ "${1:-all}" != film ]]; then audio; fi
if [[ "${1:-all}" != audio ]]; then film; fi
