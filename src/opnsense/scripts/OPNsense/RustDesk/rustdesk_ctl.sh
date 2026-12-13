#!/bin/sh
# Control script for OPNsense os-rustdesk-server plugin.
set -eu

ACTION="${1:-status}"
HBBS_RC="/usr/local/etc/rc.d/os_rustdesk_hbbs"
[ -x "$HBBS_RC" ] || HBBS_RC="/usr/local/etc/rc.d/rustdesk-hbbs"
HBBR_RC="/usr/local/etc/rc.d/os_rustdesk_hbbr"
[ -x "$HBBR_RC" ] || HBBR_RC="/usr/local/etc/rc.d/rustdesk-hbbr"
HBBS_BIN="/usr/local/bin/hbbs"
HBBR_BIN="/usr/local/bin/hbbr"

read_cfg_val() {
    key="$1"
    default="$2"
    if [ -f /conf/config.xml ] && command -v python3 >/dev/null 2>&1; then
        python3 - "$key" "$default" <<'PY'
import sys, xml.etree.ElementTree as ET
key, default = sys.argv[1], sys.argv[2]
try:
    root = ET.parse("/conf/config.xml").getroot()
    el = root.find(f"./OPNsense/RustDesk/general/{key}")
    print((el.text or "").strip() if el is not None and el.text is not None else default)
except Exception:
    print(default)
PY
    else
        echo "$default"
    fi
}

svc_cmd() {
    rc="$1"
    cmd="$2"
    if [ -x "$rc" ]; then
        "$rc" "$cmd" </dev/null >/dev/null 2>&1 || return $?
    else
        return 1
    fi
}

reconfigure() {
    if [ -x /usr/local/sbin/configctl ]; then
        /usr/local/sbin/configctl template reload OPNsense/RustDesk >/dev/null 2>&1 || true
    fi
    enabled="$(read_cfg_val enabled 0)"
    hbbs_en="$(read_cfg_val hbbs_enabled 1)"
    hbbr_en="$(read_cfg_val hbbr_enabled 1)"
    if [ "$enabled" = "1" ] && [ "$hbbr_en" = "1" ]; then
        svc_cmd "$HBBR_RC" restart || svc_cmd "$HBBR_RC" start || true
    else
        svc_cmd "$HBBR_RC" stop || true
    fi
    if [ "$enabled" = "1" ] && [ "$hbbs_en" = "1" ]; then
        svc_cmd "$HBBS_RC" restart || svc_cmd "$HBBS_RC" start || true
    else
        svc_cmd "$HBBS_RC" stop || true
    fi
    echo '{"ok":true,"action":"reconfigure"}'
}

emit_stats() {
    data_dir="$(read_cfg_val data_dir /var/db/rustdesk-server)"
    relay_host="$(read_cfg_val relay_host '')"
    hbbs_port="$(read_cfg_val hbbs_port 21116)"
    hbbr_port="$(read_cfg_val hbbr_port 21117)"
    require_key="$(read_cfg_val require_key 1)"
    DATA_DIR="$data_dir" RELAY_HOST="$relay_host" HBBS_PORT="$hbbs_port" HBBR_PORT="$hbbr_port" REQUIRE_KEY="$require_key" python3 - <<'PY'
import base64, json, os, re, subprocess

def run(cmd):
    try:
        return subprocess.check_output(cmd, stderr=subprocess.DEVNULL, text=True).strip()
    except Exception:
        return ""

def pid_info(pidfile):
    try:
        pid = int(open(pidfile).read().strip())
    except Exception:
        return False, None, 0
    out = run(["ps", "-o", "rss=", "-p", str(pid)])
    if not out:
        return False, None, 0
    try:
        return True, pid, int(out.strip())
    except Exception:
        return True, pid, 0

hbbs_bin = "/usr/local/bin/hbbs"
hbbr_bin = "/usr/local/bin/hbbr"
installed = os.path.isfile(hbbs_bin) and os.path.isfile(hbbr_bin)
hbbs_ver = run([hbbs_bin, "--version"]) if os.path.isfile(hbbs_bin) else ""
hbbs_running, hbbs_pid, hbbs_rss = pid_info("/var/run/rustdesk_hbbs.pid")
hbbr_running, hbbr_pid, hbbr_rss = pid_info("/var/run/rustdesk_hbbr.pid")

data_dir = os.environ.get("DATA_DIR", "/var/db/rustdesk-server")
pubkey_path = os.path.join(data_dir, "id_ed25519.pub")
pubkey = ""
if os.path.isfile(pubkey_path):
    try:
        pubkey = open(pubkey_path).read().strip()
    except Exception:
        pubkey = ""

try:
    hbbs_port = int(os.environ.get("HBBS_PORT", "21116"))
except ValueError:
    hbbs_port = 21116
try:
    hbbr_port = int(os.environ.get("HBBR_PORT", "21117"))
except ValueError:
    hbbr_port = 21117

pf_nat = run(["pfctl", "-sn"]) + "\n" + run(["pfctl", "-a", "*", "-sn"])
conflict = False
for line in pf_nat.splitlines():
    if "rdr" not in line or "udp" not in line:
        continue
    m_range = re.search(r"port\s+(\d+):(\d+)", line)
    if m_range:
        lo, hi = int(m_range.group(1)), int(m_range.group(2))
        if lo <= hbbs_port <= hi:
            conflict = True
            break
    m_eq = re.search(r"port\s*=\s*(\d+)", line)
    if m_eq and int(m_eq.group(1)) == hbbs_port:
        conflict = True
        break

sock_out = run(["sockstat", "-46", "-l"])
target_ports = {hbbs_port - 1, hbbs_port, hbbr_port}
listening = set()
for line in sock_out.splitlines():
    if "hbbs" not in line and "hbbr" not in line:
        continue
    m = re.search(r"\b(tcp|udp)(?:46|4|6)?\s+\S+:(\d+)\b", line)
    if not m:
        continue
    proto = "tcp" if m.group(1) == "tcp" else "udp"
    p = int(m.group(2))
    if p in target_ports:
        listening.add(f"{p}/{proto}")
listening_ports = sorted(listening, key=lambda s: (int(s.split("/")[0]), s.split("/")[1]))

relay_host = os.environ.get("RELAY_HOST", "")
client_config_b64 = ""
if relay_host and pubkey:
    relay_addr = f"{relay_host}:{hbbr_port}" if hbbr_port != 21117 else relay_host
    id_addr = f"{relay_host}:{hbbs_port}" if hbbs_port != 21116 else relay_host
    payload = json.dumps({"host": id_addr, "relay": relay_addr, "key": pubkey}, separators=(",", ":"))
    client_config_b64 = base64.b64encode(payload.encode("utf-8")).decode("ascii")

print(json.dumps({
    "ok": True,
    "installed": installed,
    "hbbs_running": hbbs_running,
    "hbbr_running": hbbr_running,
    "hbbs_pid": hbbs_pid,
    "hbbr_pid": hbbr_pid,
    "hbbs_rss_kb": hbbs_rss,
    "hbbr_rss_kb": hbbr_rss,
    "hbbs_version": hbbs_ver,
    "public_key": pubkey,
    "relay_host": relay_host,
    "hbbs_port": hbbs_port,
    "hbbr_port": hbbr_port,
    "require_key": os.environ.get("REQUIRE_KEY", "1") == "1",
    "pf_udp_conflict": conflict,
    "listening_ports": listening_ports,
    "client_config_b64": client_config_b64,
}))
PY
}

