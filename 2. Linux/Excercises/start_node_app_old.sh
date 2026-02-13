#!/usr/bin/env bash
##Start a Node.js application
## https://node-envvars-artifact.s3.eu-west-2.amazonaws.com/bootcamp-node-envvars-project-1.0.0.tgz

set -euo pipefail

APP_USER="myapp"
APP_DIR="/opt/myapp"
APP_ENTRY="server.js"
PORT="3000"
LOG_DIR="/var/log/myapp"
LOG_FILE="$LOG_DIR/myapp.log"
PID_FILE="/run/myapp.pid"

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
  useradd --system --no-create-home --shell /usr/sbin/nologin "$APP_USER"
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

mkdir -p "$APP_DIR" "$LOG_DIR" "$(dirname "$PID_FILE")"
chown -R "$APP_USER":"$APP_USER" "$APP_DIR" "$LOG_DIR"
chmod 0755 "$APP_DIR" "$LOG_DIR"

rm -rf "$APP_DIR"/*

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

# ---- stop previous instance if any ----
if [[ -f "$PID_FILE" ]]; then
  OLD_PID="$(cat "$PID_FILE" || true)"
  if [[ -n "${OLD_PID:-}" ]] && kill -0 "$OLD_PID" 2>/dev/null; then
    echo "Stopping existing app (PID $OLD_PID)..."
    kill "$OLD_PID" || true
    sleep 1
  fi
  rm -f "$PID_FILE"
fi

echo "Installing application dependencies (as $APP_USER)..."

# Environment variables should be set for the service user process, not only root shell.
APP_ENV="dev"
DB_USER="myuser"
DB_PWD="mysecret"

sudo -u "$APP_USER" -H bash -lc "
  set -euo pipefail
  export APP_ENV='$APP_ENV'
  export DB_USER='$DB_USER'
  export DB_PWD='$DB_PWD'
  cd '$APP_DIR'
  npm install --silent
"

echo "Starting Node.js application (as $APP_USER) in the background..."
sudo -u "$APP_USER" -H bash -lc "
  set -euo pipefail
  export APP_ENV='$APP_ENV'
  export DB_USER='$DB_USER'
  export DB_PWD='$DB_PWD'
  cd '$APP_DIR'
  nohup node '$APP_ENTRY' >> '$LOG_FILE' 2>&1 &
  echo \$! > '$PID_FILE'
"

# cd package || { echo "Failed to change directory to package. Exiting."; exit 1; }
# npm install --silent
# node server.js &

# ---- verify ----
NEW_PID="$(cat "$PID_FILE")"
if kill -0 "$NEW_PID" 2>/dev/null; then
  RUN_USER="$(ps -o user= -p "$NEW_PID" | xargs || true)"
  echo "Node.js application is running in the background. PID=$NEW_PID USER=$RUN_USER"
else
  echo "Node.js application is NOT running. Last logs:"
  tail -n 50 "$LOG_FILE" || true
  exit 1
fi

if ss -ltn | grep -q ":$PORT "; then
  echo "Node.js server is listening on port $PORT."
else
  echo "Node.js server is NOT listening on port $PORT yet. Check logs: $LOG_FILE"
fi

# if pgrep -f "node server.js" >/dev/null; then
#   echo "Node.js application is running in the background."
# else
#   echo "Node.js application is NOT running."
# fi

# if ss -ltn | grep -q ':3000 '; then
#   echo "Node.js server is listening on port 3000."
# else
#   echo "Node.js server is NOT listening on port 3000."
# fi