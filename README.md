# LOK macOS Remote Desktop (GitHub Actions)

This package is a **starter configuration**, not a permanent cloud Mac. It starts an
ephemeral GitHub-hosted macOS runner, joins it to your private Tailscale network,
and enables macOS VNC plus SSH. The workflow does not sign apps or log in to Apple.

## Files

- `.github/workflows/mac-remote.yml`: manually triggered remote Mac workflow.
- `configure.sh`: enables SSH and Apple Remote Desktop/VNC for the runner account.

## Required GitHub Actions Secrets

In the public repository, open **Settings → Secrets and variables → Actions → New repository secret**.
Never put these values directly in YAML or print them in workflow logs.

1. `TS_AUTHKEY`: a Tailscale **reusable, ephemeral auth key** tagged with `tag:ci`.
   Configure your Tailscale policy so only your own devices/users can reach the tagged
   runner on TCP ports 22 and 5900. Do not make the runner publicly reachable.
2. `VNC_PASSWORD`: exactly 8 characters. Legacy VNC authentication has an 8-character limit.
   Use a unique random password and do not reuse an account password.
3. `SSH_PUBLIC_KEY`: the public half of an SSH key generated in your iPhone SSH client.
   Put only the public key here. Keep the private key on the iPhone.

## iPhone connection

1. Install and sign in to Tailscale on the iPhone using the same tailnet.
2. Run **LOK macOS Remote Desktop** from the Actions tab.
3. Open the run log and find the private Tailscale IPv4 address.
4. In an iPhone VNC client, connect to `TAILSCALE_IP:5900`, enter the VNC secret.
5. In an SSH client, connect to `TAILSCALE_IP`, port `22`, username shown in the log,
   and select the matching private SSH key.

## Security and limits

- This is a temporary GitHub-hosted runner. It disappears when the workflow ends or reaches
  the 6-hour job limit.
- Tailscale is used instead of exposing VNC/SSH through a public ngrok URL.
- The runner is ephemeral. Files stored only on it disappear when the job ends.
- Do not add Apple ID passwords, P12 files, provisioning profiles, or signing secrets
  to this remote-desktop test.
- The workflow uses `xcode-27`, matching the runner label used by your existing test.
  If GitHub reports that this label is unavailable, change `runs-on` to a currently
  available macOS label in your account.
- The `tag:ci` tag must be permitted by your Tailscale ACL/grants.
- GitHub Actions minutes and runner availability are controlled by GitHub's current plan
  and policies. A public repository does not guarantee unlimited interactive desktop time.

## Important

This workflow is provided for review and manual installation. It has **not** been pushed
to your GitHub repository and has not been tested against your runner account.
