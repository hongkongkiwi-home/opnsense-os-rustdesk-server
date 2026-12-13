## Summary

-

## Verification

- [ ] `find src tests -name '*.php' -print0 | xargs -0 -n1 php -l`
- [ ] `php tests/php_unit_test.php`
- [ ] `sh -n scripts/*.sh src/etc/rc.d/os_rustdesk_* src/etc/rc.syshook.d/start/91-rustdesk src/opnsense/scripts/OPNsense/RustDesk/*.sh`
- [ ] Tested on OPNsense (if applicable)
