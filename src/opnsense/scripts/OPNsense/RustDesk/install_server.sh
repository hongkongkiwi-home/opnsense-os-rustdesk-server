#!/bin/sh
# Fetch and install the official FreeBSD rustdesk-server package matching the host ABI
# without permanently enabling the FreeBSD pkg repository (tries latest, then quarterly).
set -eu

ABI="$(pkg config ABI 2>/dev/null || echo 'FreeBSD:15:amd64')"
TMPDIR="$(mktemp -d /tmp/rustdesk-pkg.XXXXXX)"
trap 'rm -rf "$TMPDIR"' EXIT

if ! command -v python3 >/dev/null 2>&1; then
    echo '{"ok":false,"error":"python3 required to parse packagesite"}'
    exit 1
fi

SELECTED_URL=""
REPOPATH=""
for BRANCH in latest quarterly; do
    BASE_URL="https://pkg.freebsd.org/${ABI}/${BRANCH}"
    SITE_FILE="${TMPDIR}/packagesite-${BRANCH}.pkg"
    if ! fetch -q -o "$SITE_FILE" "${BASE_URL}/packagesite.pkg" 2>/dev/null; then
        continue
    fi
    CANDIDATE="$(tar -xOf "$SITE_FILE" packagesite.yaml 2>/dev/null | python3 -c '
import json, sys
for line in sys.stdin:
    if "\"name\":\"rustdesk-server\"" in line or "\"name\": \"rustdesk-server\"" in line:
        d = json.loads(line)
        print(d.get("repopath", ""))
        break
' || true)"
    if [ -n "$CANDIDATE" ]; then
        SELECTED_URL="$BASE_URL"
        REPOPATH="$CANDIDATE"
        break
    fi
done

if [ -z "$REPOPATH" ]; then
    echo "{\"ok\":false,\"error\":\"rustdesk-server not found in ${ABI} (latest or quarterly)\"}"
    exit 1
fi

PKG_FILE="${TMPDIR}/rustdesk-server.pkg"
fetch -q -o "$PKG_FILE" "${SELECTED_URL}/${REPOPATH}"
if pkg info -e rustdesk-server >/dev/null 2>&1; then
    pkg add -f "$PKG_FILE" >/dev/null 2>&1
else
    pkg add "$PKG_FILE" >/dev/null 2>&1
fi

VER="$(pkg query '%v' rustdesk-server 2>/dev/null || echo '')"
ABI="$ABI" VER="$VER" SRC="$SELECTED_URL" python3 -c 'import json,os; print(json.dumps({"ok":True,"abi":os.environ["ABI"],"version":os.environ["VER"],"source":os.environ["SRC"]}))'
