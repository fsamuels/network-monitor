#!/bin/sh
# Runs the probes against fake ping, curl, ip and systemctl. No network needed.
set -u
cd "$(dirname "$0")/.." || exit 1
root="$(mktemp -d)" || exit 1
trap 'rm -rf "${root:?}"' EXIT
fails=0

fake() { # fake NAME BODY
  printf '#!/bin/sh\n%s\n' "$2" >"$t/bin/$1"
  chmod +x "$t/bin/$1"
}
reset() { # a fresh directory per scenario, so nothing carries over
  t="$(mktemp -d "$root/XXXXXX")" || exit 1
  mkdir "$t/bin" "$t/data"
  fake ip 'echo "default via 192.168.1.1 dev wlan0 proto dhcp"'
  fake systemctl 'echo inactive; echo inactive; exit 3'
  fake curl 'echo "206 10000000 0.5 2.5"'
  fake ping 'echo "PING x"
echo "5 packets transmitted, 4 received, 20% packet loss, time 4005ms"
echo "rtt min/avg/max/mdev = 1.100/2.200/3.300/0.400 ms"'
}
run() { PATH="$t/bin:$PATH" DATA_DIR="$t/data" TIMESYNC_DIR="$t/ts" "bin/$1.sh" 2>/dev/null; }
check() { # check DESCRIPTION COMMAND...
  d="$1"; shift
  if "$@"; then
    echo "ok   $d"
  else
    echo "FAIL $d"; cat "$t"/data/*.csv 2>/dev/null; fails=$((fails + 1))
  fi
}
# row REGEX: some data line matches in full, ignoring its timestamp
row() { cat "$t"/data/*.csv 2>/dev/null | sed 's/^[0-9TZ:-]*,//' | grep -qxE "$1"; }
lines() { [ "$(cat "$t"/data/*.csv 2>/dev/null | wc -l)" -eq "$1" ]; }

reset; run latency
check "router row" row 'router,192.168.1.1,5,4,20,1.100,2.200,3.300,0.400,ok,0'
check "internet row" row 'internet,1.1.1.1,5,4,20,1.100,2.200,3.300,0.400,ok,0'
run latency
check "header written once" lines 5

reset; fake ping 'echo "5 packets transmitted, 0 received, +5 errors, 100% packet loss, time 4099ms"; exit 1'
run latency
check "total loss" row 'internet,1.1.1.1,5,0,100,,,,,no_reply,0'

reset; fake ping 'echo "ping: connect: Network is unreachable" >&2; exit 2'; fake ip ':'
run latency
check "no gateway" row 'router,,0,0,,,,,,no_route,0'
check "network unreachable" row 'internet,1.1.1.1,0,0,,,,,,error,0'

reset; fake systemctl 'echo inactive; echo activating; exit 3'
run latency; run bandwidth
check "busy flag" row 'router,.*,ok,1'
check "download skipped when busy" row ',,,skipped_busy'

reset; mkdir "$t/ts"; run latency; run bandwidth
check "nothing recorded before clock sync" lines 0
touch "$t/ts/synchronized"; run latency
check "recorded after clock sync" lines 3

reset; run latency
for f in "$t"/data/*; do printf '2026-01-01T00:0' >>"$f"; done
run latency
check "partial row stays separate" lines 6

reset; run bandwidth
check "download speed" row '10000000,2.000,40.00,ok'
reset; fake curl 'echo "206 3000000 0.5 60.5"; exit 28'; run bandwidth
check "partial download" row '3000000,60.000,0.40,timeout'
reset; fake curl 'echo "000 0 0.000 10.0"; exit 28'; run bandwidth
check "connect timeout" row ',,,timeout'
reset; fake curl 'echo "429 20 0.5 0.6"'; run bandwidth
check "http error" row ',,,http_429'
reset; fake curl 'echo "000 0 0.000 0.1"; exit 6'; run bandwidth
check "dns failure" row ',,,error_6'

if [ "$fails" -gt 0 ]; then echo "$fails failed"; exit 1; fi
echo "all passed"
