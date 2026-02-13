#!/usr/bin/env bash
##Start a Node.js application
## https://node-envvars-artifact.s3.eu-west-2.amazonaws.com/bootcamp-node-envvars-project-1.0.0.tgz

set -euo pipefail

APP_USER="myapp"
APP_DIR="/home/myapp"
APP_ENTRY="server.js"
PORT="3000"
LOG_DIR="/home/myapp/logs"
LOG_FILE="$LOG_DIR/myapp.log"

if [[ -z "$1" ]]; then
    echo "Usage: $0 <link to download the targz application>"
    exit 1
fi

if [[ "$(id -u)" -ne 0 ]]; then
    echo "Please run as root"
    exit 1
fi

if ! id "$APP_USER" >/dev/null 2>&1; then
  echo "Creating service user: $APP_USER"
  useradd --system --shell /usr/sbin/nologin "$APP_USER"
else
  echo "Service user $APP_USER already exists."
fi

# Check if node is installed
if ! command -v npm >/dev/null 2>&1 || ! command -v node >/dev/null 2>&1; then
    echo "Node.js or npm is not installed. Installation is in progress..."
    apt update >/dev/null 2>&1 && apt install -y npm nodejs >/dev/null 2>&1
    if ! command -v npm >/dev/null 2>&1 || ! command -v node >/dev/null 2>&1; then
        echo "Node.js or npm installation failed. Please check the error messages above."
    else
        echo "Node.js and npm were successfully installed."
    fi
else
    echo "Node.js and npm are already installed."
fi

# echo "Downloading and extracting the Node.js application..."
# curl -s -o - "$1" | tar xzf - -C "$APP_DIR" --strip-components=1

# ---- deploy app into /opt/myapp ----
echo "Downloading and extracting the Node.js application..."
rm -rf "$APP_DIR"/*
curl -fsSL "$1" | tar xzf - -C "$APP_DIR" --strip-components=1

# The archive likely contains "package/" directory. Validate.
if [[ ! -f "$APP_DIR/server.js" ]]; then
  echo "Expected '$APP_DIR/package' directory not found after extraction."
  echo "Contents:"
  ls -la "$APP_DIR" || true
  exit 1
fi

chown -R "$APP_USER":"$APP_USER" "$APP_DIR"

sudo -u "$APP_USER" bash -c "cd $APP_DIR && npm install --silent && LOG_DIR=$LOG_DIR APP_ENV=dev DB_USER=myuser DB_PWD=mysecret node server.js" &

if pgrep -f "node server.js" >/dev/null; then
  echo "Node.js application is running in the background."
else
  echo "Node.js application is NOT running."
fi

if ss -ltn | grep -q ':3000 '; then
  echo "Node.js server is listening on port 3000."
else
  echo "Node.js server is NOT listening on port 3000."
fi