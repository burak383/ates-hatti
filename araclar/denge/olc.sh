#!/usr/bin/env bash
# v5.37: denge ölçümü. Her bölüm x zorluk için test botunu (ölümlerde devam eden
# varsayılan mod: ölüm sayılır, bot doğup oynamaya devam eder) çalıştırır ve
# bölüm başına bir JSON satırını sonuç dosyasına ekler.
# Kullanım: araclar/denge/olc.sh SONUC.jsonl "NORMAL KOLAY ZOR" "1 2 3 ... 21" [tohum] [hiz]
# v5.53: EKSTRA="--dusme-sim" ortam değişkeni ek bayrak verir (düşen eşya benzetimi).
# Aynı anda yalnız bir Godot süreci çalıştırır (art arda).
set -u
cd "$(dirname "$0")/../.."
SONUC="${1:?sonuç dosyası}"
ZORLUKLAR="${2:-NORMAL}"
BOLUMLER="${3:-$(seq -s ' ' 1 21)}"
TOHUM="${4:-1}"
HIZ="${5:-16}"
TMP="${TMPDIR:-/tmp}/denge_rapor_$$"
mkdir -p "$TMP"
for z in $ZORLUKLAR; do
  for b in $BOLUMLER; do
    echo "== $z bölüm $b tohum $TOHUM"
    godot --headless --path . -- --test-botu --bolumler "$b" --hiz "$HIZ" --zorluk "$z" \
      --tohum "$TOHUM" ${EKSTRA:-} --rapor "$TMP" --acma --denge-rapor "$SONUC" > "$TMP/log_${z}_${b}.txt" 2>&1
    grep -E "SCRIPT ERROR|Parse Error" "$TMP/log_${z}_${b}.txt" | head -3
  done
done
rm -rf "$TMP"
