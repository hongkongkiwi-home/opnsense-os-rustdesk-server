<?php

function rustdesk_enabled()
{
    $model = new \OPNsense\RustDesk\General();
    return (string)$model->enabled === '1';
}

function rustdesk_syslog()
{
    return [
        'rustdesk' => [
            'facility' => ['rustdesk_hbbs', 'rustdesk_hbbr'],
        ],
    ];
}

function rustdesk_services()
{
    $services = [];
    $model = new \OPNsense\RustDesk\General();
    if ((string)$model->enabled !== '1') {
        return $services;
    }
    if ((string)$model->hbbs_enabled === '1') {
        $services[] = [
            'description' => gettext('RustDesk ID/Rendezvous Server (hbbs)'),
            'configd' => [
                'restart' => ['rustdesk restart_hbbs'],
                'start' => ['rustdesk start_hbbs'],
                'stop' => ['rustdesk stop_hbbs'],
            ],
            'name' => 'rustdesk_hbbs',
            'pidfile' => '/var/run/rustdesk_hbbs.pid',
        ];
    }
    if ((string)$model->hbbr_enabled === '1') {
        $services[] = [
            'description' => gettext('RustDesk Relay Server (hbbr)'),
            'configd' => [
                'restart' => ['rustdesk restart_hbbr'],
                'start' => ['rustdesk start_hbbr'],
                'stop' => ['rustdesk stop_hbbr'],
            ],
            'name' => 'rustdesk_hbbr',
            'pidfile' => '/var/run/rustdesk_hbbr.pid',
        ];
    }
    return $services;
}
