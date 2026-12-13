# AGENTS.md — OPNsense RustDesk Server (`os-rustdesk-server`)

## Architecture
- **OPNsense MVC Plugin (`src/opnsense/mvc/`):** PHP 8 + Volt + XML models under `OPNsense\RustDesk` (`Overview`, `Settings`, `Logs`), RBAC ACL `page-services-rustdesk`, and Dashboard Widget (`RustDesk`).
- **Scripts (`src/opnsense/scripts/OPNsense/RustDesk/`):** ABI-aware FreeBSD `net/rustdesk-server` `.pkg` installer, key rotation with backup, live status/RSS/port inspection, and PF UDP redirect conflict detector.
- **Syslog (`src/opnsense/service/templates/OPNsense/Syslog/local/rustdesk.conf`):** Routes `hbbs`/`hbbr` logs to `/var/log/rustdesk/rustdesk_YYYYMMDD.log`.

## Commands
```sh
# PHP syntax & unit tests
find src tests -name '*.php' -print0 | xargs -0 -n1 php -l
php tests/php_unit_test.php

# Deploy to OPNsense over SSH
sh scripts/deploy.sh root@192.168.30.1

# Build native FreeBSD .pkg (on FreeBSD/OPNsense)
sh scripts/build-pkg.sh
```

## Non-Obvious Invariants
- **Unprivileged execution:** `hbbs` and `hbbr` must run as `rustdesk` with `HOME=/var/db/rustdesk-server`.
- **Security:** Keep `-k _` enforced by default and strictly reject shell metacharacters in `extra_*_args`.
- **Never permanently enable FreeBSD pkg repo:** `install_server.sh` fetches the matching ABI `.pkg` directly without leaving `FreeBSD.conf` enabled on OPNsense.
