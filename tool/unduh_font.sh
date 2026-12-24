#!/usr/bin/env bash
# Mengunduh Satoshi dari Fontshare ke assets/fonts/satoshi.
# Lisensinya tidak mengizinkan berkas font disimpan di repo publik.
set -euo pipefail
cd "$(dirname "$0")/.."
tujuan=assets/fonts/satoshi
mkdir -p "$tujuan"
css=$(curl -fsSg "https://api.fontshare.com/v2/css?f[]=satoshi@400,500,700,900")
nama=(Regular Medium Bold Black)
i=0
while read -r url; do
  curl -fsS "https:$url" -o "$tujuan/Satoshi-${nama[$i]}.ttf"
  i=$((i + 1))
done < <(grep -o "//cdn[^']*\.ttf" <<<"$css")
[[ $i -eq 4 ]] || { echo "Hanya $i dari 4 berkas yang terunduh" >&2; exit 1; }
echo "Satoshi siap dipakai."
