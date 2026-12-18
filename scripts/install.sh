#!/bin/sh
# 1-line installer for os-rustdesk-server on OPNsense (run as root).
set -eu

REPO_URL="${RUSTDESK_PLUGIN_REPO_URL:-https://github.com/hongkongkiwi-selfhosted/opnsense-os-rustdesk-server}"
TMPDIR="$(mktemp -d /tmp/rustdesk-plugin-install.XXXXXX)"
trap 'rm -rf "$TMPDIR"' EXIT

echo "==> Downloading opnsense-os-rustdesk-server..."
fetch -o "$TMPDIR/src.tar.gz" "${REPO_URL}/archive/refs/heads/main.tar.gz"
tar -xzf "$TMPDIR/src.tar.gz" -C "$TMPDIR"
SRC_DIR="$(find "$TMPDIR" -maxdepth 1 -type d -name 'opnsense-os-rustdesk-server-*' | head -n 1)"
if [ -z "$SRC_DIR" ]; then
    echo "ERROR: failed to extract source archive" >&2
    exit 1
fi

echo "==> Copying plugin files to /usr/local/..."
cp -R "$SRC_DIR/src/etc" "$SRC_DIR/src/opnsense" /usr/local/
chmod 0755 /usr/local/etc/rc.d/os_rustdesk_hbbs \
           /usr/local/etc/rc.d/os_rustdesk_hbbr \
           /usr/local/etc/rc.syshook.d/start/91-rustdesk \
           /usr/local/opnsense/scripts/OPNsense/RustDesk/*

if [ ! -x /usr/local/bin/hbbs ] || [ ! -x /usr/local/bin/hbbr ]; then
    echo "==> Installing FreeBSD rustdesk-server binary package..."
    /usr/local/opnsense/scripts/OPNsense/RustDesk/install_server.sh
fi

if [ -f /usr/local/etc/rc.d/configd ]; then
    /usr/local/etc/rc.d/configd restart
fi
if [ -f /usr/local/opnsense/mvc/script/run_migrations.php ]; then
    /usr/local/opnsense/mvc/script/run_migrations.php OPNsense/RustDesk
fi
if [ -x /usr/local/sbin/configctl ]; then
    /usr/local/sbin/configctl template reload OPNsense/RustDesk >/dev/null 2>&1 || true
    /usr/local/sbin/configctl template reload OPNsense/Syslog >/dev/null 2>&1 || true
    /usr/local/sbin/configctl syslog reload >/dev/null 2>&1 || true
fi
if [ -f /usr/local/etc/rc.configure_plugins ]; then
    /usr/local/etc/rc.configure_plugins POST_INSTALL
fi
/usr/local/etc/rc.syshook.d/start/91-rustdesk >/dev/null 2>&1 || true

echo "==> os-rustdesk-server installed! Open OPNsense GUI -> Services -> RustDesk Server"
