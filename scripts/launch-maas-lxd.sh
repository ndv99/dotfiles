#!/usr/bin/env bash
# Launch a resolute LXD container running MAAS (latest/edge) backed by
# the newest stable maas-test-db, then create an admin user.
#
# Usage: launch-maas-lxd.sh [container-name]
set -euo pipefail

CONTAINER="${1:-maas-$(date +%Y%m%d-%H%M%S)}"
IMAGE="ubuntu:resolute"
MAAS_CHANNEL="latest/edge"
ADMIN_USER="admin"
ADMIN_PASS="test"
ADMIN_EMAIL="admin@example.com"

run() { lxc exec "$CONTAINER" --force-noninteractive -- "$@"; }

# maas-test-db has no latest/stable channel, so pick the newest X.Y/stable track.
latest_stable_channel() {
    curl -fsSL -H 'Snap-Device-Series: 16' "https://api.snapcraft.io/v2/snaps/info/$1" |
        python3 -c '
import json, sys
chans = {c["channel"]["track"] for c in json.load(sys.stdin)["channel-map"]
         if c["channel"]["risk"] == "stable"}
tracks = sorted((t for t in chans if t != "latest"),
                key=lambda t: [int(x) for x in t.split(".")])
print(f"{tracks[-1]}/stable" if tracks else "latest/stable")
'
}

TEST_DB_CHANNEL="$(latest_stable_channel maas-test-db)"

echo ">> Launching container '$CONTAINER' from $IMAGE"
lxc launch "$IMAGE" "$CONTAINER"

echo ">> Waiting for container to finish booting"
run cloud-init status --wait >/dev/null || true
run snap wait system seed.loaded

echo ">> Waiting for an IPv4 address"
IP=""
for _ in $(seq 1 60); do
    IP="$(run ip -4 -o addr show scope global | awk '{split($4, a, "/"); print a[1]; exit}')"
    [[ -n "$IP" ]] && break
    sleep 2
done
if [[ -z "$IP" ]]; then
    echo "!! Container did not get an IPv4 address" >&2
    exit 1
fi

echo ">> Installing maas-test-db ($TEST_DB_CHANNEL) and maas ($MAAS_CHANNEL)"
run snap install maas-test-db --channel="$TEST_DB_CHANNEL"
run snap install maas --channel="$MAAS_CHANNEL"

echo ">> Initialising MAAS"
run maas init region+rack \
    --database-uri maas-test-db:/// \
    --maas-url "http://${IP}:5240/MAAS"

echo ">> Creating admin user '$ADMIN_USER'"
run maas createadmin \
    --username "$ADMIN_USER" \
    --password "$ADMIN_PASS" \
    --email "$ADMIN_EMAIL"

MAAS_URL="http://${IP}:5240/"
echo
echo "MAAS is ready in container '$CONTAINER'"
echo "  URL:      $MAAS_URL"
echo "  Username: $ADMIN_USER"
echo "  Password: $ADMIN_PASS"
