/*
 * OPNsense Dashboard Widget for os-rustdesk-server
 */

const esc = (v) => $('<div>').text(v == null ? '' : String(v)).html();

const injectStyles = () => {
    if (document.getElementById('rd-widget-styles')) return;
    const style = document.createElement('style');
    style.id = 'rd-widget-styles';
    style.textContent = `
        .rd-w-root { container-type: inline-size; min-width: 0; overflow: hidden; padding: 10px 12px 12px; display: flex; flex-direction: column; gap: 10px; font-variant-numeric: tabular-nums; }
        .rd-w-top { display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 8px; }
        .rd-w-top-left { display: flex; align-items: center; flex-wrap: wrap; gap: 6px; min-width: 0; }
        .rd-w-host { font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 11.5px; opacity: 0.78; overflow-wrap: anywhere; word-break: normal; min-width: 0; }
        .rd-w-pill { display: inline-flex; align-items: center; gap: 5px; padding: 3px 9px; border-radius: 999px; font-size: 11.5px; font-weight: 600; line-height: 1.3; white-space: nowrap; }
        .rd-w-pill.ok { background: rgba(34, 197, 94, 0.16); color: #22c55e; border: 1px solid rgba(34, 197, 94, 0.38); }
        .rd-w-pill.warn { background: rgba(245, 158, 11, 0.16); color: #f59e0b; border: 1px solid rgba(245, 158, 11, 0.40); }
        .rd-w-pill.err { background: rgba(239, 68, 68, 0.16); color: #ef4444; border: 1px solid rgba(239, 68, 68, 0.40); }
        .rd-w-pill.info { background: rgba(56, 189, 248, 0.16); color: #38bdf8; border: 1px solid rgba(56, 189, 248, 0.38); }
        .rd-w-pill.muted { background: rgba(148, 163, 184, 0.12); color: #9ca3af; border: 1px solid rgba(148, 163, 184, 0.28); }
        .rd-w-dot { width: 7px; height: 7px; border-radius: 50%; flex-shrink: 0; background: currentColor; }
        .rd-w-dot.glow { box-shadow: 0 0 0 3px rgba(34, 197, 94, 0.22); }
        .rd-w-dot.warn.glow { box-shadow: 0 0 0 3px rgba(245, 158, 11, 0.24); }
        .rd-w-dot.err.glow { box-shadow: 0 0 0 3px rgba(239, 68, 68, 0.24); }
        .rd-w-grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 8px; }
        @container (max-width: 300px) { .rd-w-grid { grid-template-columns: 1fr; } }
        .rd-w-svc { background: rgba(148, 163, 184, 0.08); border: 1px solid rgba(148, 163, 184, 0.22); border-radius: 8px; padding: 9px 11px; display: flex; flex-direction: column; gap: 5px; min-width: 0; }
        .rd-w-svc-hdr { display: flex; align-items: center; justify-content: space-between; gap: 6px; flex-wrap: wrap; }
        .rd-w-svc-name { font-size: 12.5px; font-weight: 700; white-space: nowrap; }
        .rd-w-svc-sub { font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 11px; opacity: 0.72; overflow-wrap: anywhere; }
        .rd-w-meta { display: grid; grid-template-columns: repeat(auto-fit, minmax(120px, 1fr)); gap: 8px; padding-top: 8px; border-top: 1px solid rgba(148, 163, 184, 0.18); }
        .rd-w-meta-item { display: flex; flex-direction: column; gap: 3px; min-width: 0; }
        .rd-w-meta-label { font-size: 10.5px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.05em; opacity: 0.65; }
        .rd-w-meta-val { font-size: 12px; font-weight: 600; line-height: 1.35; overflow-wrap: anywhere; word-break: normal; }
        .rd-w-ports { font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 11.5px; font-weight: 500; opacity: 0.88; }
        .rd-w-empty { text-align: center; padding: 14px 10px; opacity: 0.75; font-size: 12.5px; }
    `;
    document.head.appendChild(style);
};

export default class RustDesk extends BaseTableWidget {
    constructor() {
        super();
        this.tickTimeout = 15;
        this._lastData = null;
        this._retryCount = 0;
    }

    getGridOptions() {
        return {
            minW: 4,
            sizeToContent: 320
        };
    }

    getMarkup() {
        injectStyles();
        const $container = $('<div class="rd-w-root" id="rustdesk-widget-body"></div>');
        $container.html('<div class="rd-w-empty">Loading...</div>');
        return $container;
    }

