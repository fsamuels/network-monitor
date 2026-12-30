# shellcheck shell=sh
# Shared by the probes. POSIX sh: dash starts much faster than bash on a Pi Zero.

LC_ALL=C
export LC_ALL
DATA_DIR="${DATA_DIR:-/var/lib/network-monitor/www/data}"
BUSY_UNITS="${BUSY_UNITS-timelapse-capture.service timelapse-capture-fast.service timelapse-update.service}"
TIMESYNC_DIR="${TIMESYNC_DIR:-/run/systemd/timesync}"

# The Pi has no battery-backed clock, so until the first time sync after boot
# its timestamps are wrong and would land in the wrong place in the history.
# Only applies when systemd-timesyncd is in use.
clock_ready() {
  [ ! -d "$TIMESYNC_DIR" ] || [ -e "$TIMESYNC_DIR/synchronized" ]
}

# True if any BUSY_UNITS is running. A running oneshot is "activating".
is_busy() {
  [ -n "$BUSY_UNITS" ] || return 1
  # shellcheck disable=SC2086 # split into one argument per unit
  systemctl is-active $BUSY_UNITS 2>/dev/null | grep -qxE 'active|activating|deactivating'
}

# append FILE HEADER ROWS
append() {
  if [ ! -s "$1" ]; then
    printf '%s\n' "$2" >>"$1"
  elif [ -n "$(tail -c 1 "$1")" ]; then
    echo >>"$1" # a power cut left a partial row; keep it off ours
  fi
  printf '%s\n' "$3" >>"$1"
}
