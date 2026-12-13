#!/bin/sh
# Read logs for rustdesk-hbbs / rustdesk-hbbr.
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
    file="$1"
    tag="$2"
    if [ -s "$file" ]; then
        tail -n "$LINES" "$file"
    elif [ -f /var/log/system/latest.log ]; then
        grep -i "$tag" /var/log/system/latest.log | tail -n "$LINES" || true
    fi
}

case "$SOURCE" in
    hbbs) read_log /var/log/rustdesk-hbbs.log "rustdesk_hbbs\|hbbs" ;;
    hbbr) read_log /var/log/rustdesk-hbbr.log "rustdesk_hbbr\|hbbr" ;;
    *)    read_log /var/log/rustdesk-hbbs.log "rustdesk" ;;
esac
