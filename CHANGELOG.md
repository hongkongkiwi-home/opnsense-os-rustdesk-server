# Changelog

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
