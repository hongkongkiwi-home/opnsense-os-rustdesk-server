<div align="center">

<img src="docs/images/banner.png" alt="OPNsense RustDesk Server" width="100%" />

# OPNsense RustDesk Server (`os-rustdesk-server`)

**Native OPNsense plugin for managing a self-hosted RustDesk ID/rendezvous (`hbbs`) and relay (`hbbr`) server using FreeBSD's official `rustdesk-server` package.**

<p>
  <a href="https://github.com/hongkongkiwi-selfhosted/opnsense-os-rustdesk-server/actions/workflows/release.yml"><img src="https://github.com/hongkongkiwi-selfhosted/opnsense-os-rustdesk-server/actions/workflows/release.yml/badge.svg" alt="CI Status" /></a>
  <a href="https://github.com/hongkongkiwi-selfhosted/opnsense-os-rustdesk-server/releases/latest"><img src="https://img.shields.io/github/v/release/hongkongkiwi-selfhosted/opnsense-os-rustdesk-server?label=release" alt="Latest Release" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-BSD--2--Clause-blue.svg" alt="License: BSD-2-Clause" /></a>
  <img src="https://img.shields.io/badge/OPNsense-24%20%2F%2025%20%2F%2026-D94F00.svg" alt="OPNsense 24 / 25 / 26" />
  <img src="https://img.shields.io/badge/FreeBSD-14%20%2F%2015%20amd64-AB2B28.svg" alt="FreeBSD 14 / 15 amd64" />
  <img src="https://img.shields.io/badge/footprint-~20%20MB%20RSS-000000.svg?logo=rust" alt="Rust hbbs/hbbr ~20 MB RSS" />
</p>

<p>
  <a href="#features">Features</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#firewall-rules">Firewall</a> ·
  <a href="#coexistence--dynamic-dns">DDNS &amp; Coexistence</a> ·
  <a href="#client-setup">Client Setup</a> ·
  <a href="#troubleshooting">Troubleshooting</a> ·
  <a href="#uninstall">Uninstall</a>
</p>

</div>

---

## Screenshot

> Showcase visual illustrating the **Services → RustDesk Server → Overview** panel.

![OPNsense RustDesk Server Dashboard](docs/images/dashboard.png)

---

## Features

- **Native OPNsense citizen**: Lives under **Services → RustDesk Server** (`Overview`, `Settings`, `Logs`), persists settings in `/conf/config.xml`, respects RBAC ACLs (`page-services-rustdesk`), and includes a Dashboard Widget (`RustDesk`).
- **Lightweight native Rust binaries**: Supervises FreeBSD's official `/usr/local/bin/hbbs` and `/usr/local/bin/hbbr` as the unprivileged `rustdesk` user (~20 MB RSS total at idle, no external database).
- **ABI-aware installer**: `install_server.sh` fetches the matching `net/rustdesk-server` `.pkg` from `pkg.freebsd.org` (`latest`, falling back to `quarterly`) without permanently enabling the FreeBSD pkg repository.
- **Native OPNsense syslog**: Ships `rustdesk_syslog()` and `OPNsense/Syslog/local/rustdesk.conf` (`f_local_rustdesk`), writing structured logs to `/var/log/rustdesk/rustdesk_YYYYMMDD.log` with `HOME` scoped to the data directory.
- **Security & key management**: Enforces `-k _` by default (prevents open-relay abuse), validates `extra_*_args` against shell metacharacters, backs up existing `id_ed25519` keypairs on rotation, and exports a **Base64 client import string**.
- **Live diagnostics**: Reports PID, RSS, version, bound TCP/UDP listening ports, and detects **PF UDP redirect conflicts** covering `hbbs`'s UDP hole-punching port (such as Hysteria2 port hopping).
- **Advanced relay tuning**: Optional `ALWAYS_USE_RELAY=Y`, `SINGLE_BANDWIDTH`, `TOTAL_BANDWIDTH`, and `LIMIT_SPEED` controls for `hbbs`/`hbbr`.

