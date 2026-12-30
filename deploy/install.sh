#!/bin/sh
# Installs or updates the monitor. Safe to re-run. See docs/pi-setup.md.
#   sudo deploy/install.sh              install or update
#   sudo deploy/install.sh --uninstall  remove it, keeping data and config
set -eu

LIB=/usr/local/lib/network-monitor
WWW=/var/lib/network-monitor/www
UNITS=/etc/systemd/system
HOST_WWW="${HOST_WWW:-/var/lib/timelapse/www}" # existing web root to appear under
TIMERS="network-monitor-latency.timer network-monitor-bandwidth.timer"

[ "$(id -u)" = 0 ] || { echo "run this with sudo" >&2; exit 1; }
cd "$(dirname "$0")/.."

if [ "${1:-}" = --uninstall ]; then
  # shellcheck disable=SC2086
  systemctl disable --now $TIMERS || true
  for unit in latency bandwidth; do
    rm -f "$UNITS/network-monitor-$unit.timer" "$UNITS/network-monitor-$unit.service"
  done
  systemctl daemon-reload
  rm -f "$LIB/latency.sh" "$LIB/bandwidth.sh" "$LIB/lib.sh"
  [ ! -L "$HOST_WWW/netmon" ] || rm "$HOST_WWW/netmon"
  echo "Removed. Data is still in $WWW/data and settings in /etc/network-monitor.conf."
  exit 0
elif [ $# -gt 0 ]; then
  echo "usage: $0 [--uninstall]" >&2
  exit 2
fi

for cmd in ping curl ip awk timeout; do
  command -v "$cmd" >/dev/null || { echo "missing command: $cmd" >&2; exit 1; }
done

id netmon >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin netmon
install -d "$LIB" "$WWW"
install -d -o netmon "$WWW/data"
install -m 755 bin/latency.sh bin/bandwidth.sh "$LIB/"
install -m 644 bin/lib.sh "$LIB/"
install -m 644 web/index.html "$WWW/"
[ -e /etc/network-monitor.conf ] || install -m 644 deploy/network-monitor.conf /etc/
install -m 644 deploy/*.service deploy/*.timer "$UNITS/"

if [ -d "$HOST_WWW" ]; then
  if [ -L "$HOST_WWW/netmon" ] || [ ! -e "$HOST_WWW/netmon" ]; then
    ln -sfn "$WWW" "$HOST_WWW/netmon"
    echo "Dashboard: /netmon/ on the web server for $HOST_WWW"
  else
    echo "warning: $HOST_WWW/netmon exists and is not a link; dashboard not linked" >&2
  fi
else
  echo "No web root at $HOST_WWW; see docs/pi-setup.md to serve $WWW"
fi

systemctl daemon-reload
# shellcheck disable=SC2086
systemctl enable $TIMERS
# shellcheck disable=SC2086
systemctl restart $TIMERS
echo "Installed. The first latency row arrives within a minute."
