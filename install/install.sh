#!/bin/bash

set -euo pipefail

# Set default env vars. 
# (can be overridden here or by setting them 
# before running the script)
LOGS_FILE_PATH="${LOGS_FILE_PATH:-/var/log/internet-speed/internet-speed.log}"
HTTP_DOMAINS="${HTTP_DOMAINS:-bbc.co.uk,google.co.uk,apple.com}"
DNS_DOMAINS="${DNS_DOMAINS:-1.1.1.1,8.8.8.8}"

# Extract log directory from log file path
LOGS_DIR=$(dirname "$LOGS_FILE_PATH")

echo "Installing internet-speed monitor..."

echo "Installing dependencies..."
sudo apt update
sudo apt install -y curl git rsync python3.10-venv

echo "Installing Ookla speedtest CLI..."
curl --fail --silent --show-error --location https://packagecloud.io/install/repositories/ookla/speedtest-cli/script.deb.sh | sudo bash
sudo apt install -y speedtest

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
if [ -f "$REPO_DIR/requirements.txt" ] && [ -d "$REPO_DIR/src" ] && [ -d "$REPO_DIR/systemd" ]; then
    echo "Using repository at $REPO_DIR..."
else
    echo "Downloading the latest repository..."
    if [ -z "${REPOSITORY_URL:-}" ]; then
        echo "REPOSITORY_URL must be set when install.sh is not run from a repository checkout" >&2
        exit 1
    fi
    REPO_DIR=$(mktemp -d /tmp/internet-speed-repo.XXXXXX)
    trap 'rm -rf "$REPO_DIR"' EXIT
    git clone --depth 1 "$REPOSITORY_URL" "$REPO_DIR"
fi

echo "Creating internet-speed user..."
if id "internet-speed" &>/dev/null; then
    echo "User internet-speed already exists, skipping..."
else
    sudo useradd --system --create-home --home-dir /opt/internet-speed --shell /bin/bash internet-speed
fi

echo "Stopping existing service, if present..."
sudo systemctl stop internet-speed 2>/dev/null || true

echo "Copying files to /opt/internet-speed..."
sudo mkdir -p /opt/internet-speed
# Keep machine-specific configuration and the virtual environment across updates.
sudo rsync -a --delete --exclude='/.env' --exclude='/venv/' "$REPO_DIR/" /opt/internet-speed/
sudo chown -R internet-speed:internet-speed /opt/internet-speed

echo "Setting up Python virtual environment..."
cd /opt/internet-speed
if [ ! -x /opt/internet-speed/venv/bin/python ]; then
    sudo -u internet-speed python3 -m venv /opt/internet-speed/venv
fi
sudo -u internet-speed /opt/internet-speed/venv/bin/pip install -r /opt/internet-speed/requirements.txt

echo "Creating log directory at $LOGS_DIR..."
sudo mkdir -p "$LOGS_DIR"
sudo chown internet-speed:internet-speed "$LOGS_DIR"

if [ ! -f /opt/internet-speed/.env ]; then
    echo "Creating .env file..."
    sudo tee /opt/internet-speed/.env > /dev/null <<EOF
LOGS_FILE_PATH=$LOGS_FILE_PATH
HTTP_DOMAINS=$HTTP_DOMAINS
DNS_DOMAINS=$DNS_DOMAINS
EOF
    sudo chown internet-speed:internet-speed /opt/internet-speed/.env
else
    echo "Keeping existing .env configuration..."
fi

echo "Installing systemd service..."
sudo cp /opt/internet-speed/systemd/internet-speed.service.template /etc/systemd/system/internet-speed.service

echo "Starting service..."
sudo systemctl daemon-reload
sudo systemctl enable internet-speed
sudo systemctl restart internet-speed

echo "Installation complete!"
