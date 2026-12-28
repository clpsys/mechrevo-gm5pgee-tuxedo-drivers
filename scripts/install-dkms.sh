#!/bin/bash
# Install the patched TUXEDO driver source with DKMS (non-Debian fallback).
set -euo pipefail

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo "Run as root: sudo $0" >&2
    exit 1
fi

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRCNAME="tuxedo-drivers-4.26.1+gm5pgee1"
VER="4.26.1+gm5pgee1"
SRC="$ROOT/src/$SRCNAME"
CONF="$ROOT/scripts/tuxedo-gm5pgee-modules.conf"

[ -d "$SRC" ] || { echo "Missing source directory: $SRC" >&2; exit 1; }
[ -f "$CONF" ] || { echo "Missing module list: $CONF" >&2; exit 1; }
command -v dkms >/dev/null 2>&1 || { echo "dkms not found; install dkms and kernel headers first" >&2; exit 1; }
command -v make >/dev/null 2>&1 || { echo "make not found; install build tools first" >&2; exit 1; }

install -d /usr/src
rm -rf "/usr/src/$SRCNAME"
cp -a "$SRC" "/usr/src/$SRCNAME"

if dkms status -m tuxedo-drivers -v "$VER" 2>/dev/null | grep -q .; then
    dkms remove -m tuxedo-drivers -v "$VER" --all || true
fi

dkms add -m tuxedo-drivers -v "$VER"
dkms build -m tuxedo-drivers -v "$VER" --force
dkms install -m tuxedo-drivers -v "$VER" --force

install -Dm644 "$CONF" /etc/modules-load.d/tuxedo-gm5pgee.conf

for module in tuxedo_keyboard uniwill_wmi tuxedo_nb02_nvidia_power_ctrl tuxedo_io; do
    modprobe "$module" || true
done

echo
echo "Installed tuxedo-drivers $VER."
echo "Secure Boot systems must have the DKMS signing key enrolled before the modules can load."
echo "Verify with: lsmod | grep -E 'tuxedo_io|uniwill_wmi|tuxedo_keyboard'"
