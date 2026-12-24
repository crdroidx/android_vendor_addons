#!/usr/bin/env bash
set -euo pipefail

OUT="${1:?out zip path}"
INTERMEDIATES="${2:?genDir}"
TAR1440="${3:?bootanimation_1440.tar}"
TAR1080="${4:?bootanimation_1080.tar}"
TAR720="${5:?bootanimation_720.tar}"
TARDEFAULT="${6:?bootanimation.tar}"
DESC_TXT="${7:?desc.txt}"
SCREEN_WIDTH="${8:?screen width}"
SCREEN_HEIGHT="${9:?screen height}"
FPS="${10:-30}"
SOONG_ZIP="${11:?path to soong_zip}"
MOGRIFY="${12:?path to mogrify}"
HALF_RES="${13:-false}"

echo "Generating bootanimation.zip -> $OUT"
rm -rf "$(dirname "$OUT")"
mkdir -p "$(dirname "$OUT")"
rm -rf "$INTERMEDIATES"
mkdir -p "$INTERMEDIATES"

# IMAGEWIDTH = min(max-dims flip for landscape), pick tar by width
if [[ "$SCREEN_HEIGHT" -lt "$SCREEN_WIDTH" ]]; then
  IMAGEWIDTH="$SCREEN_HEIGHT"
else
  IMAGEWIDTH="$SCREEN_WIDTH"
fi

tar_to_use="$TARDEFAULT"
anim_size=$((IMAGEWIDTH * 5 / 8))

if [[ "$IMAGEWIDTH" -gt 1080 ]]; then
  tar_to_use="$TAR1440"
elif [[ "$IMAGEWIDTH" -eq 1080 ]]; then
  tar_to_use="$TAR1080"
  anim_size=680
elif [[ "$IMAGEWIDTH" -gt 720 ]]; then
  tar_to_use="$TAR1080"
elif [[ "$IMAGEWIDTH" -eq 720 ]]; then
  tar_to_use="$TAR720"
fi

# Extract frames
tar xfp "$tar_to_use" -C "$INTERMEDIATES"

# Pad frames to full screen
output_w="$SCREEN_WIDTH"
output_h="$SCREEN_HEIGHT"
if [[ "$HALF_RES" == "true" ]]; then
  output_w=$((output_w / 2))
  output_h=$((output_h / 2))
  anim_size=$((anim_size / 2))
fi

"$MOGRIFY" -resize "${anim_size}x${anim_size}" -background black -gravity center \
  -extent "${output_w}x${output_h}" -colors 256 "$INTERMEDIATES"/*/*.png

# Write desc
echo "${SCREEN_WIDTH} ${SCREEN_HEIGHT} ${FPS}" > "${INTERMEDIATES}/desc.txt"
cat "$DESC_TXT" >> "${INTERMEDIATES}/desc.txt"

"$SOONG_ZIP" -L 0 -o "$OUT" -C "$INTERMEDIATES" -D "$INTERMEDIATES"
