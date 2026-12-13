<script>
$(document).ready(function() {
    var curSection = "{{ curSection|default('overview') }}";

    function loadStats() {
        ajaxGet('/api/rustdesk/service/stats', {}, function(data) {
            if (!data || !data.ok) {
                return;
            }
            var installed = !!data.installed;
            $('#rd-install-warning').toggle(!installed);
            $('#rd-conflict-warning').toggle(!!data.pf_udp_conflict);

            $('#rd-hbbs-status').html(data.hbbs_running
                ? '<span class="label label-success">Running</span> PID ' + data.hbbs_pid + ' (' + Math.round((data.hbbs_rss_kb || 0) / 1024 * 10) / 10 + ' MB)'
                : '<span class="label label-danger">Stopped</span>');
            $('#rd-hbbr-status').html(data.hbbr_running
                ? '<span class="label label-success">Running</span> PID ' + data.hbbr_pid + ' (' + Math.round((data.hbbr_rss_kb || 0) / 1024 * 10) / 10 + ' MB)'
                : '<span class="label label-danger">Stopped</span>');
            $('#rd-version').text(data.hbbs_version || (installed ? 'Installed' : 'Not installed'));
            $('#rd-id-server').text(data.relay_host || '(not configured)');
            $('#rd-relay-server').text(data.relay_host ? (data.relay_host + (data.hbbr_port && data.hbbr_port !== 21117 ? ':' + data.hbbr_port : '')) : '(not configured)');
            $('#rd-pubkey').val(data.public_key || '');
            $('#rd-client-b64').val(data.client_config_b64 || '');
            $('#rd-listening-ports').text((data.listening_ports && data.listening_ports.length) ? data.listening_ports.join(', ') : '(none)');
            $('#rd-key-mode').text(data.require_key ? 'Enforced (-k _)' : 'Disabled (open relay risk)');
        });
    }

    function showMsg(text, level) {
        var $el = $('#rd-action-msg');
        $el.removeClass('alert-success alert-danger alert-info alert-warning')
           .addClass('alert-' + (level || 'info'))
           .text(text)
           .show();
    }

    function loadLogs() {
        var source = $('#rd-log-source').val() || 'hbbs';
        ajaxGet('/api/rustdesk/service/logs?source=' + encodeURIComponent(source) + '&lines=150', {}, function(data) {
            if (data && data.ok) {
                $('#rd-log-output').text(data.lines || '(no log output)');
            }
        });
    }

    mapDataToFormUI({'frm_general_settings': '/api/rustdesk/general/get'}).done(function() {
        formatTokenizersUI();
        $('.selectpicker').selectpicker('refresh');
    });

    if (curSection === 'settings') {
        $('#tab-settings-link').tab('show');
    } else if (curSection === 'logs') {
        $('#tab-logs-link').tab('show');
        loadLogs();
    }

    loadStats();

    $('#btn-rd-refresh').click(loadStats);
    $('#btn-rd-logs-refresh').click(loadLogs);
    $('#rd-log-source').change(loadLogs);

    $('#btn-rd-save').click(function() {
        saveFormToEndpoint('/api/rustdesk/general/set', 'frm_general_settings', function() {
            ajaxCall('/api/rustdesk/service/reconfigure', {}, function() {
                showMsg('Settings saved and services reloaded.', 'success');
                loadStats();
                loadLogs();
            });
        });
    });

    $('#btn-rd-apply').click(function() {
        ajaxCall('/api/rustdesk/service/reconfigure', {}, function() {
            showMsg('Configuration applied and services reloaded.', 'success');
            loadStats();
            loadLogs();
        });
    });

    $('#btn-rd-start').click(function() {
        ajaxCall('/api/rustdesk/service/start', {}, function() {
            showMsg('RustDesk services started.', 'success');
            loadStats();
            loadLogs();
        });
    });

    $('#btn-rd-stop').click(function() {
        ajaxCall('/api/rustdesk/service/stop', {}, function() {
            showMsg('RustDesk services stopped.', 'warning');
            loadStats();
        });
    });

    $('#btn-rd-restart').click(function() {
        ajaxCall('/api/rustdesk/service/restart', {}, function() {
            showMsg('RustDesk services restarted.', 'success');
            loadStats();
            loadLogs();
        });
    });

    $('#btn-rd-copy-key').click(function() {
        var val = $('#rd-pubkey').val();
        if (val && navigator.clipboard) {
            navigator.clipboard.writeText(val);
            showMsg('Public key copied to clipboard.', 'info');
        }
    });

    $('#btn-rd-copy-b64').click(function() {
        var val = $('#rd-client-b64').val();
        if (val && navigator.clipboard) {
            navigator.clipboard.writeText(val);
            showMsg('Base64 client import config copied to clipboard.', 'info');
        }
    });

    $('#btn-rd-install').click(function() {
        $('#btn-rd-install').prop('disabled', true);
        ajaxCall('/api/rustdesk/service/installServer', {}, function(data) {
            $('#btn-rd-install').prop('disabled', false);
            showMsg(data && data.ok ? 'rustdesk-server installed (' + (data.version || 'OK') + ').' : 'Install failed.', data && data.ok ? 'success' : 'danger');
            loadStats();
        });
    });

    $('#btn-rd-rotate-key').click(function() {
        if (!confirm('Rotating the Ed25519 keypair will disconnect existing clients until they are updated with the new public key. Continue?')) {
            return;
        }
        ajaxCall('/api/rustdesk/service/rotateKey', {}, function(data) {
            showMsg(data && data.ok ? 'Keypair rotated. Update clients with the new public key.' : 'Key rotation failed.', data && data.ok ? 'warning' : 'danger');
            loadStats();
            loadLogs();
        });
    });

    $('a[data-toggle="tab"]').on('shown.bs.tab', function(e) {
        if ($(e.target).attr('id') === 'tab-logs-link') {
            loadLogs();
        }
    });
});
</script>

