
#!/bin/bash
set -euo pipefail

: "${VNC_PASSWORD:?Missing VNC_PASSWORD secret}"

if [[ ${#VNC_PASSWORD} -ne 8 ]]; then
  echo "VNC_PASSWORD must be exactly 8 characters."
  exit 1
fi

USER_NAME="$(/usr/bin/stat -f '%Su' /dev/console)"
if [[ -z "$USER_NAME" || "$USER_NAME" == "root" ]]; then
  USER_NAME="$(/usr/bin/id -un)"
fi

echo "macOS GUI user: $USER_NAME"

KICKSTART="/System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart"

if [[ ! -x "$KICKSTART" ]]; then
  echo "ERROR: Remote Management utility unavailable."
  exit 1
fi

echo "Enabling macOS Remote Management..."

sudo "$KICKSTART" \
  -activate \
  -configure \
  -access -on \
  -users "$USER_NAME" \
  -privs -all \
  -clientopts -setvnclegacy -vnclegacy yes \
  -setvncpw -vncpw "$VNC_PASSWORD" \
  -restart -agent

echo "Checking VNC port..."

for attempt in {1..30}; do
  if /usr/bin/nc -z 127.0.0.1 5900 2>/dev/null; then
    echo "VNC_READY=true"
    break
  fi
  sleep 2
done

if ! /usr/bin/nc -z 127.0.0.1 5900 2>/dev/null; then
  echo "ERROR: VNC port 5900 is not listening."
  exit 1
fi

echo "Checking macOS GUI..."

if /usr/bin/pgrep -x WindowServer >/dev/null; then
  echo "WINDOWSERVER=true"
else
  echo "WINDOWSERVER=false"
fi

echo "GUI configuration completed."
