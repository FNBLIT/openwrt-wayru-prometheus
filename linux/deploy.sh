#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
router=${1:-192.168.1.1}
mode=${2:-}
if [ -z "$mode" ]; then
  printf '1) Auto (use bundle if present)\n2) Offline (existing bundle)\n3) Online (router downloads)\n4) Fetch fresh bundle and deploy offline\nSelect mode [1]: '
  read -r choice
  case "$choice" in ''|1) mode=auto;; 2) mode=offline;; 3) mode=online;; 4) sh linux/fetch-apks.sh; mode=offline;; *) echo 'Invalid selection' >&2; exit 1;; esac
fi
case "$router" in ''|-*|*[!a-zA-Z0-9.-]*) echo 'Invalid router hostname or IPv4 address' >&2; exit 1;; esac
case "$mode" in auto|offline|online) ;; *) echo 'Usage: deploy.sh [router] [auto|offline|online]' >&2; exit 1;; esac
set -- apks/*.apk
if [ "$mode" = auto ]; then if [ -f "$1" ]; then mode=offline; else mode=online; fi; fi
if [ "$mode" = offline ] && [ ! -f "$1" ]; then echo 'No bundled APKs. Run fetch-apks.sh first.' >&2; exit 1; fi
target=root@$router
remote=$(ssh "$target" 'mktemp -d /tmp/openwrt-bootstrap.XXXXXX')
case "$remote" in /tmp/openwrt-bootstrap.*) ;; *) echo 'Unexpected remote path' >&2; exit 1;; esac
ssh "$target" "mkdir -p $remote/apks"
scp -O bootstrap.sh "$target:$remote/"
if [ "$mode" = offline ]; then scp -O "$@" "$target:$remote/apks/"; fi
ssh -t "$target" "sh $remote/bootstrap.sh $mode && rm -rf $remote"
echo "Complete. Open http://$router or https://$router"
