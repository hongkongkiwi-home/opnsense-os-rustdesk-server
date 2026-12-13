#!/bin/sh
# Read logs for rustdesk-hbbs / rustdesk-hbbr from OPNsense syslog or legacy files.
set -eu

SOURCE="${1:-hbbs}"
LINES="${2:-100}"
case "$LINES" in
    ''|*[!0-9]*) LINES=100 ;;
esac
if [ "$LINES" -gt 500 ]; then
    LINES=500
fi

read_log() {
    tag="$1"
    legacy_file="$2"
    syslog_file="/var/log/rustdesk/latest.log"
    if [ ! -s "$syslog_file" ]; then
        syslog_file="$(ls -1t /var/log/rustdesk/rustdesk_*.log 2>/dev/null | head -n 1 || true)"
    fi
    if [ -n "$syslog_file" ] && [ -s "$syslog_file" ]; then
        grep -i "$tag" "$syslog_file" | tail -n "$LINES" || true
    elif [ -s "$legacy_file" ]; then
        tail -n "$LINES" "$legacy_file"
    elif [ -f /var/log/system/latest.log ]; then
        grep -i "$tag" /var/log/system/latest.log | tail -n "$LINES" || true
    fi
}

case "$SOURCE" in
    hbbs) read_log "rustdesk_hbbs\|hbbs" /var/log/rustdesk-hbbs.log ;;
    hbbr) read_log "rustdesk_hbbr\|hbbr" /var/log/rustdesk-hbbr.log ;;
    *)    read_log "rustdesk" /var/log/rustdesk-hbbs.log ;;
esac