<ul class="nav nav-tabs" role="tablist">
    <li class="active"><a id="tab-overview-link" href="#overview" role="tab" data-toggle="tab">{{ lang._('Overview') }}</a></li>
    <li><a id="tab-settings-link" href="#settings" role="tab" data-toggle="tab">{{ lang._('Settings') }}</a></li>
    <li><a id="tab-logs-link" href="#logs" role="tab" data-toggle="tab">{{ lang._('Logs') }}</a></li>
</ul>

<div class="tab-content content-box tab-content">
    <div id="rd-action-msg" class="alert alert-info" style="display:none; margin:15px 15px 0 15px;"></div>
    <div id="overview" class="tab-pane fade in active" style="padding:15px;">
        <div id="rd-install-warning" class="alert alert-warning" style="display:none;">
            <strong>{{ lang._('rustdesk-server binaries not installed.') }}</strong>
            {{ lang._('Click Install to fetch the official FreeBSD package matching this router ABI.') }}
            <button id="btn-rd-install" class="btn btn-xs btn-primary pull-right">{{ lang._('Install rustdesk-server') }}</button>
        </div>
        <div id="rd-conflict-warning" class="alert alert-danger" style="display:none;">
            <strong>{{ lang._('PF UDP Redirect Conflict Detected.') }}</strong>
            {{ lang._('An active PF NAT redirect covers the configured hbbs UDP port (e.g. Hysteria2 port hopping). Adjust the redirect range so hbbs UDP hole-punching is not swallowed.') }}
        </div>

        <div class="row" style="margin-bottom:15px;">
            <div class="col-md-12">
                <button id="btn-rd-start" class="btn btn-success btn-sm"><i class="fa fa-play"></i> {{ lang._('Start') }}</button>
                <button id="btn-rd-restart" class="btn btn-warning btn-sm"><i class="fa fa-refresh"></i> {{ lang._('Restart') }}</button>
                <button id="btn-rd-stop" class="btn btn-danger btn-sm"><i class="fa fa-stop"></i> {{ lang._('Stop') }}</button>
                <button id="btn-rd-apply" class="btn btn-primary btn-sm"><i class="fa fa-cogs"></i> {{ lang._('Apply &amp; Reload') }}</button>
                <button id="btn-rd-refresh" class="btn btn-default btn-sm pull-right"><i class="fa fa-sync"></i> {{ lang._('Refresh') }}</button>
            </div>
        </div>

        <table class="table table-condensed table-striped">
            <tbody>
                <tr><td style="width:220px;"><strong>{{ lang._('ID Server (hbbs)') }}</strong></td><td id="rd-hbbs-status">-</td></tr>
                <tr><td><strong>{{ lang._('Relay Server (hbbr)') }}</strong></td><td id="rd-hbbr-status">-</td></tr>
                <tr><td><strong>{{ lang._('Version') }}</strong></td><td id="rd-version">-</td></tr>
                <tr><td><strong>{{ lang._('Listening Ports') }}</strong></td><td id="rd-listening-ports" style="font-family:monospace;">-</td></tr>
                <tr><td><strong>{{ lang._('Key Authentication') }}</strong></td><td id="rd-key-mode">-</td></tr>
            </tbody>
        </table>

        <h4>{{ lang._('Client Configuration') }}</h4>
        <table class="table table-condensed table-bordered">
            <tbody>
                <tr><td style="width:220px;"><strong>{{ lang._('ID Server') }}</strong></td><td id="rd-id-server" style="font-family:monospace;">-</td></tr>
                <tr><td><strong>{{ lang._('Relay Server') }}</strong></td><td id="rd-relay-server" style="font-family:monospace;">-</td></tr>
                <tr>
                    <td><strong>{{ lang._('Public Key (id_ed25519.pub)') }}</strong></td>
                    <td>
                        <div class="input-group">
                            <input id="rd-pubkey" type="text" class="form-control" readonly style="font-family:monospace;" />
                            <span class="input-group-btn">
                                <button id="btn-rd-copy-key" class="btn btn-default" type="button" title="{{ lang._('Copy public key') }}"><i class="fa fa-copy"></i></button>
                                <button id="btn-rd-rotate-key" class="btn btn-danger" type="button" title="{{ lang._('Rotate keypair') }}"><i class="fa fa-key"></i> {{ lang._('Rotate') }}</button>
                            </span>
                        </div>
                    </td>
                </tr>
                <tr>
                    <td><strong>{{ lang._('Client Import (Base64)') }}</strong></td>
                    <td>
                        <div class="input-group">
                            <input id="rd-client-b64" type="text" class="form-control" readonly style="font-family:monospace;" />
                            <span class="input-group-btn">
                                <button id="btn-rd-copy-b64" class="btn btn-default" type="button" title="{{ lang._('Copy client import config') }}"><i class="fa fa-copy"></i></button>
                            </span>
                        </div>
                    </td>
                </tr>
            </tbody>
        </table>
    </div>

    <div id="settings" class="tab-pane fade" style="padding:15px;">
        {{ partial("layout_partials/base_form",['fields':generalForm,'id':'frm_general_settings']) }}
        <div class="col-md-12" style="margin-top:10px;">
            <button id="btn-rd-save" class="btn btn-primary"><i class="fa fa-save"></i> {{ lang._('Save &amp; Apply') }}</button>
        </div>
    </div>

    <div id="logs" class="tab-pane fade" style="padding:15px;">
        <div class="row" style="margin-bottom:10px;">
            <div class="col-md-3">
                <select id="rd-log-source" class="form-control">
                    <option value="hbbs">hbbs (ID / Rendezvous)</option>
                    <option value="hbbr">hbbr (Relay)</option>
                </select>
            </div>
            <div class="col-md-2">
                <button id="btn-rd-logs-refresh" class="btn btn-default"><i class="fa fa-refresh"></i> {{ lang._('Refresh') }}</button>
            </div>
        </div>
        <pre id="rd-log-output" style="max-height:420px; overflow:auto;">{{ lang._('Loading...') }}</pre>
    </div>
</div>
