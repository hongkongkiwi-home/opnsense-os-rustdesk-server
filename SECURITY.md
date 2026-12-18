# Security Policy

## Reporting a Vulnerability

Please report security issues privately via GitHub Security Advisories at
https://github.com/hongkongkiwi-selfhosted/opnsense-os-rustdesk-server/security/advisories.

## Security Notes

- Always keep **Require Key (`-k _`)** enabled so unauthorized clients cannot abuse `hbbr` as an open relay.
- Never expose `id_ed25519` (private key); distribute only `id_ed25519.pub`.
- Run `hbbs` and `hbbr` under the unprivileged `rustdesk` user (default in FreeBSD's `rustdesk-server` package).
