# alps-image

A small container image of [Alps](https://github.com/migadu/alps) webmail, pinned to release v1.2.1 and locked to Migadu (IMAP, SMTP, CalDAV and CardDAV). Users cannot pick another mail server.

- Image: `ghcr.io/ratio-studio/alps:v1.2.1-ratio.4` (no `latest` tag).
- Built from the upstream tag, checked against commit `54e7456`, plus four small patches in `patches/`:
  - `01` shows Migadu's default calendar as "Calendar" (display only).
  - `02` answers only `https://$ALPS_PUBLIC_HOST`: plain HTTP to that host is redirected, any other host or scheme gets 421, so the sign-in page is never served over HTTP or under another name.
  - `03` logs and rate-limits the real visitor behind Cloudflare: it reads `CF-Connecting-IP` only when the forwarding hop is inside Cloudflare's published ranges (built in, from https://www.cloudflare.com/ips/); for any other peer it uses the direct address.
  - `04` opens the message list newest first at every sign-in. Upstream saved the sort toggle in the account, so one click left the inbox oldest first for good; now the toggle lasts only for the session.
- Runs as a non-root user on port 1323, behind a TLS proxy. The config is written to `/tmp` at start, so the root filesystem can be read-only.

## Environment

| Variable | Required | What it is |
|---|---|---|
| `ALPS_LOGIN_KEY` | yes, secret | Fernet key. Keeps sign-ins across restarts. Changing it signs everyone out. |
| `ALPS_PUBLIC_HOST` | yes | Public host name, without `https://`. |
| `ALPS_TRUSTED_PROXIES` | no | Comma-separated CIDRs whose forwarded headers are trusted. Defaults to the private ranges only (the container network where the TLS proxy runs). Do not add Cloudflare here; patch `03` handles it. |

## Updating

1. Change `ALPS_VERSION` and `ALPS_COMMIT` in `Dockerfile` and `IMAGE_VERSION` in both `Dockerfile` and the workflow, for example `v1.2.2-ratio.1`.
2. Check that the patches still apply and that `go test -run '^TestRatio' . ./plugins/base` passes, and refresh the Cloudflare ranges in patch `03` if https://www.cloudflare.com/ips/ changed, then push to `main`. The workflow builds the new tag and refuses to overwrite an existing one.
3. Point the deployment at the new tag and redeploy.
