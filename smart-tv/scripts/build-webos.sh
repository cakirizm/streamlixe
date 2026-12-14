#!/usr/bin/env bash
# StreamLiveX — webOS (.ipk) derleme + paketleme
# 1) TV SPA'yı derler (vite.tv.config.ts)
# 2) appinfo.json + ikonlar + SPA çıktısını staging'de birleştirir
# 3) ares-package ile imzasız .ipk üretir → smart-tv/dist/
# Kullanım: bash smart-tv/scripts/build-webos.sh            → 1920x1080 paket (UHD modeller)
#          RESOLUTION=1280x720 bash smart-tv/scripts/build-webos.sh → 1280x720 paket (FHD modeller)
# LG, iki paketin de Seller Lounge'a yüklenmesini öneriyor; arayüz 1280x720'de
# spa/main.tsx'teki fitToScreen ile orantılı küçültülür.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
spa_dist="${root}/smart-tv/spa/dist"
stage="${root}/smart-tv/build/webos"
resolution="${RESOLUTION:-1920x1080}"
case "${resolution}" in
  1920x1080) out_dir="${root}/smart-tv/dist" ;;
  1280x720)  out_dir="${root}/smart-tv/dist/1280x720" ;;
  *) echo "Desteklenmeyen RESOLUTION: ${resolution} (1920x1080 veya 1280x720)" >&2; exit 64 ;;
esac

# TV SPA'nın ihtiyaç duyduğu kök-mutlak varlıkları public/'ten gömme klasörüne senkronla.
# PlayerApp/globals.css yalnızca /streamlivex-logo.jpeg'e başvuruyor; yeni kök varlık
# eklenirse buraya da eklenmeli.
echo "==> [0/3] TV varlıkları senkronlanıyor..."
tv_public="${root}/smart-tv/spa/public"
mkdir -p "${tv_public}"
cp "${root}/public/streamlivex-logo.jpeg" "${tv_public}/"

echo "==> [1/3] TV SPA derleniyor..."
( cd "${root}" && npx vite build --config vite.tv.config.ts )

echo "==> [2/3] webOS staging hazırlanıyor: ${stage}"
rm -rf "${stage}"
mkdir -p "${stage}"
cp -r "${spa_dist}/." "${stage}/"                 # index.html + assets/
cp "${root}/smart-tv/webos/appinfo.json" "${stage}/"
cp "${root}/smart-tv/webos/icon.png" "${stage}/"
cp "${root}/smart-tv/webos/largeIcon.png" "${stage}/"
# appinfo.json'da resolution yoksa webOS 1920x1080 varsayar; 1280x720 paketi için eklenir.
if [[ "${resolution}" != "1920x1080" ]]; then
  node -e 'const f=process.argv[1],r=process.argv[2],fs=require("fs");const a=JSON.parse(fs.readFileSync(f,"utf8"));a.resolution=r;fs.writeFileSync(f,JSON.stringify(a,null,2)+"\n");' "${stage}/appinfo.json" "${resolution}"
fi
echo "    çözünürlük: ${resolution}"

echo "==> [3/3] .ipk paketleniyor..."
mkdir -p "${out_dir}"
ares-package "${stage}" --outdir "${out_dir}"

echo "==> Üretilen paket(ler):"
ls -la "${out_dir}"/*.ipk
