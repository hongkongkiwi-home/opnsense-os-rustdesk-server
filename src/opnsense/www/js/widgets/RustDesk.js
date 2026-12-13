import BaseTableWidget from './BaseTableWidget.js';

const esc = (v) => $('<div>').text(v == null ? '' : String(v)).html();
const label = (cls, text) => `<span class="label label-${cls}">${esc(text)}</span>`;

export default class RustDesk extends BaseTableWidget {
    constructor() {
        super();
        this.tickTimeout = 15;
    }

    getGridOptions() {
        return {
            sizeToContent: 280
        };
    }

    getMarkup() {
        const $container = $('<div></div>');
        const $table = this.createTable('rustdesk-widget-table', {
            headerPosition: 'left'
        });
        $container.append($table);
        return $container;
    }

    async onWidgetTick() {
        const data = await this.ajaxCall('/api/rustdesk/service/stats');
        if (!data || !data.ok) {
            this.updateTable('rustdesk-widget-table', [
                [[this.translations.status], label('default', this.translations.unavailable)]
            ]);
            return;
        }
        const ports = Array.isArray(data.listening_ports) && data.listening_ports.length > 0
            ? data.listening_ports.join(', ')
            : '-';
        const rows = [
            [[this.translations.hbbs], data.hbbs_running ? label('success', this.translations.running) : label('danger', this.translations.stopped)],
            [[this.translations.hbbr], data.hbbr_running ? label('success', this.translations.running) : label('danger', this.translations.stopped)],
            [[this.translations.host], esc(data.relay_host || '-')],
            [[this.translations.ports], esc(ports)],
            [[this.translations.key_auth], data.require_key ? label('success', this.translations.required) : label('warning', this.translations.optional)],
            [[this.translations.pf_check], data.pf_udp_conflict ? label('warning', this.translations.udp_conflict) : label('success', this.translations.ok)],
        ];
        if (data.hbbs_version) {
            rows.push([[this.translations.version], esc(data.hbbs_version)]);
        }
        this.updateTable('rustdesk-widget-table', rows);
    }
}
