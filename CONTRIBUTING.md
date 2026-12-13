# Contributing

1. Run PHP lint, unit tests, and shell syntax checks before opening a PR:
   ```sh
   find src tests -name '*.php' -print0 | xargs -0 -n1 php -l
   php tests/php_unit_test.php
   sh -n scripts/*.sh src/etc/rc.syshook.d/start/91-rustdesk src/opnsense/scripts/OPNsense/RustDesk/*.sh
   ```
2. Keep plugin metadata, templates, and scripts compatible with OPNsense 24/25/26 (FreeBSD 14/15 `amd64`).
3. Never commit private keys (`id_ed25519`), `/conf/config.xml` backups, or `.pkg` build artifacts.
