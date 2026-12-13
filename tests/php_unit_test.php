<?php
declare(strict_types=1);

require_once __DIR__ . '/../src/opnsense/mvc/app/library/OPNsense/RustDesk/ArgsBuilder.php';

use OPNsense\RustDesk\ArgsBuilder;

function assertTrue(bool $cond, string $msg): void
{
    if (!$cond) {
        fwrite(STDERR, "FAIL: {$msg}\n");
        exit(1);
    }
}

// 1. Default hbbs & hbbr args with DDNS hostname, key enforcement, and LAN mask
$hbbs = ArgsBuilder::buildHbbsArgs([
    'relay_host' => 'rustdesk.opnsense.starship.nexus',
    'hbbs_port' => 21116,
    'hbbr_port' => 21117,
    'require_key' => '1',
    'lan_mask' => '192.168.30.0/24',
]);
assertTrue($hbbs === '-r rustdesk.opnsense.starship.nexus:21117 -k _ --mask 192.168.30.0/24', "hbbs default args: {$hbbs}");

$hbbr = ArgsBuilder::buildHbbrArgs([
    'hbbr_port' => 21117,
    'require_key' => '1',
]);
assertTrue($hbbr === '-k _', "hbbr default args: {$hbbr}");

// 2. Custom ports, no key enforcement, extra args
$hbbsCustom = ArgsBuilder::buildHbbsArgs([
    'relay_host' => '',
    'hbbs_port' => 21216,
    'hbbr_port' => 21217,
    'require_key' => '0',
    'extra_hbbs_args' => '-s 2',
]);
assertTrue($hbbsCustom === '-r 127.0.0.1:21217 -p 21216 -s 2', "hbbs custom args: {$hbbsCustom}");

$hbbrCustom = ArgsBuilder::buildHbbrArgs([
    'hbbr_port' => 21217,
    'require_key' => '0',
    'extra_hbbr_args' => '-v',
]);
assertTrue($hbbrCustom === '-p 21217 -v', "hbbr custom args: {$hbbrCustom}");

// 3. PF UDP redirect conflict detection
$pfConflict = "rdr pass on igc5 inet proto udp from any to (igc5) port 20000:50000 -> 127.0.0.1 port 8443\n";
assertTrue(ArgsBuilder::detectUdpPortConflict($pfConflict, 21116) === true, 'detect range conflict');

$pfClean = "rdr pass on igc5 inet proto udp from any to (igc5) port 22000:50000 -> 127.0.0.1 port 8443\n";
assertTrue(ArgsBuilder::detectUdpPortConflict($pfClean, 21116) === false, 'no conflict after shift');

$pfExact = "rdr pass on igc5 inet proto udp from any to (igc5) port = 21116 -> 127.0.0.1 port 8443\n";
assertTrue(ArgsBuilder::detectUdpPortConflict($pfExact, 21116) === true, 'detect exact port conflict');

// 4. Relay host & extra args validation
assertTrue(ArgsBuilder::validateRelayHost('rustdesk.opnsense.starship.nexus') === true, 'valid hostname');
assertTrue(ArgsBuilder::validateRelayHost('') === true, 'empty hostname allowed');
assertTrue(ArgsBuilder::validateRelayHost('bad host; rm -rf /') === false, 'reject shell injection');

assertTrue(ArgsBuilder::validateExtraArgs('-s 2 --mask 192.168.30.0/24') === true, 'valid extra args');
assertTrue(ArgsBuilder::validateExtraArgs('-s 2; id') === false, 'reject semicolon in extra args');
assertTrue(ArgsBuilder::validateExtraArgs('$(whoami)') === false, 'reject subshell in extra args');

// 5. Client config base64 export
$b64 = ArgsBuilder::buildClientConfigB64('rustdesk.opnsense.starship.nexus', 21116, 21117, 'PUBKEY==');
$decoded = json_decode((string)base64_decode($b64, true), true);
assertTrue(is_array($decoded) && $decoded['host'] === 'rustdesk.opnsense.starship.nexus' && $decoded['relay'] === 'rustdesk.opnsense.starship.nexus' && $decoded['key'] === 'PUBKEY==', 'base64 client config default ports');

$b64Custom = ArgsBuilder::buildClientConfigB64('rustdesk.opnsense.starship.nexus', 21216, 21217, 'PUBKEY==');
$decodedCustom = json_decode((string)base64_decode($b64Custom, true), true);
assertTrue(is_array($decodedCustom) && $decodedCustom['host'] === 'rustdesk.opnsense.starship.nexus:21216' && $decodedCustom['relay'] === 'rustdesk.opnsense.starship.nexus:21217', 'base64 client config custom ports');
assertTrue(ArgsBuilder::buildClientConfigB64('', 21116, 21117, 'PUBKEY==') === '', 'empty host returns empty b64');

// 6. Dashboard widget metadata & file sanity check
$widgetMetaPath = __DIR__ . '/../src/opnsense/www/js/widgets/Metadata/RustDesk.xml';
$widgetMetaRaw = (string)file_get_contents($widgetMetaPath);
$widgetMeta = @simplexml_load_string($widgetMetaRaw);
assertTrue($widgetMeta !== false, 'valid widget metadata XML');
assertTrue(preg_match('/<translations>.*?<!--.*?<\/translations>/s', $widgetMetaRaw) === 0, 'no XML comments inside <translations>');
foreach ($widgetMeta->children() as $wid => $entry) {
    $jsFile = __DIR__ . '/../src/opnsense/www/js/widgets/' . (string)$entry->filename;
    assertTrue(is_file($jsFile), "widget JS exists: {$wid}");
    assertTrue(str_starts_with((string)$entry->link, '/ui/'), "widget link starts with /ui/: {$wid}");
    assertTrue(count($entry->endpoints->endpoint) > 0, "widget declares endpoints: {$wid}");
    foreach ($entry->endpoints->endpoint as $ep) {
        assertTrue(str_starts_with((string)$ep, '/api/'), "widget endpoint starts with /api/: {$ep}");
    }
}

echo "OK: all os-rustdesk-server unit tests passed.\n";
