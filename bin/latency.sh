#!/bin/sh
# Pings the router and one internet host, and appends a CSV row for each.
# Format: SPEC.md.
set -u
# shellcheck source=bin/lib.sh
. "$(dirname "$0")/lib.sh"

INTERNET_HOST="${INTERNET_HOST:-1.1.1.1}"
PING_COUNT="${PING_COUNT:-5}"
# A slow download test can still be running, and would inflate latency.
BUSY_UNITS="$BUSY_UNITS network-monitor-bandwidth.service"

# probe TARGET HOST: prints one CSV row, without the trailing busy column.
probe() {
  if [ -z "$2" ]; then
    echo "$ts,$1,,0,0,,,,,,no_route"
    return
  fi
  timeout 20 ping -n -q -c "$PING_COUNT" -W 2 "$2" 2>/dev/null |
    awk -v prefix="$ts,$1,$2" '
      / packets transmitted/ {
        sent = $1
        for (i = 2; i <= NF; i++) if ($i ~ /^received/) got = $(i - 1)
      }
      /^(rtt|round-trip) / { split($4, r, "/") }
      END {
        if (sent == "") { print prefix ",0,0,,,,,,error"; exit }
        got += 0
        printf "%s,%d,%d,%.0f,%s,%s,%s,%s,%s\n", prefix, sent, got,
          100 * (sent - got) / sent, r[1], r[2], r[3], r[4], (got ? "ok" : "no_reply")
      }'
}

if ! clock_ready; then
  echo "clock not synchronized yet; skipping" >&2
  exit 0
fi

ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
gateway="${ROUTER_HOST:-$(ip -4 route show default 2>/dev/null | awk '{print $3; exit}')}"

busy=0
is_busy && busy=1
rows="$(
  probe router "$gateway" &
  probe internet "$INTERNET_HOST" &
  wait
)"
[ "$busy" = 1 ] || { is_busy && busy=1; }

append "$DATA_DIR/latency-${ts%%T*}.csv" \
  "ts,target,host,sent,received,loss_pct,rtt_min_ms,rtt_avg_ms,rtt_max_ms,jitter_ms,status,busy" \
  "$(printf '%s\n' "$rows" | sed "s/\$/,$busy/")"
