<?php

namespace OPNsense\RustDesk;

use OPNsense\Base\IndexController as BaseIndexController;

class IndexController extends BaseIndexController
{
    private function renderSection(string $section): void
    {
        $this->view->curSection = $section;
        $this->view->generalForm = $this->getForm('general');
        $this->view->pick('OPNsense/RustDesk/index');
    }

    public function indexAction()
    {
        $this->renderSection('overview');
    }

    public function settingsAction()
    {
        $this->renderSection('settings');
    }

    public function logsAction()
    {
        $this->renderSection('logs');
    }
}
