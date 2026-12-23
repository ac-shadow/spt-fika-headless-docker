#!/bin/sh
# Runs the Fika headless client in Wine.
set -eu

GAME_DIR=/game
LOG_FILE="${GAME_DIR}/BepInEx/LogOutput.log"
FIKA_CONFIG="${GAME_DIR}/BepInEx/config/com.fika.core.cfg"
WINE_READY="${WINEPREFIX}/.ready"

fail() {
    echo "[headless] ERROR: $1" >&2
    exit 1
}

[ -n "${SERVER_URL:-}" ] || fail "SERVER_URL is not set, e.g. https://192.168.1.10:6969"
[ -n "${PROFILE_ID:-}" ] || fail "PROFILE_ID is not set, use the id of a headless profile on the server"
[ -f "${GAME_DIR}/EscapeFromTarkov.exe" ] || fail "no game found, mount a patched SPT client to ${GAME_DIR}"
[ -f "${GAME_DIR}/BepInEx/plugins/Fika/Fika.Headless.dll" ] || fail "Fika.Headless.dll not found in BepInEx/plugins/Fika"

# Drop root
if [ "$(id -u)" = 0 ]; then
    chown -R "${PUID}:${PGID}" /data
    [ "$PUID" = 0 ] || exec gosu "${PUID}:${PGID}" "$0" "$@"
fi

[ -w "${GAME_DIR}/BepInEx" ] || fail "${GAME_DIR} is not writable for ${PUID}:${PGID}"

# Without this, Fika reports the public IP and the IP of the container
if [ -n "${FORCE_IP:-}" ]; then
    if grep -q '^Force IP =' "$FIKA_CONFIG" 2> /dev/null; then
        sed -i "s|^Force IP =.*|Force IP = ${FORCE_IP}|" "$FIKA_CONFIG"
    else
        mkdir -p "${FIKA_CONFIG%/*}"
        printf '\n[Network]\n\nForce IP = %s\n' "$FORCE_IP" >> "$FIKA_CONFIG"
    fi
fi

# Set HOME explicitly so gosu doesnt reset it
export HOME=/data

rm -f /tmp/.X99-lock
export DISPLAY=:99
Xvfb "$DISPLAY" -screen 0 1024x768x24 > /dev/null 2>&1 &

# Create or update the Wine prefix, without the Mono and Gecko prompts.
echo "[headless] Preparing the Wine prefix"
# Start over if the last run was stopped in between. Otherwise Wine would not repair the prefix
[ -f "$WINE_READY" ] || rm -rf "$WINEPREFIX"
rm -f "$WINE_READY"
WINEDLLOVERRIDES="mscoree,mshtml=" wineboot --init
wineserver --wait
touch "$WINE_READY"

# Show the BepInEx log in the container log, and keep the one of the last run
[ ! -f "$LOG_FILE" ] || mv -f "$LOG_FILE" "${LOG_FILE}.prev"
tail -n +1 -F "$LOG_FILE" 2> /dev/null &

echo "[headless] Starting with $(wine --version), connecting to ${SERVER_URL}"
cd "$GAME_DIR"
exec wine EscapeFromTarkov.exe -batchmode -nographics \
    "-token=${PROFILE_ID}" \
    "-config={'BackendUrl':'${SERVER_URL}','Version':'live','MatchingVersion':'live'}" \
    "$@"
