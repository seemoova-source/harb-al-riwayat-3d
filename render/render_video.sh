#!/usr/bin/env bash
# يسجّل فيديو من مشهد المعركة ثلاثي الأبعاد بدون واجهة (headless).
# الاستخدام: ./render_video.sh [ثواني] [ملف الخروج]
# يحتاج Godot 4.8 على المسار GODOT أو في /tmp/toolchain/Godot_v4.8-stable_linux.x86_64
set -e
LEN="${1:-18}"
OUT="${2:-/tmp/f.avi}"
GODOT="${GODOT:-/tmp/toolchain/Godot_v4.8-stable_linux.x86_64}"
PROJ="$(cd "$(dirname "$0")/../godot" && pwd)"
xvfb-run -a "$GODOT" --fixed-fps 30 --write-movie "$OUT" --path "$PROJ" Battle3D.tscn -- --demo --len="$LEN"
echo "AVI: $OUT"
