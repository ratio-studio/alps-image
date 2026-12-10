#!/bin/sh
# Writes the Alps config from the environment, then starts Alps.
# ALPS_LOGIN_KEY   (required, secret) Fernet key, keeps sign-ins across restarts
# ALPS_PUBLIC_HOST (required) the public host name, for example webmail.example.com
# ALPS_TRUSTED_PROXIES (optional) comma-separated CIDRs; defaults below
set -eu

fail() { echo "entrypoint: $1" >&2; exit 1; }

key="${ALPS_LOGIN_KEY:-}"
host="${ALPS_PUBLIC_HOST:-}"
[ -n "$key" ] || fail "ALPS_LOGIN_KEY is not set"
[ -n "$host" ] || fail "ALPS_PUBLIC_HOST is not set"
printf '%s' "$key" | grep -Eq '^[A-Za-z0-9_=+/-]{40,64}$' || fail "ALPS_LOGIN_KEY has an unexpected format"
printf '%s' "$host" | grep -Eq '^[a-z0-9]([a-z0-9.-]{0,251}[a-z0-9])?$' || fail "ALPS_PUBLIC_HOST is not a host name"

# Only our own container network (where Traefik runs) is trusted to forward
# addresses. Cloudflare is not listed here on purpose: patches/03 reads the
# visitor from CF-Connecting-IP when the forwarding hop is inside Cloudflare's
# published ranges, which are built into the binary.
default_proxies="10.0.0.0/8,172.16.0.0/12,192.168.0.0/16"
proxies="${ALPS_TRUSTED_PROXIES:-$default_proxies}"
printf '%s' "$proxies" | grep -Eq '^[0-9a-fA-F:./,]+$' || fail "ALPS_TRUSTED_PROXIES has an unexpected format"
proxies_toml=$(printf '%s' "$proxies" | sed 's/[^,][^,]*/"&"/g; s/,/, /g')

mkdir -p /tmp/alps/tmp
umask 077
sed -e "s|@@PUBLIC_HOST@@|$host|g" \
    -e "s|@@TRUSTED_PROXIES@@|$proxies_toml|g" \
    -e "s|@@LOGIN_KEY@@|$key|g" \
    /etc/alps/config.toml.tmpl > /tmp/alps/config.toml
unset ALPS_LOGIN_KEY key
# Read by patches/02: answer only https://$host, redirect or refuse the rest.
export ALPS_CANONICAL_HOST="$host"

exec /usr/local/bin/alps -config /tmp/alps/config.toml
