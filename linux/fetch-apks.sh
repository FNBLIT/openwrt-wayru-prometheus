#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
root=https://downloads.openwrt.org/snapshots
arch=aarch64_cortex-a53
mkdir -p apks
set -- apks/*.apk
[ ! -f "$1" ] || { echo 'Move existing APKs before fetching a fresh bundle.' >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
repos="targets/mediatek/filogic/packages packages/$arch/base packages/$arch/luci packages/$arch/packages packages/$arch/routing"
i=0
for repo in $repos; do
 i=$((i+1)); curl -fsSL --retry 3 "$root/$repo/" > "$work/$i"
done
printf 'Package,File,URL,SHA256\n' > "$work/manifest.csv"
while IFS= read -r pkg; do
 [ -n "$pkg" ] || continue
 i=0; found=no
 for repo in $repos; do
  i=$((i+1))
  file=$(grep -oE "href=\"$pkg-[0-9][^\"]*\.apk\"" "$work/$i" | head -n 1 | cut -d '"' -f 2)
  [ -n "$file" ] || continue
  url=$root/$repo/$file
  echo "Downloading $file"
  curl -fsSL --retry 3 "$url" -o "$work/$file"
  hash=$(sha256sum "$work/$file" | cut -d ' ' -f 1)
  printf '%s,%s,%s,%s\n' "$pkg" "$file" "$url" "$hash" >> "$work/manifest.csv"
  found=yes; break
 done
 [ "$found" = yes ] || { echo "Missing package: $pkg" >&2; exit 1; }
done < packages.txt
mv "$work"/*.apk apks/
mv "$work/manifest.csv" .
echo 'Downloaded all 32 known packages.'
