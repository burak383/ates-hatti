#!/bin/bash
# v5.61: mağaza ekran görüntüleri. Oyunu Xvfb :99 + opengl3 ile HER BİÇİMİN GERÇEK pencere
# çözünürlüğünde çizer (büyütülmüş görüntü değil), anlar.txt'deki anları yakalar, sonra
# magaza_birlestir.py ile bantları doldurup iletişim kâğıdı yapar.
#   bash araclar/magaza/magaza_goruntu.sh [CIKIS_KLASORU] [AN_ADLARI_VIRGULLE] [BICIM_ADLARI_VIRGULLE]
# Varsayılan çıkış: /mnt/user-data/outputs/magaza_goruntuleri (+ ../magaza_ozet.jpg)
# Ham kareler: $HAM (varsayılan /tmp/magaza_ham, bitince silinir)
# Çıplak oyun komutu (tek kare): godot --path . --resolution 2400x1080 -- --windowed --god --sessiz \
#   --bolum 12 --patron-basi --input girdi.txt --magaza-goruntu KLASOR --magaza-ad 01 --magaza-kare 420 --frames 440
set -e
KOK="$(cd "$(dirname "$0")/../.." && pwd)"
CIKIS="${1:-/mnt/user-data/outputs/magaza_goruntuleri}"
SADECE="${2:-}"
FORMAT="${3:-}"   # isteğe bağlı: yalnız bu biçim adları (virgülle)
HAM="${HAM:-/tmp/magaza_ham}"
# biçim_adı:GENxYUK (Steam, Google 1920x1080 ile aynı çözünürlük: bir kez çizilip kopyalanır)
BICIMLER=("google_telefon_1920x1080:1920x1080" "iphone_6.7_2796x1290:2796x1290" "ipad_2732x2048:2732x2048")
export DISPLAY=:99
if ! pgrep -x Xvfb >/dev/null; then
  rm -f /tmp/.X11-unix/X99 /tmp/.X99-lock
  (setsid nohup Xvfb :99 -screen 0 3000x2300x24 >/dev/null 2>&1 &)
  sleep 2
fi
rm -rf "$HAM"; mkdir -p "$HAM"
cd "$KOK"
n=0
while IFS='|' read -r ad bolum arg girdi kare; do
  [[ -z "$ad" || "$ad" == \#* ]] && continue
  [[ -n "$SADECE" && ",$SADECE," != *",$ad,"* ]] && continue
  echo "$girdi" | tr ';' '\n' > "$HAM/girdi_$ad.txt"
  for b in "${BICIMLER[@]}"; do
    ada="${b%%:*}"; boy="${b##*:}"
    [[ -n "$FORMAT" && ",$FORMAT," != *",$ada,"* ]] && continue
    timeout 1500 godot --path . --rendering-driver opengl3 --fixed-fps 60 --resolution "$boy" --position 0,0 -- \
      --windowed --sessiz --god --dil ${DIL_:-tr} $([[ $arg == *--kosu* ]] || echo --bolum $bolum) $arg --input "$HAM/girdi_$ad.txt" \
      --magaza-goruntu "$HAM/$ada" --magaza-ad "$ad" --magaza-kare "$kare" --frames $((kare + 30)) </dev/null >"$HAM/log_${ad}_${ada}.txt" 2>&1 || true
    grep -h "SCRIPT ERROR" "$HAM/log_${ad}_${ada}.txt" && echo "HATA: $ad $ada" || true
  done
  n=$((n+1))
done < "$KOK/araclar/magaza/anlar.txt"
if [[ -d "$HAM/google_telefon_1920x1080" ]]; then mkdir -p "$HAM/steam_1920x1080"; cp "$HAM"/google_telefon_1920x1080/*.png "$HAM/steam_1920x1080/"; fi
# kısmi çalıştırmada (AN_ADLARI / BİÇİM verildi) mevcut çıkış korunur, yalnız o kareler yenilenir
[[ -z "$SADECE$FORMAT" ]] && rm -rf "$CIKIS"; mkdir -p "$CIKIS"
python3 -I "$KOK/araclar/magaza/magaza_birlestir.py" "$HAM" "$CIKIS"
rm -rf "$HAM"
echo "bitti: $n an -> $CIKIS"
