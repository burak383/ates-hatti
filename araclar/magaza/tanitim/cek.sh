#!/bin/bash
# Yatay mağaza videosunun sahneleri: her sahne kare kare 1920x1080 çizilir (ekran kartı gerekmez).
#   bash cek.sh KLASOR tr|en ; sonra python3 kurgu.py KLASOR tr|en -> KLASOR/tanitim_tr.mp4
# sahneler.txt: AD|bayraklar|girdi (; ile)|ilk fizik karesi|son
KOK="$(cd "$(dirname "$0")/../../.." && pwd)"; C="$1/ham_$2"; mkdir -p "$C"; export DISPLAY=:99
grep -v '^#' "$(dirname "$0")/sahneler.txt" | while IFS='|' read -r ad bayrak girdi bas son; do
  [[ -f "$C/$ad.mp4" ]] && continue
  echo "$girdi" | tr ';' '\n' > "$C/$ad.txt"; rm -rf "$C/$ad"
  (cd "$KOK" && godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 1920x1080 --position 0,0 -- --windowed --sessiz --god --dil $2 --kalite orta $bayrak \
    --input "$C/$ad.txt" --magaza-goruntu "$C/$ad" --magaza-ad k --magaza-kare $(seq -s, $bas 2 $son) --frames $((son + 20)) </dev/null 2>&1 | grep "SCRIPT ERROR")
  ls -v "$C/$ad"/*.png | sed "s/.*/file '&'\nduration 0.0333333/" > "$C/$ad.l"
  ffmpeg -v error -y -f concat -safe 0 -i "$C/$ad.l" -vf format=yuv420p -r 30 -c:v libx264 -crf 14 -preset veryfast "$C/$ad.g.mp4" </dev/null && mv "$C/$ad.g.mp4" "$C/$ad.mp4" && rm -rf "$C/$ad"
  echo "$ad"
done
