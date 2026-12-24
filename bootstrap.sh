#!/bin/sh
set -eu
cd "$(dirname "$0")"
PACKAGES='luci luci-app-attendedsysupgrade luci-app-firewall luci-app-package-manager luci-app-usteer luci-app-wifihistory luci-base luci-lib-uqr luci-light luci-mod-admin-full luci-mod-network luci-mod-status luci-mod-system luci-proto-ipv6 luci-proto-ppp luci-ssl luci-theme-bootstrap'
die() { echo "ERROR: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || die 'Run as root.'
command -v apk >/dev/null || die 'APK-based OpenWrt required.'
[ -t 0 ] || die 'Interactive terminal required (ssh -t).'
ubus call system board
apk --print-arch
mode=${1:-auto}
case "$mode" in auto|offline|online) ;; *) die 'Usage: bootstrap.sh [auto|offline|online]' ;; esac
set -- "$PWD"/apks/*.apk
if [ ! -f "$1" ]; then set -- "$PWD"/*.apk; fi
if [ "$mode" = auto ]; then
  if [ -f "$1" ]; then mode=offline; else mode=online; fi
fi
echo "Installation mode: $mode"
if [ "$mode" = offline ]; then
  [ -f "$1" ] || die 'No bundled APKs found.'
  if apk --no-network add --simulate "$@"; then
    apk --no-network add "$@"
  else
    echo 'Trusted simulation failed. Checking whether dependencies resolve without signature verification.'
    apk --no-network --allow-untrusted add --simulate "$@" || die 'Offline bundle incomplete or incompatible.'
    echo 'WARNING: Package authenticity has not been verified. Only proceed with independently trusted files.'
    printf 'Type ALLOW to bypass signature verification for this installation: '
    read -r answer
    [ "$answer" = ALLOW ] || die 'Installation cancelled.'
    apk --no-network --allow-untrusted add "$@"
  fi
else
  apk update || die 'Repository update failed. Check internet access and firmware feed compatibility.'
  apk add --simulate $PACKAGES
  apk add $PACKAGES
fi
for pkg in $PACKAGES; do apk info -e "$pkg" >/dev/null || die "Missing package: $pkg"; done
printf '\nSet the root password (also used by LuCI).\n'
while :; do
  if passwd root && ! grep -Eq '^root:([!*][^:]*|):' /etc/shadow; then break; fi
  echo 'Password was not set successfully. Try again, or Ctrl-C to exit.'
done
for svc in rpcd uhttpd; do
  /etc/init.d/$svc enable
  /etc/init.d/$svc restart
  /etc/init.d/$svc status || die "$svc is not running"
done
echo 'Bootstrap complete. Open the router LAN IP in your browser.'
uci -q get network.lan.ipaddr || true
df -h
