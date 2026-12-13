# Changelog

## 1.0.0 - 2026-12-13

- Initial release of `os-rustdesk-server`.
- Native OPNsense MVC model, API, GUI (`Services → RustDesk Server`), ACL, templates, boot syshook, and dashboard widget.
- Manages FreeBSD `rustdesk-server` (`hbbs` and `hbbr`) with `-r`, `-k _`, `--mask`, custom ports, and extra args.
- Includes ABI-aware `install_server.sh`, PF UDP redirect conflict detection, key display/rotation, and live log viewer.
- Adds `build-pkg.sh`, `deploy.sh`, `install.sh`, `uninstall.sh`, PHP unit tests, and GitHub Actions CI.
