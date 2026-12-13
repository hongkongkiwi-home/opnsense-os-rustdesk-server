#!/usr/bin/env sh
# Deploy os-rustdesk-server plugin files to an OPNsense host over SSH.
# Usage: ./scripts/deploy.sh [root@192.168.30.1]
set -eu

HOST="${1:-root@192.168.30.1}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

CTL_DIR="$(mktemp -d /tmp/rustdesk-deploy.XXXXXX)"
CTL_SOCK="$CTL_DIR/ssh.sock"
SSH_OPTS="-o ControlMaster=auto -o ControlPath=$CTL_SOCK -o ControlPersist=60"
trap 'ssh -o ControlPath="$CTL_SOCK" -O exit "$HOST" >/dev/null 2>&1 || true; rm -rf "$CTL_DIR"' EXIT

echo "==> Syncing OPNsense plugin files to $HOST:/usr/local/ ..."
COPYFILE_DISABLE=1 tar --no-xattrs --no-mac-metadata --uid 0 --gid 0 --uname root --gname wheel -C "$REPO_ROOT/src" -cf - etc opnsense | \
    ssh $SSH_OPTS "$HOST" "tar --no-same-owner --no-same-permissions -C /usr/local -xf -"

echo "==> Setting permissions and registering plugin..."
ssh $SSH_OPTS "$HOST" /bin/sh <<'EOF'
chmod 0755 \
    /usr/local/etc/rc.d/os_rustdesk_hbbs \
    /usr/local/etc/rc.d/os_rustdesk_hbbr \
    /usr/local/etc/rc.syshook.d/start/91-rustdesk \
    /usr/local/opnsense/scripts/OPNsense/RustDesk/*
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
EOF

echo "==> Done! Open OPNsense GUI -> Services -> RustDesk Server"
