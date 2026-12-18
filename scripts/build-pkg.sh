#!/bin/sh
# Build a native FreeBSD/OPNsense .pkg archive (os-rustdesk-server-1.0.0.pkg).
# Run on FreeBSD/OPNsense (uses `pkg create`), or stage the package tree on macOS/Linux.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEFAULT_ABI="$(pkg config ABI 2>/dev/null || echo FreeBSD:15:amd64)"
ABI="${RUSTDESK_ABI:-${DEFAULT_ABI}}"
DEFAULT_VERSION="$(awk -F= '/^PLUGIN_VERSION/ {gsub(/[ \t]/, "", $2); print $2; exit}' "$REPO_ROOT/Makefile" 2>/dev/null || echo 1.0.0)"
VERSION="${RUSTDESK_PLUGIN_VERSION:-${DEFAULT_VERSION:-1.0.0}}"
STAGE="$REPO_ROOT/dist/pkg-stage"
OUT_DIR="$REPO_ROOT/dist"

rm -rf "$STAGE"
mkdir -p "$STAGE/usr/local" "$OUT_DIR"

cp -R "$REPO_ROOT/src/etc" "$REPO_ROOT/src/opnsense" "$STAGE/usr/local/"
chmod 0755 "$STAGE/usr/local/etc/rc.d/os_rustdesk_hbbs" \
           "$STAGE/usr/local/etc/rc.d/os_rustdesk_hbbr" \
           "$STAGE/usr/local/etc/rc.syshook.d/start/91-rustdesk" \
           "$STAGE/usr/local/opnsense/scripts/OPNsense/RustDesk/"* 2>/dev/null || true

(cd "$STAGE" && find usr -type f | sed 's|^|/|' | sort) > "$STAGE/plist"

cat >"$STAGE/+MANIFEST" <<EOF
name: "os-rustdesk-server"
version: "${VERSION}"
origin: "net/os-rustdesk-server"
categories: ["net"]
licenses: ["BSD2CLAUSE"]
comment: "RustDesk Self-Hosted ID/Rendezvous (hbbs) and Relay (hbbr) Server"
www: "https://github.com/hongkongkiwi-selfhosted/opnsense-os-rustdesk-server"
maintainer: "andy@starship.nexus"
prefix: "/"
abi: "${ABI}"
desc: "OPNsense plugin for managing a self-hosted RustDesk ID/rendezvous (hbbs) and relay (hbbr) server using FreeBSD's native rustdesk-server package."
scripts: {
  post-install: "if [ -f /usr/local/etc/rc.d/configd ]; then /usr/local/etc/rc.d/configd restart; fi\nif [ -f /usr/local/opnsense/mvc/script/run_migrations.php ]; then /usr/local/opnsense/mvc/script/run_migrations.php OPNsense/RustDesk; fi\nif [ -x /usr/local/sbin/configctl ]; then /usr/local/sbin/configctl template reload OPNsense/RustDesk >/dev/null 2>&1 || true; /usr/local/sbin/configctl template reload OPNsense/Syslog >/dev/null 2>&1 || true; /usr/local/sbin/configctl syslog reload >/dev/null 2>&1 || true; fi\nif [ -f /usr/local/etc/rc.configure_plugins ]; then /usr/local/etc/rc.configure_plugins POST_INSTALL; fi\n/usr/local/etc/rc.syshook.d/start/91-rustdesk >/dev/null 2>&1 || true"
  pre-deinstall: "[ -x /usr/local/etc/rc.d/os_rustdesk_hbbs ] && /usr/local/etc/rc.d/os_rustdesk_hbbs stop >/dev/null 2>&1 || true; [ -x /usr/local/etc/rc.d/os_rustdesk_hbbr ] && /usr/local/etc/rc.d/os_rustdesk_hbbr stop >/dev/null 2>&1 || true; [ -x /usr/local/etc/rc.d/rustdesk-hbbs ] && /usr/local/etc/rc.d/rustdesk-hbbs stop >/dev/null 2>&1 || true; [ -x /usr/local/etc/rc.d/rustdesk-hbbr ] && /usr/local/etc/rc.d/rustdesk-hbbr stop >/dev/null 2>&1 || true"
  post-deinstall: "if [ -f /usr/local/etc/rc.configure_plugins ]; then /usr/local/etc/rc.configure_plugins POST_DEINSTALL; fi"
}
EOF

if command -v pkg >/dev/null 2>&1 && [ "$(uname -s)" = "FreeBSD" ]; then
    pkg create -M "$STAGE/+MANIFEST" -r "$STAGE" -p "$STAGE/plist" -o "$OUT_DIR"
    ls -lh "$OUT_DIR/os-rustdesk-server-${VERSION}.pkg"
else
    echo "==> Staged FreeBSD package manifest & plist in $STAGE (run on FreeBSD with 'pkg create' to emit .pkg)"
fi