rotate_key() {
    data_dir="$(read_cfg_val data_dir /var/db/rustdesk-server)"
    if [ ! -d "$data_dir" ]; then
        echo '{"ok":false,"error":"data_dir does not exist"}'
        exit 0
    fi
    svc_cmd "$HBBR_RC" stop || true
    svc_cmd "$HBBS_RC" stop || true
    ts="$(date +%s)"
    if [ -f "${data_dir}/id_ed25519" ]; then
        cp -p "${data_dir}/id_ed25519" "${data_dir}/id_ed25519.bak.${ts}"
        chmod 600 "${data_dir}/id_ed25519.bak.${ts}"
    fi
    if [ -f "${data_dir}/id_ed25519.pub" ]; then
        cp -p "${data_dir}/id_ed25519.pub" "${data_dir}/id_ed25519.pub.bak.${ts}"
    fi
    rm -f "${data_dir}/id_ed25519" "${data_dir}/id_ed25519.pub"
    svc_cmd "$HBBS_RC" start || true
    svc_cmd "$HBBR_RC" start || true
    sleep 1
    pubkey=""
    if [ -f "${data_dir}/id_ed25519.pub" ]; then
        pubkey="$(tr -d '\r\n' < "${data_dir}/id_ed25519.pub")"
    fi
    PUBKEY="$pubkey" python3 -c 'import json,os; print(json.dumps({"ok": bool(os.environ.get("PUBKEY")), "public_key": os.environ.get("PUBKEY","")}))'
}

case "$ACTION" in
    reconfigure)   reconfigure ;;
    start)         svc_cmd "$HBBR_RC" start || true; svc_cmd "$HBBS_RC" start || true; echo '{"ok":true}' ;;
    stop)          svc_cmd "$HBBS_RC" stop || true; svc_cmd "$HBBR_RC" stop || true; echo '{"ok":true}' ;;
    restart)       svc_cmd "$HBBR_RC" restart || true; svc_cmd "$HBBS_RC" restart || true; echo '{"ok":true}' ;;
    start_hbbs)    svc_cmd "$HBBS_RC" start; echo '{"ok":true}' ;;
    stop_hbbs)     svc_cmd "$HBBS_RC" stop; echo '{"ok":true}' ;;
    restart_hbbs)  svc_cmd "$HBBS_RC" restart; echo '{"ok":true}' ;;
    start_hbbr)    svc_cmd "$HBBR_RC" start; echo '{"ok":true}' ;;
    stop_hbbr)     svc_cmd "$HBBR_RC" stop; echo '{"ok":true}' ;;
    restart_hbbr)  svc_cmd "$HBBR_RC" restart; echo '{"ok":true}' ;;
    status)        emit_stats ;;
    stats)         emit_stats ;;
    rotatekey)     rotate_key ;;
    *)
        echo "{\"ok\":false,\"error\":\"unknown action: ${ACTION}\"}"
        exit 1
        ;;
esac
