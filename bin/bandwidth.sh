#!/bin/sh
# Times one size-capped download and appends a CSV row. This measures what the
# Pi can pull, not the full speed of the internet connection. Format: SPEC.md.
set -u
# shellcheck source=bin/lib.sh
. "$(dirname "$0")/lib.sh"

DOWNLOAD_BYTES="${DOWNLOAD_BYTES:-10000000}"
DOWNLOAD_URL="${DOWNLOAD_URL:-https://hil-speed.hetzner.com/100MB.bin}"

if ! clock_ready; then
  echo "clock not synchronized yet; skipping" >&2
  exit 0
fi

ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

if is_busy; then
  row="$ts,,,,skipped_busy"
else
  # --range asks for part of the file; --max-filesize enforces the cap if the
  # server ignores that and sends all of it.
  out="$(curl -sS -o /dev/null --connect-timeout 10 --max-time 60 \
    --range "0-$((DOWNLOAD_BYTES - 1))" --max-filesize "$DOWNLOAD_BYTES" \
    -w '%{http_code} %{size_download} %{time_starttransfer} %{time_total}' "$DOWNLOAD_URL")"
  rc=$?
  row="$(echo "$out" | awk -v ts="$ts" -v rc="$rc" '{
    secs = $4 - $3
    if (rc == 0 && $1 != 200 && $1 != 206) status = "http_" $1
    else if (rc == 0) status = "ok"
    else if (rc == 28) status = "timeout"
    else status = "error_" rc
    if ((status == "ok" || status == "timeout") && $2 > 0 && $3 > 0 && secs > 0)
      printf "%s,%.0f,%.3f,%.2f,%s\n", ts, $2, secs, $2 * 8 / secs / 1000000, status
    else
      printf "%s,,,,%s\n", ts, status
  }')"
fi

month="${ts%%T*}"
append "$DATA_DIR/bandwidth-${month%-*}.csv" "ts,bytes,seconds,mbps,status" "$row"
