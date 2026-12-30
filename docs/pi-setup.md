# Pi setup

## What the installer does
`sudo deploy/install.sh` is safe to re-run. It:

- creates a `netmon` system user that runs the checks
- copies the scripts to `/usr/local/lib/network-monitor`
- keeps the page and data in `/var/lib/network-monitor/www`
- creates `/etc/network-monitor.conf` if there isn't one
- installs and starts two systemd timers
- links the page into timelapse-creator's web folder as `/netmon/`, so its existing web server on
  port 8080 serves it. Nothing else in that project is touched.

Like that server, the page has no password. Keep the port off the public internet.

**No timelapse web server?** Set `HOST_WWW` to another web root when installing
(`sudo HOST_WWW=/var/www/html deploy/install.sh`), or serve `/var/lib/network-monitor/www` with any
static file server.

## Check it
After a minute there should be two new rows, `router` and `internet`:

```bash
tail -n 4 /var/lib/network-monitor/www/data/latency-*.csv
```

Run a download test now instead of waiting for 1:07, 7:07, 13:07 or 19:07:

```bash
sudo systemctl start network-monitor-bandwidth.service; tail -n 2 /var/lib/network-monitor/www/data/bandwidth-*.csv
```

See how long a latency check takes. Most of it is waiting for ping:

```bash
time sudo -u netmon env DATA_DIR=/tmp /usr/local/lib/network-monitor/latency.sh
```

If something looks wrong:

```bash
systemctl list-timers 'network-monitor-*'; journalctl -u 'network-monitor-*' -n 30
```

## Configure
Edit `/etc/network-monitor.conf`. Changes apply from the next check.

## Update
From the clone:

```bash
git pull && sudo deploy/install.sh
```

## Remove
Stops everything and keeps the data and settings:

```bash
sudo deploy/install.sh --uninstall
```
