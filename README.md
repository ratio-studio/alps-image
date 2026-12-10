# alps-image

A small container image of [Alps](https://github.com/migadu/alps) webmail, pinned to release v1.2.1 and locked to Migadu (IMAP, SMTP, CalDAV and CardDAV). Users cannot pick another mail server.

- Image: `ghcr.io/ratio-studio/alps:v1.2.1-ratio.1` (no `latest` tag).
- Built from the upstream tag, checked against commit `54e7456`, plus `patches/` (shows Migadu's default calendar as "Calendar").
- Runs as a non-root user on port 1323, behind a TLS proxy. The config is written to `/tmp` at start, so the root filesystem can be read-only.

## Environment

| Variable | Required | What it is |
|---|---|---|
| `ALPS_LOGIN_KEY` | yes, secret | Fernet key. Keeps sign-ins across restarts. Changing it signs everyone out. |
| `ALPS_PUBLIC_HOST` | yes | Public host name, without `https://`. |
| `ALPS_TRUSTED_PROXIES` | no | Comma-separated CIDRs whose forwarded headers are trusted. Defaults to private ranges plus Cloudflare. |

## Updating

1. Change `ALPS_VERSION` and `ALPS_COMMIT` in `Dockerfile` and `IMAGE_VERSION` in both `Dockerfile` and the workflow, for example `v1.2.2-ratio.1`.
2. Check that the patches still apply, then push to `main`. The workflow builds the new tag and refuses to overwrite an existing one.
3. Point the deployment at the new tag and redeploy.
