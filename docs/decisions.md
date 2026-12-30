# Decisions

| ID | Date | Decision | Why, and what was rejected | Reversibility | By |
| --- | --- | --- | --- | --- | --- |
| D-1 | 2026-12-30 | Build with shell, systemd timers and CSV | The Pi Zero W is slow and shared with timelapse capture. Grafana, SmokePing, or a Python service with SQLite would cost too much there. | Easy: CSV imports anywhere | fsamuels |
| D-2 | 2026-12-30 | Cap downloads at 10 MB, four a day | The Pi can't measure the full line speed, and its Wi-Fi is a suspect in past freezes. | Easy | fsamuels |
| D-3 | 2026-12-30 | Download from Hetzner's public test file, not Cloudflare's speed test | Cloudflare intermittently answered `curl` with a bot challenge (HTTP 403) during development. | Easy, but results before and after a change don't compare | Claude, during the build |
| D-4 | 2026-12-30 | Record nothing until the clock has synced after a boot | The Pi has no battery-backed clock, so early rows would get wrong timestamps. The cost: an outage during a reboot shows as "not recording". | Easy | Claude, during the build |
| D-5 | 2026-12-30 | One latency file per day | The page only fetches the days it shows, which matters over the Pi's Wi-Fi. A monthly file would be about 6 MB. | Easy | Claude, during the build |
