#!/usr/bin/env bash
# يمكس صوت ديمو التعاويذ الثمانية على الفيديو المسجّل من Godot.
# الاستخدام: ./mix_demo.sh in.avi out.mp4
set -e
IN="${1:?avi input}"
OUT="${2:?mp4 output}"
AUD="$(cd "$(dirname "$0")/../godot/assets/audio" && pwd)"

# (ملف، وقت بالثانية، فوليوم، بيتش)
LINES=(
  "sword_swing.wav 2.10 0.40 1.00"
  "hit.wav 2.55 0.55 1.00"
  "spell_fire.wav 3.35 1.00 1.00"
  "hurt.wav 6.25 0.70 0.62"
  "spell_frost.wav 9.15 1.00 0.88"
  "spell_fire.wav 12.05 0.85 1.55"
  "spell_bolt.wav 14.95 1.15 1.18"
  "spell_frost.wav 17.85 0.95 0.50"
  "spell_bolt.wav 20.75 1.05 1.38"
  "win.wav 23.65 0.75 0.80"
)

args=(-y -loglevel error -i "$IN")
filters=""
mix=""
i=1
for line in "${LINES[@]}"; do
  set -- $line
  f="$1"; t="$2"; v="$3"; p="$4"
  args+=(-i "$AUD/$f")
  ms=$(python3 -c "print(int(float('$t')*1000))")
  filters+="[$i:a]asetrate=44100*$p,aresample=44100,atempo=$(python3 -c "print(round(1/float('$p'),3))"),volume=$v,adelay=${ms}|${ms}[a$i];"
  mix+="[a$i]"
  i=$((i+1))
done
n=$((i-1))
filters+="${mix}amix=inputs=$n:normalize=0:dropout_transition=0,volume=1.5,alimiter=limit=0.89,apad[aout]"

ffmpeg "${args[@]}" -filter_complex "$filters" \
  -map 0:v -map "[aout]" -c:v libx264 -pix_fmt yuv420p -crf 21 -preset veryfast \
  -movflags +faststart -c:a aac -b:a 160k -shortest "$OUT"
echo "MP4: $OUT"
