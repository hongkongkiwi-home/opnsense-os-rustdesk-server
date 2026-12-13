<?php

namespace OPNsense\RustDesk\Api;

use OPNsense\Base\ApiControllerBase;
use OPNsense\Core\Backend;

class ServiceController extends ApiControllerBase
{
    private function runJsonAction(string $action): array
    {
        $backend = new Backend();
        $raw = trim((string)$backend->configdRun('rustdesk ' . $action));
        $decoded = json_decode($raw, true);
        return is_array($decoded) ? $decoded : ['ok' => false, 'raw' => $raw];
    }

    public function reconfigureAction(): array
    {
        if (!$this->request->isPost()) {
            return ['ok' => false, 'error' => 'POST required'];
        }
        return $this->runJsonAction('reconfigure');
    }

    public function startAction(): array
    {
        if (!$this->request->isPost()) {
            return ['ok' => false, 'error' => 'POST required'];
        }
        return $this->runJsonAction('start');
    }

    public function stopAction(): array
    {
        if (!$this->request->isPost()) {
            return ['ok' => false, 'error' => 'POST required'];
        }
        return $this->runJsonAction('stop');
    }

    public function restartAction(): array
    {
        if (!$this->request->isPost()) {
            return ['ok' => false, 'error' => 'POST required'];
        }
        return $this->runJsonAction('restart');
    }

    public function statusAction(): array
    {
        $res = $this->runJsonAction('status');
        if (!isset($res['status'])) {
            $running = !empty($res['hbbs_running']) || !empty($res['hbbr_running']);
            $res['status'] = $running ? 'running' : 'stopped';
        }
        return $res;
    }

    public function statsAction(): array
    {
        return $this->runJsonAction('stats');
    }

    public function rotateKeyAction(): array
    {
        if (!$this->request->isPost()) {
            return ['ok' => false, 'error' => 'POST required'];
        }
        return $this->runJsonAction('rotatekey');
    }

    public function installServerAction(): array
    {
        if (!$this->request->isPost()) {
            return ['ok' => false, 'error' => 'POST required'];
        }
        return $this->runJsonAction('installserver');
    }

    public function logsAction(): array
    {
        $source = (string)$this->request->get('source', 'string', 'hbbs');
        if (!in_array($source, ['hbbs', 'hbbr'], true)) {
            $source = 'hbbs';
        }
        $lines = (int)$this->request->get('lines', 'int', 100);
        if ($lines < 10) {
            $lines = 10;
        } elseif ($lines > 500) {
            $lines = 500;
        }
        $backend = new Backend();
        $raw = (string)$backend->configdpRun('rustdesk logs', [$source, (string)$lines]);
        return ['ok' => true, 'source' => $source, 'lines' => $raw];
    }
}
