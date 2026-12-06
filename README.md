# Internet-Speed Monitoring Service

A Python service that monitors internet speed and connectivity,
exposing metrics via Prometheus on port 8000.
This service was mostly created so that my Dad would stop
asking me if I broke the WiFi.

Note: Prometheus and Grafana are not included with this service but the Grafana dashboard JSON is.

I am using this on an Ubuntu LXC on Proxmox with 1 CPU,
4GB storage and 256MiB RAM, but usage hovers at around 
1.5 GB storage and 65MiB RAM.

## Screenshots

![Dashboard 1](grafana/examples/dashboard1.png)

![Dashboard 2](grafana/examples/dashboard2.png)

## Features

- Runs Ookla speedtest every 15 minutes
- Checks HTTP/DNS reachability every 5 minutes
- Exposes Prometheus metrics on port 8000
- Includes Grafana dashboard

## Quick Install

Read through `install/install.sh` and ensure you
understand what the script is doing.
As below, set any environment variables you may
want, and then take and run the install script.
```bash
# Set optional env vars (or use defaults)
export LOGS_FILE_PATH="/var/log/internet-speed/internet-speed.log"
export HTTP_DOMAINS="bbc.co.uk,google.co.uk,apple.com"
export DNS_DOMAINS="1.1.1.1,8.8.8.8"

# Add relevant parts (or all) of install.sh
nano install.sh

# Make executable
sudo chmod +x install.sh

# Run installer
./install.sh
```

## Update

After pulling or downloading the latest repository, run the installer again
from its directory to update the files, Python dependencies, and systemd
service:
```bash
sudo ./install/install.sh
```
The update keeps the existing `.env` settings and virtual environment, then
restarts the service with the updated code.

The `Update Internet-Speed LXC` Gitea Actions workflow runs this update weekly
on Sunday at 05:00 UTC and can also be started manually. Configure the
`DEPLOY_HOST` and `REPOSITORY_URL` repository variables, plus the
`SSH_PRIVATE_KEY` and `DEPLOY_KNOWN_HOSTS` repository secrets. Set
`SSH_PRIVATE_KEY_PASSPHRASE` too if the key is encrypted. `REPOSITORY_URL` is
the Git repository URL used by the workflow and installer.

## Troubleshooting and Logs

The monitor writes its application logs to the file set by `LOGS_FILE_PATH`.
By default, this is `/var/log/internet-speed/internet-speed.log`. The log is
rotated at 10 MB, with up to three older files retained alongside it. To view
the latest entries:
```bash
sudo tail -f /var/log/internet-speed/internet-speed.log
```

For service startup errors or to check whether it is running, inspect systemd:
```bash
sudo systemctl status internet-speed
sudo journalctl -u internet-speed -n 100 --no-pager
```
Follow new systemd messages with `sudo journalctl -u internet-speed -f`.

If the service is running but metrics are unavailable, check that port 8000 is
reachable and that Prometheus is scraping the service's IP and port. Speedtest,
HTTP, and DNS check failures are recorded in the application log.

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `LOGS_FILE_PATH` | `/var/log/internet-speed/internet-speed.log` | Log file location |
| `HTTP_DOMAINS` | `bbc.co.uk,google.co.uk,apple.com` | Comma-separated domains for HTTP reachability checks |
| `DNS_DOMAINS` | `1.1.1.1,8.8.8.8` | Comma-separated IPs for DNS reachability checks |

## Manual Installation

Read `install/install.sh` and take the relevant commands.

## Speedtest CLI
See [here](https://www.speedtest.net/apps/cli) for the
speedtest CLI.
To use this, you will have to accept their license
and GDPR agreement.
This is handled in the python script.

## Prometheus Setup

Add to your 
[Prometheus](https://prometheus.io/docs/introduction/overview/)
config:
```yaml
scrape_configs:
  - job_name: 'internet-speed'
    static_configs:
      - targets: ['<SERVICE-IP|localhost>:8000']
```

## Grafana Dashboard

Import the dashboard using `grafana/dashboard.json`.
