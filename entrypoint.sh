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

# Private ranges cover the container network that Traefik uses; the rest are
# Cloudflare's published ranges (https://www.cloudflare.com/ips/).
default_proxies="10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,173.245.48.0/20,103.21.244.0/22,103.22.200.0/22,103.31.4.0/22,141.101.64.0/18,108.162.192.0/18,190.93.240.0/20,188.114.96.0/20,197.234.240.0/22,198.41.128.0/17,162.158.0.0/15,104.16.0.0/13,104.24.0.0/14,172.64.0.0/13,131.0.72.0/22,2400:cb00::/32,2606:4700::/32,2803:f800::/32,2405:b500::/32,2405:8100::/32,2a06:98c0::/29,2c0f:f248::/32"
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
