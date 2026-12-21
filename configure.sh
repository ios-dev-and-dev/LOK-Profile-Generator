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

sudo "${KICKSTART}" \
  -activate \
  -configure \
  -access -on \
  -users "${RUNNER_USER}" \
  -privs -all \
  -clientopts -setvnclegacy -vnclegacy yes \
  -setvncpw "${VNC_PASSWORD}" \
  -restart -agent

echo "macOS VNC and SSH services have been configured."
echo "No Apple ID login or code-signing credentials are used by this workflow."
