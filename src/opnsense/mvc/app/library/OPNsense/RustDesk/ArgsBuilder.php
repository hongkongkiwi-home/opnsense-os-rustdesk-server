<?php

namespace OPNsense\RustDesk;

class ArgsBuilder
{
    public static function validateRelayHost(string $host): bool
    {
        $host = trim($host);
        if ($host === '') {
            return true;
        }
        return (bool)preg_match('/^[A-Za-z0-9.\-:\[\]]{1,253}$/', $host);
    }

    public static function validateExtraArgs(string $args): bool
    {
        return (bool)preg_match('/^[A-Za-z0-9._,:\/=\- ]{0,256}$/', $args);
    }

    public static function buildClientConfigB64(string $host, int $hbbsPort, int $hbbrPort, string $pubKey): string
    {
        $host = trim($host);
        $pubKey = trim($pubKey);
        if ($host === '' || $pubKey === '') {
            return '';
        }
        $idAddr = $hbbsPort !== 21116 ? "{$host}:{$hbbsPort}" : $host;
        $relayAddr = $hbbrPort !== 21117 ? "{$host}:{$hbbrPort}" : $host;
        $json = json_encode(['host' => $idAddr, 'relay' => $relayAddr, 'key' => $pubKey], JSON_UNESCAPED_SLASHES);
        return $json === false ? '' : base64_encode($json);
    }

    public static function buildHbbsArgs(array $cfg): string
    {
        $relayHost = trim((string)($cfg['relay_host'] ?? ''));
        $hbbsPort = (int)($cfg['hbbs_port'] ?? 21116);
        $hbbrPort = (int)($cfg['hbbr_port'] ?? 21117);
        $requireKey = ((string)($cfg['require_key'] ?? '1')) === '1';
        $lanMask = trim((string)($cfg['lan_mask'] ?? ''));
        $extra = trim((string)($cfg['extra_hbbs_args'] ?? ''));

        $relayTarget = ($relayHost !== '' ? $relayHost : '127.0.0.1') . ':' . $hbbrPort;
        $parts = ['-r ' . $relayTarget];
        if ($hbbsPort > 0 && $hbbsPort !== 21116) {
            $parts[] = '-p ' . $hbbsPort;
        }
        if ($requireKey) {
            $parts[] = '-k _';
        }
        if ($lanMask !== '') {
            $parts[] = '--mask ' . $lanMask;
        }
        if ($extra !== '') {
            $parts[] = $extra;
        }
        return implode(' ', $parts);
    }

    public static function buildHbbrArgs(array $cfg): string
    {
        $hbbrPort = (int)($cfg['hbbr_port'] ?? 21117);
        $requireKey = ((string)($cfg['require_key'] ?? '1')) === '1';
        $extra = trim((string)($cfg['extra_hbbr_args'] ?? ''));

        $parts = [];
        if ($hbbrPort > 0 && $hbbrPort !== 21117) {
            $parts[] = '-p ' . $hbbrPort;
        }
        if ($requireKey) {
            $parts[] = '-k _';
        }
        if ($extra !== '') {
            $parts[] = $extra;
        }
        return implode(' ', $parts);
    }

    public static function detectUdpPortConflict(string $pfNatOutput, int $port): bool
    {
        foreach (preg_split('/\r?\n/', $pfNatOutput) ?: [] as $line) {
            if (strpos($line, 'rdr') === false || strpos($line, 'udp') === false) {
                continue;
            }
            if (preg_match('/port\s+(\d+):(\d+)/', $line, $m)) {
                $lo = (int)$m[1];
                $hi = (int)$m[2];
                if ($port >= $lo && $port <= $hi) {
                    return true;
                }
            }
            if (preg_match('/port\s*=\s*(\d+)/', $line, $m)) {
                if ((int)$m[1] === $port) {
                    return true;
                }
            }
        }
        return false;
    }
}
