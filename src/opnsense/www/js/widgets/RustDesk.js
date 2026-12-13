import BaseTableWidget from './BaseTableWidget.js';

export default class RustDesk extends BaseTableWidget {
    constructor() {
        super();
    }

    getMarkup() {
        const $container = $('<div></div>');
        const $table = this.createTable('rustdesk-widget-table', {
            headerPosition: 'none'
        });
        $container.append($table);
        return $container;
    }

    async onWidgetTick() {
        const data = await this.ajaxCall('/api/rustdesk/service/stats');
        if (!data || !data.ok) {
            return;
        }
        const rows = [
            [this.translations.hbbs, data.hbbs_running ? this.translations.running : this.translations.stopped],
            [this.translations.hbbr, data.hbbr_running ? this.translations.running : this.translations.stopped],
            [this.translations.host, data.relay_host || '-'],
        ];
        this.updateTable('rustdesk-widget-table', rows);
    }
}
