/* sb-hoatdong.js (01/12/2026) — HOẠT ĐỘNG & GHI CHÚ DÙNG CHUNG (tương đương Activities + Chatter của Odoo).
   - SBHD.moCuaSo(refType, refId, tieuDe, refUrl)  : cửa sổ hoạt động của một bản ghi (ghi chú, gọi điện, họp, email, việc cần làm)
   - SBHD.nut(refType, id, tieuDe, refUrl)         : HTML nút 💬 (dùng trong template cột lưới)
   - SBHD.api(id, obj)                             : /Home/HdApi/{id} → BE api/hoatdong/{id}
   Bảng HT_HOATDONG (phase25). Màn tổng hợp: /Home/HoatDong («Hoạt động của tôi»). */
(function () {
    if (window.SBHD) return;
    var LOAI = { GHICHU: ['Ghi chú', 'fa-sticky-note', '#6b778c'], GOIDIEN: ['Gọi điện', 'fa-phone', '#1e8e3e'], HOP: ['Họp', 'fa-users', '#7b1fa2'], EMAIL: ['Email', 'fa-envelope', '#1565c0'], VIEC: ['Việc cần làm', 'fa-check-square', '#e65100'] };
    var TT = { 0: '', 1: 'Chờ xử lý', 2: 'Xong', 3: 'Đã huỷ' };
    function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
    function ngay(v, gio) { if (!v) return ''; var d = new Date(v); return isNaN(d) ? String(v) : kendo.toString(d, gio ? 'dd/MM/yyyy HH:mm' : 'dd/MM/yyyy'); }
    function api(id, obj) {
        return fetch('/Home/HdApi/' + id, {
            method: 'POST', credentials: 'same-origin',
            headers: { 'Content-Type': 'application/json; charset=utf-8', 'X-Requested-With': 'XMLHttpRequest' }, body: JSON.stringify(obj || {})
        }).then(function (r) { return r.json(); }).then(function (j) { if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || 'Lỗi gọi máy chủ'); return j.Data; });
    }
    var _nd = null;
    function nguoiDung() { return _nd ? Promise.resolve(_nd) : api('nguoi-dung', {}).then(function (d) { _nd = d || []; return _nd; }); }

    function dong(r) {
        var l = LOAI[r.Loai] || LOAI.GHICHU, cho = r.TrangThai === 1;
        return '<div class="sbhd-dong' + (r.QuaHan ? ' qua-han' : '') + (r.TrangThai >= 2 ? ' xong' : '') + '" data-id="' + esc(r.Id) + '">' +
            '<span class="sbhd-ic" style="background:' + l[2] + '"><i class="fas ' + l[1] + '"></i></span>' +
            '<div class="sbhd-than"><div class="sbhd-dau"><b>' + esc(r.TieuDe || l[0]) + '</b>' +
            (r.HanXuLy ? '<span class="sbhd-han">⏰ ' + ngay(r.HanXuLy) + (r.QuaHan ? ' · quá hạn' : '') + '</span>' : '') +
            (r.NguoiDuocGiao ? '<span class="sbhd-giao">→ ' + esc(r.NguoiDuocGiao) + '</span>' : '') +
            (TT[r.TrangThai] ? '<span class="sbhd-tt tt' + r.TrangThai + '">' + TT[r.TrangThai] + '</span>' : '') + '</div>' +
            (r.NoiDung ? '<div class="sbhd-nd">' + esc(r.NoiDung).replace(/\n/g, '<br>') + '</div>' : '') +
            (r.KetQua ? '<div class="sbhd-kq">✔ ' + esc(r.KetQua) + '</div>' : '') +
            '<div class="sbhd-chan">' + l[0] + ' · ' + esc(r.TenNguoiTao || r.NguoiTao || '') + ' · ' + ngay(r.NgayTao, true) +
            (cho ? ' · <a href="javascript:void(0)" class="sbhd-xong">Đánh dấu xong</a> · <a href="javascript:void(0)" class="sbhd-huy">Huỷ</a>' : '') +
            ' · <a href="javascript:void(0)" class="sbhd-sua">Sửa</a> · <a href="javascript:void(0)" class="sbhd-xoa">Xoá</a></div></div></div>';
    }

    function form(o, nd) {
        o = o || {};
        return '<form class="sbhd-form"><input type="hidden" name="Id" value="' + esc(o.Id || '') + '">' +
            '<div class="sbhd-loai">' + Object.keys(LOAI).map(function (k) { return '<label><input type="radio" name="Loai" value="' + k + '"' + ((o.Loai || 'GHICHU') === k ? ' checked' : '') + '><span><i class="fas ' + LOAI[k][1] + '"></i> ' + LOAI[k][0] + '</span></label>'; }).join('') + '</div>' +
            '<input class="form-control" name="TieuDe" maxlength="300" placeholder="Tiêu đề (VD: Gọi xác nhận lịch nghiệm thu)" value="' + esc(o.TieuDe || '') + '">' +
            '<textarea class="form-control" name="NoiDung" rows="3" placeholder="Nội dung / ghi chú…">' + esc(o.NoiDung || '') + '</textarea>' +
            '<div class="sbhd-hang"><label>Hạn xử lý<input type="date" class="form-control" name="HanXuLy" value="' + (o.HanXuLy ? kendo.toString(new Date(o.HanXuLy), 'yyyy-MM-dd') : '') + '"></label>' +
            '<label>Giao cho<select class="form-control" name="NguoiDuocGiaoId"><option value="">— không giao —</option>' +
            nd.map(function (u) { return '<option value="' + u.Id + '"' + (String(o.NguoiDuocGiaoId || '') === String(u.Id) ? ' selected' : '') + '>' + esc(u.HoTen || u.UserName) + '</option>'; }).join('') + '</select></label>' +
            '<button type="submit" class="btn btn-primary"><i class="fas fa-save"></i> ' + (o.Id ? 'Cập nhật' : 'Lưu') + '</button>' +
            (o.Id ? '<button type="button" class="btn btn-light sbhd-boqua">Bỏ sửa</button>' : '') + '</div></form>';
    }

    function moCuaSo(refType, refId, tieuDe, refUrl, onDoi) {
        if (!refId) { alert('Hãy lưu bản ghi trước.'); return; }
        var $w = $('<div class="sbhd-win"><div class="sbhd-f"></div><div class="sbhd-ds"><div class="sbhd-rong">Đang tải…</div></div></div>').appendTo('body');
        var w = $w.kendoWindow({ title: '💬 Hoạt động' + (tieuDe ? ' — ' + tieuDe : ''), modal: true, width: 720, maxHeight: '90vh', actions: ['Close'],
            close: function () { if (onDoi) onDoi(); setTimeout(function () { w.destroy(); $w.remove(); }, 50); } }).data('kendoWindow');
        w.center().open();
        var ds = [];
        function veForm(o) { nguoiDung().then(function (nd) { $w.find('.sbhd-f').html(form(o, nd)); }); }
        function nap() {
            return api('danh-sach', { RefType: refType, RefId: refId }).then(function (rows) {
                ds = rows || [];
                $w.find('.sbhd-ds').html(ds.length ? ds.map(dong).join('') : '<div class="sbhd-rong">Chưa có hoạt động nào. Ghi chú, lịch gọi/họp hoặc việc cần làm sẽ hiện ở đây.</div>');
            }).catch(function (e) { $w.find('.sbhd-ds').html('<div class="sbhd-rong text-danger">' + esc(e.message) + '</div>'); });
        }
        $w.on('submit', '.sbhd-form', function (e) {
            e.preventDefault(); var f = this;
            var d = { Id: f.Id.value || null, RefType: refType, RefId: refId, RefTen: tieuDe || '', RefUrl: refUrl || location.pathname + location.search,
                Loai: $(f).find('[name=Loai]:checked').val(), TieuDe: f.TieuDe.value, NoiDung: f.NoiDung.value, HanXuLy: f.HanXuLy.value || null, NguoiDuocGiaoId: f.NguoiDuocGiaoId.value || null };
            api('luu', d).then(function () { veForm(null); nap(); }).catch(function (er) { alert(er.message); });
        });
        $w.on('click', '.sbhd-boqua', function () { veForm(null); });
        $w.on('click', '.sbhd-sua', function () { var id = $(this).closest('.sbhd-dong').data('id'); veForm(ds.filter(function (x) { return String(x.Id) === String(id); })[0]); $w.find('.sbhd-f')[0].scrollIntoView(); });
        $w.on('click', '.sbhd-xong,.sbhd-huy', function () {
            var id = $(this).closest('.sbhd-dong').data('id'), xong = $(this).hasClass('sbhd-xong');
            var kq = xong ? prompt('Kết quả (không bắt buộc):', '') : null; if (xong && kq === null) return;
            api(xong ? 'xong' : 'huy', { Id: id, KetQua: kq || null }).then(nap).catch(function (er) { alert(er.message); });
        });
        $w.on('click', '.sbhd-xoa', function () { if (!confirm('Xoá hoạt động này?')) return; api('xoa', { Id: $(this).closest('.sbhd-dong').data('id') }).then(nap).catch(function (er) { alert(er.message); }); });
        veForm(null); nap();
    }
    function nut(refType, id, tieuDe, refUrl) {
        if (!id) return '';
        return '<button type="button" class="sbhd-nut" title="Hoạt động & ghi chú" onclick="event.stopPropagation();SBHD.moCuaSo(\'' + refType + '\',\'' + id + '\',' + JSON.stringify(String(tieuDe || '')).replace(/"/g, '&quot;') + ',' + JSON.stringify(String(refUrl || '')).replace(/"/g, '&quot;') + ')"><i class="far fa-comment-dots"></i></button>';
    }

    var css = '.sbhd-win .sbhd-form{display:flex;flex-direction:column;gap:10px;margin-bottom:18px;padding-bottom:16px;border-bottom:1px solid var(--border-color, #e5e9ef)}' +
        '.sbhd-loai{display:flex;flex-wrap:wrap;gap:6px}.sbhd-loai label{margin:0;cursor:pointer}.sbhd-loai input{display:none}' +
        '.sbhd-loai span{display:inline-flex;align-items:center;gap:6px;min-height:36px;padding:0 12px;border:1px solid var(--border-color-second, #d5deeb);border-radius:18px;font-size:.88rem;color:var(--color-label, #41506a)}' +
        '.sbhd-loai input:checked+span{background:var(--primary-color,#3166B3);border-color:var(--primary-color,#3166B3);color:#fff}' +
        '.sbhd-hang{display:flex;gap:13px;align-items:flex-end;flex-wrap:wrap}.sbhd-hang label{display:flex;flex-direction:column;gap:4px;margin:0;font-size:.82rem;color:var(--text-muted, #6b778c);flex:1;min-width:160px}' +
        '.sbhd-hang .btn{min-height:41px}' +
        '.sbhd-dong{display:flex;gap:12px;padding:12px 4px;border-bottom:1px dashed var(--border-color, #e5e9ef)}.sbhd-dong.xong{opacity:.65}.sbhd-dong.qua-han .sbhd-han{color:var(--color-danger-text, #c5221f);font-weight:700}' +
        '.sbhd-ic{flex:0 0 32px;height:32px;border-radius:50%;color:#fff;display:flex;align-items:center;justify-content:center;font-size:13px}' +
        '.sbhd-than{flex:1;min-width:0}.sbhd-dau{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.sbhd-han,.sbhd-giao{font-size:.82rem;color:var(--text-muted, #6b778c)}' +
        '.sbhd-tt{font-size:.72rem;font-weight:700;border-radius:9px;padding:1px 8px;background:var(--primary-subtle, #eef3fb);color:var(--primary-color, #3166B3)}.sbhd-tt.tt2{background:var(--color-success-bg, #e6f4ea);color:var(--color-success-text, #1e8e3e)}.sbhd-tt.tt3{background:var(--bg-body, #f1f3f4);color:var(--text-muted, #80868b)}' +
        '.sbhd-nd{margin-top:4px;white-space:normal;word-break:break-word}.sbhd-kq{margin-top:4px;color:var(--color-success-text, #1e8e3e);font-size:.9rem}.sbhd-chan{margin-top:4px;font-size:.78rem;color:var(--text-muted, #8a94a6)}' +
        '.sbhd-rong{padding:18px;text-align:center;color:var(--text-muted, #8a94a6)}' +
        '.sbhd-nut{border:0;background:transparent;color:var(--text-muted, #9aa6b8);padding:2px 6px;border-radius:6px;cursor:pointer;min-height:0!important}.sbhd-nut:hover{background:var(--primary-subtle, #eef3fb);color:var(--primary-color,#3166B3)}';
    var st = document.createElement('style'); st.textContent = css; document.head.appendChild(st);
    window.SBHD = { api: api, moCuaSo: moCuaSo, nut: nut, LOAI: LOAI, dong: dong };
})();
