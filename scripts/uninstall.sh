#!/bin/sh
# Cleanly uninstall os-rustdesk-server from OPNsense.
# Usage: sh scripts/uninstall.sh [--purge]
set -eu

PURGE=0
if [ "${1:-}" = "--purge" ]; then
    PURGE=1
fi

echo "==> Stopping rustdesk-hbbs and rustdesk-hbbr..."
[ -x /usr/local/etc/rc.d/os_rustdesk_hbbs ] && /usr/local/etc/rc.d/os_rustdesk_hbbs stop </dev/null >/dev/null 2>&1 || true
[ -x /usr/local/etc/rc.d/os_rustdesk_hbbr ] && /usr/local/etc/rc.d/os_rustdesk_hbbr stop </dev/null >/dev/null 2>&1 || true
[ -x /usr/local/etc/rc.d/rustdesk-hbbs ] && /usr/local/etc/rc.d/rustdesk-hbbs stop </dev/null >/dev/null 2>&1 || true
[ -x /usr/local/etc/rc.d/rustdesk-hbbr ] && /usr/local/etc/rc.d/rustdesk-hbbr stop </dev/null >/dev/null 2>&1 || true

echo "==> Removing plugin files..."
rm -f /etc/rc.conf.d/rustdesk_hbbs /etc/rc.conf.d/rustdesk_hbbr
rm -f /usr/local/etc/rc.d/os_rustdesk_hbbs /usr/local/etc/rc.d/os_rustdesk_hbbr
rm -f /usr/local/etc/rc.syshook.d/start/91-rustdesk
rm -f /usr/local/etc/inc/plugins.inc.d/rustdesk.inc
rm -f /usr/local/opnsense/version/rustdesk-server
rm -f /usr/local/opnsense/service/conf/actions.d/actions_rustdesk.conf
rm -rf /usr/local/opnsense/service/templates/OPNsense/RustDesk
rm -f /usr/local/opnsense/service/templates/OPNsense/Syslog/local/rustdesk.conf
rm -f /usr/local/opnsense/www/js/widgets/RustDesk.js
rm -f /usr/local/opnsense/www/js/widgets/Metadata/RustDesk.xml
rm -rf /usr/local/opnsense/mvc/app/models/OPNsense/RustDesk
rm -rf /usr/local/opnsense/mvc/app/controllers/OPNsense/RustDesk
rm -rf /usr/local/opnsense/mvc/app/views/OPNsense/RustDesk
rm -rf /usr/local/opnsense/mvc/app/library/OPNsense/RustDesk
rm -rf /usr/local/opnsense/scripts/OPNsense/RustDesk

if [ "$PURGE" -eq 1 ]; then
    echo "==> Purging state, keys, and logs (/var/db/rustdesk-server, /var/log/rustdesk*, /var/log/rustdesk-*.log)..."
    rm -rf /var/db/rustdesk-server /var/log/rustdesk /var/log/rustdesk-hbbs.log /var/log/rustdesk-hbbr.log
fi

echo "==> Flushing OPNsense plugin & menu caches..."
[ -f /usr/local/etc/rc.d/configd ] && /usr/local/etc/rc.d/configd restart >/dev/null 2>&1 || true
[ -f /usr/local/etc/rc.configure_plugins ] && /usr/local/etc/rc.configure_plugins POST_DEINSTALL >/dev/null 2>&1 || true
echo "==> os-rustdesk-server uninstalled."
