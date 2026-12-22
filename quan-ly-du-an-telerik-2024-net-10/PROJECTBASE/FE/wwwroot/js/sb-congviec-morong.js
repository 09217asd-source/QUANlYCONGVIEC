/* sb-congviec-morong.js (01/12/2026) — Checklist · Người theo dõi · Nhãn trên công việc (Base Wework, MISA AMIS, 1Office, ClickUp, Jira).
   - SBCV.panel(container, congViecId)        : chèn khối Checklist + Theo dõi + Nhãn vào popup/chi tiết công việc bất kỳ
   - SBCV.moCuaSo(congViecId, tenCongViec)    : mở khối đó trong cửa sổ riêng (dùng từ lưới/Kanban khi chưa nhúng vào popup)
   - SBCV.tomTat(ids) → Promise {id: {Tong, Xong, Nhan:[{Ten,Mau}]}} : huy hiệu "☑ 2/5" + nhãn trên thẻ Kanban / dòng lưới
   - SBCV.huyHieu(t)                          : HTML huy hiệu từ 1 phần tử của tomTat
   API: /QuanLyCongViec/MoRongApi/{id} → BE api/congviec-morong/{id}. Bảng phase28. */
(function () {
    if (window.SBCV) return;
    function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
    function api(id, o) {
        return fetch('/QuanLyCongViec/MoRongApi/' + id, { method: 'POST', credentials: 'same-origin', headers: { 'Content-Type': 'application/json; charset=utf-8', 'X-Requested-With': 'XMLHttpRequest' }, body: JSON.stringify(o || {}) })
            .then(function (r) { return r.json(); }).then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || 'Lỗi gọi máy chủ'); return j.Data; });
    }
    function nhanHtml(n, xoa) { return '<span class="sbcv-nhan" style="background:' + esc(n.Mau || '#3166B3') + '" data-id="' + esc(n.Id || '') + '">' + esc(n.Ten) + (xoa ? ' <a href="javascript:void(0)" class="sbcv-nhan-bo" title="Bỏ nhãn">×</a>' : '') + '</span>'; }

    function panel(el, cvId) {
        var $p = $(el); if (!$p.length || !cvId) return;
        $p.addClass('sbcv-panel').html('<div class="sbcv-rong">Đang tải…</div>');
        function ve(d) {
            var cl = d.Checklist || [], xong = cl.filter(function (x) { return x.IsXong; }).length, pt = cl.length ? Math.round(xong * 100 / cl.length) : 0;
            $p.html(
                '<div class="sbcv-khoi"><div class="sbcv-dau"><b><i class="far fa-check-square"></i> Checklist</b><span>' + xong + '/' + cl.length + '</span></div>' +
                (cl.length ? '<div class="sbcv-thanh"><i style="width:' + pt + '%"></i></div>' : '') +
                '<ul class="sbcv-cl">' + cl.map(function (x) { return '<li data-id="' + x.Id + '" class="' + (x.IsXong ? 'xong' : '') + '"><label><input type="checkbox"' + (x.IsXong ? ' checked' : '') + '> <span>' + esc(x.NoiDung) + '</span></label><a href="javascript:void(0)" class="sbcv-cl-xoa" title="Xoá">×</a></li>'; }).join('') + '</ul>' +
                '<form class="sbcv-cl-them"><input class="form-control" maxlength="500" placeholder="+ Thêm mục (Enter)"></form></div>' +
                '<div class="sbcv-khoi"><div class="sbcv-dau"><b><i class="far fa-eye"></i> Người theo dõi</b><button type="button" class="sbcv-nut-td">' + (d.ToiTheoDoi ? 'Bỏ theo dõi' : 'Theo dõi việc này') + '</button></div>' +
                '<div class="sbcv-td">' + ((d.TheoDoi || []).map(function (u) { return '<span title="' + esc(u.UserName) + '">' + esc(u.HoTen || u.UserName) + '</span>'; }).join('') || '<small class="text-muted">Chưa có ai theo dõi.</small>') + '</div></div>' +
                '<div class="sbcv-khoi"><div class="sbcv-dau"><b><i class="fas fa-tags"></i> Nhãn</b></div>' +
                '<div class="sbcv-nhan-ds">' + (d.Nhan || []).map(function (n) { return nhanHtml(n, true); }).join('') + '</div>' +
                '<form class="sbcv-nhan-them"><input class="form-control" list="sbcvNhanGoiY" maxlength="60" placeholder="+ Gõ nhãn (VD: OKR-Q4, khách VIP)…"></form></div></div>' +
                '<div class="sbcv-khoi sbcv-tt" hidden></div>');
            veTruong();
            api('nhan', {}).then(function (ds) { if (!document.getElementById('sbcvNhanGoiY')) $('body').append('<datalist id="sbcvNhanGoiY"></datalist>'); $('#sbcvNhanGoiY').html((ds || []).map(function (n) { return '<option value="' + esc(n.Ten) + '">'; }).join('')); });
        }
        // Trường tuỳ biến (phase30): định nghĩa ở /QuanLyCongViec/TruongTuyBien; ô nào đổi thì lưu ngay
        function veTruong() {
            api('truong', { RefType: 'CONGVIEC', RefId: cvId }).then(function (d) {
                var ds = (d && d.Truong) || [], $k = $p.find('.sbcv-tt');
                if (!ds.length) { $k.prop('hidden', true); return; }
                $k.prop('hidden', false).html('<div class="sbcv-dau"><b><i class="fas fa-list-ul"></i> Thông tin thêm</b></div><div class="sbcv-truong">' + ds.map(function (t) {
                    var v = t.GiaTri == null ? '' : t.GiaTri, o;
                    if (t.Kieu === 'CHON') o = '<select class="form-control"><option value=""></option>' + String(t.LuaChon || '').split(';').map(function (x) { return '<option' + (x === v ? ' selected' : '') + '>' + esc(x) + '</option>'; }).join('') + '</select>';
                    else if (t.Kieu === 'CO') o = '<select class="form-control"><option value=""></option><option value="1"' + (v === '1' ? ' selected' : '') + '>Có</option><option value="0"' + (v === '0' ? ' selected' : '') + '>Không</option></select>';
                    else o = '<input class="form-control" type="' + (t.Kieu === 'NGAY' ? 'date' : t.Kieu === 'SO' ? 'number' : 'text') + '" value="' + esc(v) + '"' + (t.Kieu === 'SO' ? ' step="any"' : '') + '>';
                    return '<label data-truong="' + t.Id + '"><span>' + esc(t.Ten) + (t.BatBuoc ? ' *' : '') + '</span>' + o + '</label>';
                }).join('') + '</div>');
            }).catch(function () { });
        }
        $p.off('.sbcvtt').on('change.sbcvtt', '.sbcv-truong input, .sbcv-truong select', function () {
            var $l = $(this).closest('label'), el = this;
            api('truong-gia-tri', { TruongId: $l.data('truong'), RefId: cvId, GiaTri: el.value }).then(function () { $l.removeClass('loi'); }).catch(function (e) { $l.addClass('loi'); alert(e.message); });
        });
        function nap() { return api('tong-hop', { CongViecId: cvId }).then(ve).catch(function (e) { $p.html('<div class="sbcv-rong text-danger">' + esc(e.message) + '</div>'); }); }
        $p.off('.sbcv')
            .on('change.sbcv', '.sbcv-cl input[type=checkbox]', function () { api('checklist-danh-dau', { Id: $(this).closest('li').data('id'), IsXong: this.checked }).then(nap).catch(function (e) { alert(e.message); }); })
            .on('click.sbcv', '.sbcv-cl-xoa', function () { api('checklist-xoa', { Id: $(this).closest('li').data('id') }).then(nap).catch(function (e) { alert(e.message); }); })
            .on('submit.sbcv', '.sbcv-cl-them', function (e) { e.preventDefault(); var v = $(this).find('input').val().trim(); if (!v) return; api('checklist-luu', { CongViecId: cvId, NoiDung: v }).then(nap).catch(function (er) { alert(er.message); }); })
            .on('click.sbcv', '.sbcv-nut-td', function () { api('theo-doi', { CongViecId: cvId }).then(nap).catch(function (e) { alert(e.message); }); })
            .on('submit.sbcv', '.sbcv-nhan-them', function (e) { e.preventDefault(); var v = $(this).find('input').val().trim(); if (!v) return; api('nhan-gan', { RefType: 'CONGVIEC', RefId: cvId, Ten: v }).then(nap).catch(function (er) { alert(er.message); }); })
            .on('click.sbcv', '.sbcv-nhan-bo', function () { api('nhan-gan', { RefType: 'CONGVIEC', RefId: cvId, NhanId: $(this).closest('.sbcv-nhan').data('id') }).then(nap).catch(function (e) { alert(e.message); }); });
        nap();
    }
    function moCuaSo(cvId, ten) {
        var $w = $('<div></div>').appendTo('body');
        var w = $w.kendoWindow({ title: '☑ ' + (ten || 'Công việc'), modal: true, width: 560, maxHeight: '90vh', actions: ['Close'], close: function () { setTimeout(function () { w.destroy(); $w.remove(); }, 50); } }).data('kendoWindow');
        w.center().open(); panel($w, cvId);
    }
    function tomTat(ids) { ids = (ids || []).filter(Boolean); return ids.length ? api('tom-tat', { Ids: ids }).catch(function () { return {}; }) : Promise.resolve({}); }
    function huyHieu(t) {
        if (!t) return '';
        return (t.Tong ? '<span class="sbcv-hh' + (t.Xong === t.Tong ? ' du' : '') + '">☑ ' + t.Xong + '/' + t.Tong + '</span>' : '') + (t.Nhan || []).map(function (n) { return nhanHtml(n, false); }).join('');
    }
    var css = '.sbcv-panel{display:flex;flex-direction:column;gap:18px}.sbcv-khoi{display:flex;flex-direction:column;gap:8px}' +
        '.sbcv-dau{display:flex;align-items:center;justify-content:space-between;gap:8px}.sbcv-dau b{font-size:.92rem}.sbcv-dau span{font-size:.8rem;color:var(--text-muted, #6b778c)}' +
        '.sbcv-thanh{height:6px;background:var(--bg-body, #eef1f5);border-radius:3px;overflow:hidden}.sbcv-thanh i{display:block;height:100%;background:var(--success-color, #1e8e3e)}' +
        '.sbcv-cl{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:4px}.sbcv-cl li{display:flex;align-items:center;gap:8px;padding:4px 6px;border-radius:6px}.sbcv-cl li:hover{background:var(--bg-body, #f6f8fb)}' +
        '.sbcv-cl label{flex:1;margin:0;display:flex;gap:8px;align-items:flex-start;cursor:pointer}.sbcv-cl li.xong span{text-decoration:line-through;color:var(--text-muted, #8a94a6)}.sbcv-cl-xoa,.sbcv-nhan-bo{color:var(--color-danger-text, #c5221f);text-decoration:none!important;font-weight:700}' +
        '.sbcv-nut-td{border:1px solid var(--border-color-second, #d5deeb);background:var(--bg-card, #fff);border-radius:16px;padding:4px 12px;font-size:.82rem;color:var(--primary-color,#3166B3);min-height:32px!important;cursor:pointer}' +
        '.sbcv-td{display:flex;flex-wrap:wrap;gap:6px}.sbcv-td span{background:var(--primary-subtle, #eef3fb);color:var(--primary-on-light, #24426e);border-radius:14px;padding:2px 10px;font-size:.82rem}' +
        '.sbcv-nhan-ds{display:flex;flex-wrap:wrap;gap:6px}.sbcv-nhan{display:inline-flex;align-items:center;gap:4px;color:#fff;border-radius:10px;padding:1px 8px;font-size:.75rem;font-weight:600;margin-right:3px}.sbcv-nhan .sbcv-nhan-bo{color:#fff}' +
        '.sbcv-truong{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:10px 13px}.sbcv-truong label{display:flex;flex-direction:column;gap:4px;margin:0}.sbcv-truong label span{font-size:.8rem;color:var(--text-muted, #6b778c)}.sbcv-truong label.loi .form-control{border-color:var(--danger-color, #c5221f)}' +
        '.sbcv-hh{display:inline-block;font-size:.72rem;font-weight:700;color:var(--color-label, #5f6368);background:var(--bg-body, #f1f3f4);border-radius:9px;padding:1px 7px;margin-right:4px}.sbcv-hh.du{color:var(--color-success-text, #1e8e3e);background:var(--color-success-bg, #e6f4ea)}.sbcv-rong{color:var(--text-muted, #8a94a6);padding:10px}';
    var st = document.createElement('style'); st.textContent = css; document.head.appendChild(st);
    window.SBCV = { api: api, panel: panel, moCuaSo: moCuaSo, tomTat: tomTat, huyHieu: huyHieu };
})();
