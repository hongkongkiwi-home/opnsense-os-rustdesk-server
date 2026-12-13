# OPNsense RustDesk Server (`os-rustdesk-server`)

OPNsense plugin for managing a self-hosted **RustDesk** ID/rendezvous (`hbbs`) and relay (`hbbr`) server directly on OPNsense, backed by FreeBSD's native `rustdesk-server` package.

- **Native OPNsense integration**: Lives under **Services → RustDesk Server** with settings stored in `/conf/config.xml`, RBAC ACL (`page-services-rustdesk`), and a dashboard widget (`RustDesk`).
- **No custom daemon**: Supervises FreeBSD's `/usr/local/bin/hbbs` and `/usr/local/bin/hbbr` binaries as the unprivileged `rustdesk` user.
- **Built-in installer**: Fetches the official FreeBSD `net/rustdesk-server` `.pkg` matching the running ABI without permanently enabling the FreeBSD pkg repo.
- **Operational checks**: Shows live PID/RSS, version, public key (`id_ed25519.pub`), copyable client config, key rotation, live logs, and detects PF UDP redirects conflicting with `hbbs` (e.g. Hysteria2 port hopping).

## Quick Install

```sh
fetch -o - https://raw.githubusercontent.com/hongkongkiwi/opnsense-os-rustdesk-server/main/scripts/install.sh | sh
```

Or deploy from a local checkout:

```sh
sh scripts/deploy.sh root@192.168.30.1
```

## Required Firewall Rules (WAN)

| Port | Protocol | Service |
| :--- | :--- | :--- |
| `21115` | TCP | `hbbs` NAT type test |
| `21116` | TCP & UDP | `hbbs` ID registration & UDP hole-punching |
| `21117` | TCP | `hbbr` relay fallback |

Ports `21118` and `21119` (WebSocket/web client) are not needed for desktop/mobile clients and should remain closed unless required.

## Uninstall

```sh
sh scripts/uninstall.sh          # keeps /var/db/rustdesk-server keys & DB
sh scripts/uninstall.sh --purge  # also removes state, keys, and logs
```

## Development

```sh
find src tests -name '*.php' -print0 | xargs -0 -n1 php -l
php tests/php_unit_test.php
sh -n scripts/*.sh src/etc/rc.syshook.d/start/91-rustdesk src/opnsense/scripts/OPNsense/RustDesk/*.sh
sh scripts/build-pkg.sh
```

## License

BSD 2-Clause — see [LICENSE](LICENSE).
