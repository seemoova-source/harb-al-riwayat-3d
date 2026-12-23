#!/usr/bin/env bash
# يحوّل AVI إلى MP4 ويضيف أصوات التعاويذ والضربة في توقيتها.
# Godot --write-movie يسجّل صورة فقط، فالصوت بيتحط هنا بعد التسجيل.
set -e
IN="${1:?avi input}"
OUT="${2:?mp4 output}"
AUD="$(cd "$(dirname "$0")/../godot/assets/audio" && pwd)"
ffmpeg -y -loglevel error -i "$IN" \
 -i "$AUD/sword_swing.wav" -i "$AUD/hit.wav" -i "$AUD/spell_fire.wav" \
 -i "$AUD/spell_frost.wav" -i "$AUD/spell_bolt.wav" -i "$AUD/hit.wav" \
 -filter_complex "[1:a]volume=0.45,adelay=2500|2500[a1];[2:a]volume=0.55,adelay=2950|2950[a2];[3:a]volume=1.0,adelay=5900|5900[a3];[4:a]volume=1.0,adelay=8100|8100[a4];[5:a]volume=1.15,adelay=10900|10900[a5];[6:a]volume=0.65,adelay=11150|11150[a6];[a1][a2][a3][a4][a5][a6]amix=inputs=6:normalize=0:dropout_transition=0,volume=1.6,alimiter=limit=0.89,apad[aout]" \
 -map 0:v -map "[aout]" -c:v libx264 -pix_fmt yuv420p -crf 21 -preset veryfast \
 -movflags +faststart -c:a aac -b:a 160k -shortest "$OUT"
echo "MP4: $OUT"