---

## Architecture

```mermaid
flowchart LR
  Clients["Remote RustDesk Clients"] --> DNS["DDNS (DNS-only CNAME)\n& Split-Horizon LAN DNS"]
  DNS --> WAN["OPNsense WAN (PF)\n21115/tcp, 21116/tcp+udp, 21117/tcp"]
  WAN --> HBBS["hbbs (rustdesk user)\nID / Hole-Punching / -k _"]
  WAN --> HBBR["hbbr (rustdesk user)\nEncrypted Relay Fallback"]
  HBBS -.->|"P2P succeeds"| Direct["Direct Peer-to-Peer"]
  HBBS -.->|"P2P blocked"| HBBR
```

Both `hbbs` and `hbbr` store state in `/var/db/rustdesk-server` (`db_v2.sqlite3`, `id_ed25519`, `id_ed25519.pub`) and are started on boot via `/usr/local/etc/rc.syshook.d/start/91-rustdesk`.

---

## Installation

### Option A — Install via `opnsense-packages` Repository (Recommended)

`os-rustdesk-server` is published in the unified [`hongkongkiwi-selfhosted/opnsense-packages`](https://github.com/hongkongkiwi-selfhosted/opnsense-packages) package repository for native OPNsense installs and updates.

1. Add the repository once on OPNsense (SSH as `root`):

   ```sh
   fetch -o /tmp/bootstrap.sh https://github.com/hongkongkiwi-selfhosted/opnsense-packages/releases/latest/download/bootstrap.sh && sh /tmp/bootstrap.sh
   ```

2. Install `os-rustdesk-server` from **System → Firmware → Plugins** in the OPNsense Web UI, or via CLI:

   ```sh
   pkg install os-rustdesk-server
   ```

### Option B — Install `.pkg` from GitHub Releases

Download `os-rustdesk-server-<version>.pkg` from [Releases](https://github.com/hongkongkiwi-selfhosted/opnsense-os-rustdesk-server/releases) and install on OPNsense:

```sh
pkg add -f os-rustdesk-server-1.1.1.pkg
```

### Option C — 1-Line Installer on OPNsense

```sh
fetch -o - https://raw.githubusercontent.com/hongkongkiwi-selfhosted/opnsense-os-rustdesk-server/main/scripts/install.sh | sh
```

### Option D — Deploy over SSH from macOS / Linux

```sh
sh scripts/deploy.sh root@192.168.30.1
```

### Option E — Build `.pkg` on FreeBSD / OPNsense

```sh
sh scripts/build-pkg.sh
# emits dist/os-rustdesk-server-1.1.1.pkg
```

If `hbbs`/`hbbr` are not yet installed after installing the plugin, open **Services → RustDesk Server → Overview** and click **Install rustdesk-server**.

---

## Firewall Rules

Add inbound `pass` rules on your WAN interface pointing to `(self)`:

| Port | Protocol | Service | Notes |
| :--- | :--- | :--- | :--- |
| `21115` | TCP | `hbbs` NAT type test | Required |
| `21116` | TCP & UDP | `hbbs` ID registration & UDP hole-punching | Required |
| `21117` | TCP | `hbbr` relay fallback | Required |
| `21118` / `21119` | TCP | WebSocket / web client | Optional — leave closed unless needed |

> Do not route `hbbs` or `hbbr` through an HTTP/L7 reverse proxy (HAProxy/Nginx). It breaks UDP hole-punching and forces sessions through `hbbr`.

---

## Coexistence & Dynamic DNS

- **Hysteria2 UDP port hopping (`os-stealth-tunnels`)**: If you use Hysteria2 UDP port hopping on `20000-50000`, PF will redirect `21116/UDP` to Hysteria2 and break `hbbs` hole-punching. Shift Hysteria2 port hopping to **`22000-50000`** in both the NAT/filter rules and `os-stealth-tunnels`. The plugin's Overview tab automatically flags active PF UDP redirect conflicts.
- **Dynamic DNS (Cloudflare / DDNS)**:
  - Verify your WAN IP is public (no CGNAT).
  - Create a **DNS-only (grey cloud)** `CNAME` (e.g. `rustdesk.opnsense.example.com → home.example.com`, TTL `300`).
  - Set **Public / DDNS Hostname** to that domain so `hbbs` advertises it via `-r <host>:<hbbr_port>`.
- **Split-horizon LAN DNS**: Add a local override (AdGuardHome rewrite or Unbound host override) pointing your RustDesk hostname to your OPNsense LAN IP, and optionally set **LAN Mask** (e.g. `192.168.30.0/24`) so local peers connect directly.

---

## Client Setup

Open **Services → RustDesk Server → Overview** and either copy the fields manually into **RustDesk → Settings → Network**:

- **ID Server:** `<your-ddns-hostname>` (default port `21116`)
- **Relay Server:** `<your-ddns-hostname>` (default port `21117`)
- **Key:** contents of `id_ed25519.pub`

Or copy **Client Import (Base64)** and paste it into RustDesk's **Import Server Config** button.

---

## Troubleshooting

- **Check service status & PF conflicts:**
  ```sh
  configctl rustdesk stats
  ```
- **Read live syslog output:**
  ```sh
  configctl rustdesk logs hbbs 50
  configctl rustdesk logs hbbr 50
  ```
- **Confirm listeners:**
  ```sh
  sockstat -46 -l | grep 2111
  ```
- **Key rotation recovery:** Rotating keys in the UI backs up the previous pair to `id_ed25519.bak.<timestamp>` and `id_ed25519.pub.bak.<timestamp>` inside the data directory (`chmod 600`).

---

## Development

```sh
find src tests -name '*.php' -print0 | xargs -0 -n1 php -l
php tests/php_unit_test.php
sh -n scripts/*.sh src/etc/rc.d/os_rustdesk_* src/etc/rc.syshook.d/start/91-rustdesk src/opnsense/scripts/OPNsense/RustDesk/*.sh
sh scripts/build-pkg.sh
```

Note: The GitHub repository uses Git's `sha256` object format; CI performs a native `git init --object-format=sha256` checkout.

---

## Uninstall

If installed via `opnsense-packages` or `pkg`, remove the package from **System → Firmware → Plugins** or via CLI (keeps `/var/db/rustdesk-server` keys & DB):

```sh
pkg delete os-rustdesk-server
```

For script/manual installs, or to remove state, keys, and logs as well:

```sh
sh scripts/uninstall.sh          # keeps /var/db/rustdesk-server keys & DB
sh scripts/uninstall.sh --purge  # also removes state, keys, and logs
```

## TrueNAS / Docker

Also packaged as a TrueNAS SCALE app in [`truenas-packages`](https://github.com/hongkongkiwi-selfhosted/truenas-packages/tree/main/apps/rustdesk-server), using the upstream `rustdesk/rustdesk-server` image.

## Related OPNsense Plugins

- **[`opnsense-packages`](https://github.com/hongkongkiwi-selfhosted/opnsense-packages)** — Unified FreeBSD/OPNsense `pkg` repository hosting `os-rustdesk-server` and related plugins.
- **[`os-stealth-tunnels`](https://github.com/hongkongkiwi-selfhosted/opnsense-os-stealth-tunnels)** — Unified OPNsense plugin & Rust daemon for VLESS+Reality, Hysteria2, AmneziaWG, residential exit-node failover, and self-service client management.
- **[`os-proxycheap`](https://github.com/hongkongkiwi-selfhosted/opnsense-os-proxycheap)** — Native OPNsense plugin & Rust daemon for Proxy-Cheap account sync, WAN IP whitelisting, and FreeBSD PF + Xray-core policy routing.

## License

BSD-2-Clause — see [LICENSE](LICENSE). For release notes, contribution guidelines, and security reporting, see [CHANGELOG.md](CHANGELOG.md), [CONTRIBUTING.md](CONTRIBUTING.md), and [SECURITY.md](SECURITY.md).
