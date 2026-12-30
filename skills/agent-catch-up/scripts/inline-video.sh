#!/usr/bin/env bash
# Saves one video as a small H.264 MP4 that plays inline in a chat.
# Usage: bash inline-video.sh <url> <output.mp4>
# TikTok, Instagram and YouTube links go through yt-dlp; anything else is downloaded as a file.
set -euo pipefail
url=$1
out=$2
case "$url" in https://*) ;; *) echo "Only https links" >&2; exit 2 ;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

host=${url#https://}
host=${host%%/*}
case "$host" in
  *tiktok.com | *instagram.com | *youtube.com | youtu.be)
    # TikTok refuses plain yt-dlp; it needs the browser-like client curl-cffi adds.
    uvx -q --from "yt-dlp[default,curl-cffi]" yt-dlp -q --no-warnings --no-playlist --impersonate chrome \
      --socket-timeout 20 -f "b[ext=mp4]/b/bv*+ba" -o "$work/raw.%(ext)s" -- "$url"
    ;;
  *)
    curl -sSfL --max-time 120 -o "$work/raw.bin" -- "$url"
    ;;
esac

mkdir -p "$(dirname "$out")"
encode() {
  ffmpeg -nostdin -v error -y -i "$(ls "$work"/raw.* | head -1)" -map 0:v:0 -map 0:a:0? \
    -vf "scale=-2:'min(960,ih)'" -c:v "$@" -pix_fmt yuv420p -c:a aac -b:a 96k -movflags +faststart "$out"
}
encode h264_videotoolbox -b:v 2M 2>/dev/null || encode libx264 -crf 26 -preset veryfast
echo "$out $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out" | cut -d. -f1)s"