    async onWidgetTick() {
        const $root = $('#rustdesk-widget-body');
        let data = null;
        try {
            data = await this.ajaxCall('/api/rustdesk/service/stats');
        } catch (_e) {
            data = null;
        }
        if (!data || !data.ok) {
            if (this._lastData) {
                return;
            }
            if (!this._retryCount) {
                this._retryCount = 1;
                setTimeout(() => { this.onWidgetTick(); }, 800);
                return;
            }
            if (this._retryCount === 1) {
                this._retryCount = 2;
                setTimeout(() => { this.onWidgetTick(); }, 2000);
                return;
            }
            $root.html(`<div class="rd-w-empty"><span class="rd-w-pill muted"><span class="rd-w-dot"></span>${esc(this.translations.unavailable || 'Unavailable')}</span></div>`);
            return;
        }
        this._retryCount = 0;
        this._lastData = data;

        const hbbsUp = !!data.hbbs_running;
        const hbbrUp = !!data.hbbr_running;
        let overallCls = 'err';
        let overallText = this.translations.stopped || 'Stopped';
        let overallDot = 'rd-w-dot err glow';
        if (hbbsUp && hbbrUp && !data.pf_udp_conflict) {
            overallCls = 'ok';
            overallText = this.translations.running || 'Running';
            overallDot = 'rd-w-dot glow';
        } else if (hbbsUp || hbbrUp) {
            overallCls = 'warn';
            overallText = data.pf_udp_conflict ? (this.translations.udp_conflict || 'Conflict') : 'Degraded';
            overallDot = 'rd-w-dot warn glow';
        }

        const rawVer = data.hbbs_version ? String(data.hbbs_version).trim() : '';
        const verLabel = rawVer ? (/^\d/.test(rawVer) ? `v${rawVer}` : rawVer) : '';
        const versionPill = verLabel
            ? `<span class="rd-w-pill muted">${esc(verLabel)}</span>`
            : '';
        const hostHtml = data.relay_host
            ? `<span class="rd-w-host">${esc(data.relay_host)}</span>`
            : '';

        const svcSub = (running, pid, rssKb) => {
            if (!running) return this.translations.stopped || 'Stopped';
            const parts = [];
            if (pid) parts.push(`PID ${pid}`);
            if (rssKb != null && rssKb !== '') parts.push(`${(Number(rssKb) / 1024).toFixed(1)} MB`);
            return parts.length > 0 ? parts.join(' · ') : (this.translations.running || 'Running');
        };

        const svcCard = (title, running, pid, rssKb) => {
            const cls = running ? 'ok' : 'err';
            const dotCls = running ? 'rd-w-dot glow' : 'rd-w-dot err glow';
            const state = running ? (this.translations.running || 'Running') : (this.translations.stopped || 'Stopped');
            return `
                <div class="rd-w-svc">
                    <div class="rd-w-svc-hdr">
                        <span class="rd-w-svc-name">${esc(title)}</span>
                        <span class="rd-w-pill ${cls}"><span class="${dotCls}"></span>${esc(state)}</span>
                    </div>
                    <div class="rd-w-svc-sub">${esc(svcSub(running, pid, rssKb))}</div>
                </div>
            `;
        };

        const ports = Array.isArray(data.listening_ports) && data.listening_ports.length > 0
            ? data.listening_ports.join(', ')
            : '-';
        const keyPill = data.require_key
            ? `<span class="rd-w-pill ok">${esc(this.translations.required || 'Required')}</span>`
            : `<span class="rd-w-pill warn">${esc(this.translations.optional || 'Optional')}</span>`;
        const pfPill = data.pf_udp_conflict
            ? `<span class="rd-w-pill warn">${esc(this.translations.udp_conflict || 'Conflict')}</span>`
            : `<span class="rd-w-pill ok">${esc(this.translations.ok || 'OK')}</span>`;

        $root.html(`
            <div class="rd-w-top">
                <div class="rd-w-top-left">
                    <span class="rd-w-pill ${overallCls}"><span class="${overallDot}"></span>${esc(overallText)}</span>
                    ${versionPill}
                </div>
                ${hostHtml}
            </div>
            <div class="rd-w-grid">
                ${svcCard(this.translations.hbbs || 'ID Server (hbbs)', hbbsUp, data.hbbs_pid, data.hbbs_rss_kb)}
                ${svcCard(this.translations.hbbr || 'Relay Server (hbbr)', hbbrUp, data.hbbr_pid, data.hbbr_rss_kb)}
            </div>
            <div class="rd-w-meta">
                <div class="rd-w-meta-item">
                    <span class="rd-w-meta-label">${esc(this.translations.ports || 'Listening Ports')}</span>
                    <span class="rd-w-meta-val rd-w-ports">${esc(ports)}</span>
                </div>
                <div class="rd-w-meta-item">
                    <span class="rd-w-meta-label">${esc(this.translations.key_auth || 'Key Enforcement')}</span>
                    <span class="rd-w-meta-val">${keyPill}</span>
                </div>
                <div class="rd-w-meta-item">
                    <span class="rd-w-meta-label">${esc(this.translations.pf_check || 'UDP Port Check')}</span>
                    <span class="rd-w-meta-val">${pfPill}</span>
                </div>
            </div>
        `);
    }
}
