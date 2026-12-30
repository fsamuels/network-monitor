# network-monitor

Records home network latency, packet loss and download speed on a Raspberry Pi Zero W, and shows
them on a small web page. It is shell scripts, systemd timers and CSV files: nothing stays running
between checks.

- **Every minute:** pings the router and 1.1.1.1.
- **Four times a day:** times a 10 MB download (40 MB a day). This shows what the Pi can pull over
  its Wi-Fi, not the full speed of the internet connection.

## Install
On the Pi:

```bash
git clone https://github.com/fsamuels/network-monitor.git && cd network-monitor && sudo deploy/install.sh
```

Then open `http://timelapse-pi.local:8080/netmon/`. Details, updating and removal are in
[docs/pi-setup.md](docs/pi-setup.md).

## Test

```bash
tests/run.sh
```

## Documents
| Document | Contents | Changes |
| --- | --- | --- |
| [SPEC.md](SPEC.md) | Requirements, constraints, CSV format | When scope changes |
| [docs/pi-setup.md](docs/pi-setup.md) | Install, configure, check, update, remove | With deployment |
| [docs/decisions.md](docs/decisions.md) | Decisions and why | Append only |
