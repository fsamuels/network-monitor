# Spec: lightweight network monitor

## Problem
I want a history of home network latency and download speed, so slowdowns and outages can be
seen and attributed: my side (Wi-Fi, router) or beyond it (ISP).

For now it runs on a Raspberry Pi Zero W that is already busy running
[timelapse-creator](https://github.com/fsamuels/timelapse-creator). Dedicated hardware comes later.

## Constraints
- **One slow core.** A Python job that does nothing costs about 10 s there. No daemon, no Python.
- **Fragile Wi-Fi.** The Pi has frozen with its Wi-Fi as a suspect. Keep test traffic small.
- **Timelapse comes first.** The monitor must not cause missed frames or change that project.
- **2.4 GHz Wi-Fi.** The Pi cannot measure the full speed of the internet connection.

## Requirements
| ID | Requirement |
| --- | --- |
| F-1 | Every minute, ping the router and one internet host 5 times each. Record latency, jitter, loss. |
| F-2 | Four times a day, time one HTTPS download capped at 10 MB. Record speed, or why there is none. |
| F-3 | Skip F-2 while a timelapse job runs. Mark F-1 rows taken while one runs as `busy`. |
| F-4 | Store plain CSV that newer hardware can import. |
| F-5 | Show latency, loss, download speed and outages on a static page, drawn by the browser. |
| F-6 | Tell apart "router unreachable", "internet unreachable" and "monitor was not recording". |
| F-7 | Bound every run with a timeout, at low CPU and I/O priority. |

## Not included
Full-speed or upload tests, latency under load, per-device usage, alerts, and pruning of old data
(roughly 70 MB a year). The first two wait for wired hardware.

## Data format
All times are UTC. An empty field means "not measured", never zero.

`latency-YYYY-MM-DD.csv`, one row per target per minute:
`ts,target,host,sent,received,loss_pct,rtt_min_ms,rtt_avg_ms,rtt_max_ms,jitter_ms,status,busy`

- `target`: `router` or `internet`
- `status`: `ok` (at least one reply), `no_reply`, `no_route` (no default gateway), or `error`
  (ping could not run, for example network unreachable)
- `jitter_ms`: ping's `mdev`

`bandwidth-YYYY-MM.csv`, one row per scheduled test: `ts,bytes,seconds,mbps,status`

- `status`: `ok`, `timeout` (speed is from the partial download), `skipped_busy`, `http_<code>`,
  or `error_<curl exit code>`
- `seconds` and `mbps` cover the transfer only, not connection setup
