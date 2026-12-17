# Changelog

## 1.1.1 - 2026-12-14

- Rebuilt the FreeBSD package for the `FreeBSD:14:amd64` ABI.
- Pinned the CI FreeBSD VM to 14.2 so packages carry the `FreeBSD:14:amd64` ABI.

## 1.1.0 - 2026-12-13

- Set `HOME` to the configured data directory in `os_rustdesk_hbbs` and `os_rustdesk_hbbr` to silence `Failed to load config '/.config/rustdesk/RustDesk.toml'` warnings on startup.
- Added strict shell-safe validation masks for `extra_hbbs_args` and `extra_hbbr_args`.
- Added advanced tuning fields: `always_use_relay` (`ALWAYS_USE_RELAY`), `single_bandwidth` (`SINGLE_BANDWIDTH`), `total_bandwidth` (`TOTAL_BANDWIDTH`), and `limit_speed` (`LIMIT_SPEED`).
- Backed up `id_ed25519` and `id_ed25519.pub` with timestamps (`chmod 600`) on key rotation.
- Added live `listening_ports` and **Client Import (Base64)** export + Copy button to Overview.
- Updated `install_server.sh` to fall back to FreeBSD `quarterly` if `latest` fails or lacks `rustdesk-server`.
- Rewrote `README.md` with badges, Mermaid diagram, DDNS/coexistence guide, and troubleshooting; added `.github/` issue and PR templates.

## 1.0.1 - 2026-12-13

- Added native OPNsense syslog integration (`rustdesk_syslog()` hook + `/var/log/rustdesk/latest.log`).
- Added plugin-owned `os_rustdesk_hbbs` and `os_rustdesk_hbbr` rc.d scripts using `daemon -S -T` and `RUST_LOG=info` so logs appear in OPNsense Logs UI.
- Updated `ServiceController::statusAction()` to include `status: running|stopped`.
- Added action status feedback banner in the Overview/Settings UI.

## 1.0.0 - 2026-12-13

- Initial release of `os-rustdesk-server`.
- Native OPNsense MVC model, API, GUI (`Services → RustDesk Server`), ACL, templates, boot syshook, and dashboard widget.
- Manages FreeBSD `rustdesk-server` (`hbbs` and `hbbr`) with `-r`, `-k _`, `--mask`, custom ports, and extra args.
- Includes ABI-aware `install_server.sh`, PF UDP redirect conflict detection, key display/rotation, and live log viewer.
- Adds `build-pkg.sh`, `deploy.sh`, `install.sh`, `uninstall.sh`, PHP unit tests, and GitHub Actions CI.
