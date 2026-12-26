#!/bin/bash
set -euo pipefail

: "${VNC_PASSWORD:?Set the VNC_PASSWORD GitHub Secret}"
: "${SSH_PUBLIC_KEY:?Set the SSH_PUBLIC_KEY GitHub Secret}"

# Apple Remote Desktop's legacy VNC password is limited to 8 characters.
if [[ "${#VNC_PASSWORD}" -ne 8 ]]; then
  echo "VNC_PASSWORD must be exactly 8 characters for legacy VNC authentication." >&2
  exit 1
fi

RUNNER_USER="$(/usr/bin/whoami)"
RUNNER_HOME="$(/usr/bin/dscl . -read "/Users/${RUNNER_USER}" NFSHomeDirectory | awk '{print $2}')"
if [[ -z "${RUNNER_HOME}" || ! -d "${RUNNER_HOME}" ]]; then
  echo "Could not locate the runner user's home directory." >&2
  exit 1
fi

# Install the user's public SSH key. The private key stays on the iPhone.
SSH_DIR="${RUNNER_HOME}/.ssh"
mkdir -p "${SSH_DIR}"
chmod 700 "${SSH_DIR}"
printf '%s\n' "${SSH_PUBLIC_KEY}" > "${SSH_DIR}/authorized_keys"
chmod 600 "${SSH_DIR}/authorized_keys"
chown -R "${RUNNER_USER}:staff" "${SSH_DIR}"

# Enable the built-in macOS SSH server.
sudo /usr/sbin/systemsetup -setremotelogin on

# Enable Apple Remote Desktop / VNC access for the current runner account.
KICKSTART="/System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart"
if [[ ! -x "${KICKSTART}" ]]; then
  echo "Apple Remote Desktop kickstart utility was not found on this runner." >&2
  exit 1
fi

# kickstart requires the explicit -vncpw option after -setvncpw.
# Without it, the password is treated as an unexpected extra argument.
sudo "${KICKSTART}" \
  -activate \
  -configure \
  -access -on \
  -users "${RUNNER_USER}" \
  -privs -all \
  -clientopts -setvnclegacy -vnclegacy yes \
  -setvncpw -vncpw "${VNC_PASSWORD}" \
  -restart -agent

# Do not report success unless the VNC server is actually listening.
echo "Waiting for macOS VNC server on TCP 5900..."
for attempt in {1..30}; do
  if /usr/bin/nc -z 127.0.0.1 5900 >/dev/null 2>&1; then
    echo "VNC server is listening on TCP 5900."
    break
  fi
  sleep 2
done

if ! /usr/bin/nc -z 127.0.0.1 5900 >/dev/null 2>&1; then
  echo "VNC server did not start listening on TCP 5900." >&2
  echo "Recent Remote Management service status:" >&2
  /bin/launchctl list | /usr/bin/grep -i 'screensharing\|ard' || true
  exit 1
fi

echo "macOS VNC and SSH services have been configured and VNC is listening."
echo "No Apple ID login or code-signing credentials are used by this workflow."
