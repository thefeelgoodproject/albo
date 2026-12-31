#!/usr/bin/env bash
# Saves one video as a small H.264 MP4 that plays inline in a chat.
# Usage: bash inline-video.sh <url> <output.mp4>
# Supply a direct media URL. Public post pages are for attribution only.
set -euo pipefail
url=$1
out=$2
case "$url" in https://*) ;; *) echo "Only https links" >&2; exit 2 ;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

host=${url#https://}
host=${host%%/*}
case "$(printf '%s' "${host%%:*}" | tr '[:upper:]' '[:lower:]')" in
  tiktok.com|*.tiktok.com|instagram.com|*.instagram.com|youtube.com|*.youtube.com|youtu.be|*.youtu.be)
    echo "Expected a direct media URL, not a social post" >&2
    exit 2 ;;
esac
curl -sSfL --proto '=https' --max-time 120 -o "$work/raw.bin" -- "$url"

mkdir -p "$(dirname "$out")"
encode() {
  ffmpeg -nostdin -v error -y -i "$work/raw.bin" -map 0:v:0 -map 0:a:0? \
    -vf "scale=-2:'min(960,ih)'" -c:v "$@" -pix_fmt yuv420p -c:a aac -b:a 96k -movflags +faststart "$out"
}
encode h264_videotoolbox -b:v 2M 2>/dev/null || encode libx264 -crf 26 -preset veryfast
echo "$out $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out" | cut -d. -f1)s"
