/* 06/12/2026 — UỶ QUYỀN TÀI KHOẢN (màn /TaiKhoan/UyQuyen). Gọi FE /TaiKhoan/UyQuyenGoi?lenh=… → BE api/taikhoan/uyquyen-*.
   Mọi chữ từ dữ liệu (tên, lý do…) đều thoát HTML trước khi chèn. Thiết kế: DOCUMENTS/HeThong/UyQuyen_TaiKhoan_06-12.md */
(function () {
    'use strict';
    var $ = function (s, g) { return (g || document).querySelector(s); };
    var $$ = function (s, g) { return Array.prototype.slice.call((g || document).querySelectorAll(s)); };
    var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
    var ngay = function (v) { if (!v) return ''; var d = new Date(v); return isNaN(d) ? esc(v) : ('0' + d.getDate()).slice(-2) + '/' + ('0' + (d.getMonth() + 1)).slice(-2) + '/' + d.getFullYear(); };
    var gio = function (v) { if (!v) return ''; var d = new Date(v); return isNaN(d) ? esc(v) : ngay(v) + ' ' + ('0' + d.getHours()).slice(-2) + ':' + ('0' + d.getMinutes()).slice(-2); };
    var iso = function (d) { return d.getFullYear() + '-' + ('0' + (d.getMonth() + 1)).slice(-2) + '-' + ('0' + d.getDate()).slice(-2); };
    var bao = function (m, loi) { if (window.toastr) { loi ? toastr.error(m) : toastr.success(m); } else alert(m); };
    var TT = { HIEULUC: 'Đang hiệu lực', CHUA: 'Chưa đến ngày', HETHAN: 'Hết hạn', THUHOI: 'Đã thu hồi', KHOA: 'Tài khoản bị khoá' };
    var HD = { TAO: 'Tạo', SUA: 'Sửa', THUHOI: 'Thu hồi', TRALAI: 'Người nhận trả lại', BATDAU: 'Bắt đầu làm thay', KETTHUC: 'Thoát làm thay', THAOTAC: 'Thao tác', TUCHOI: 'Bị chặn' };
    var QUYEN = [['IsXem', 'x', 'Xem'], ['IsThem', 't', 'Thêm'], ['IsCapNhat', 'u', 'Sửa'], ['IsXoa', 'd', 'Xoá'], ['IsDuyet', 'a', 'Duyệt'], ['IsThongKe', 'k', 'Thống kê']];

    function goi(lenh, du) {
        return fetch('/TaiKhoan/UyQuyenGoi?lenh=' + encodeURIComponent(lenh), {
            method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest' }, body: JSON.stringify(du || {}), credentials: 'same-origin'
        }).then(function (r) { return r.json(); }).then(function (r) {
            if (!r || !r.IsSuccess) throw new Error((r && r.Message) || 'Lỗi xử lý uỷ quyền');
            try { return r.Data ? JSON.parse(r.Data) : null; } catch (e) { return r.Data; }
        });
    }

    var trang = $('#uqTrang'); if (!trang) return;
    var tab = (new URLSearchParams(location.search).get('tab') || 'cap').toLowerCase();
    var dsHienTai = [];

    // ---------- Popup chung: ✕ / nút Đóng / Esc / bấm nền ----------
    function mo(id) { var n = $(id); n.classList.add('mo'); n.setAttribute('aria-hidden', 'false'); }
    function dong(n) { n.classList.remove('mo'); n.setAttribute('aria-hidden', 'true'); }
    $$('.uq-nen').forEach(function (n) {
        n.addEventListener('click', function (e) { if (e.target === n || e.target.closest('[data-dong]')) dong(n); });
    });
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape') $$('.uq-nen.mo').forEach(dong); });

    // ---------- Danh sách ----------
    function chonTab(t) {
        tab = t;
        $$('.uq-tabs button').forEach(function (b) { b.classList.toggle('on', b.getAttribute('data-tab') === t); });
        var u = new URL(location.href); u.searchParams.set('tab', t); history.replaceState(null, '', u);
        napDs();
    }
    $$('.uq-tabs button').forEach(function (b) { b.addEventListener('click', function () { chonTab(b.getAttribute('data-tab')); }); });
    if (!$('.uq-tabs button[data-tab="' + tab + '"]')) tab = 'cap';

    function napDs() {
        var khung = $('#uqKhung');
        khung.innerHTML = '<div class="uq-rong">Đang tải…</div>';
        if (tab === 'nhatky') return napNhatKy(khung, null);
        goi('danh-sach', { Loai: tab === 'nhan' ? 'NHAN' : tab === 'tatca' ? 'TATCA' : 'CAP' }).then(function (ds) {
            dsHienTai = ds || [];
            if (!dsHienTai.length) { khung.innerHTML = '<div class="uq-rong">' + (tab === 'nhan' ? 'Bạn chưa được ai uỷ quyền.' : 'Không có dữ liệu') + '</div>'; return; }
            var cotNguoi = tab === 'cap' ? 'Người nhận' : tab === 'nhan' ? 'Người uỷ quyền' : 'Người uỷ quyền → người nhận';
            var h = '<table class="uq-bang"><thead><tr><th>' + cotNguoi + '</th><th>Phạm vi</th><th>Thời hạn</th><th>Lý do</th><th>Tình trạng</th><th style="text-align:right">Thao tác</th></tr></thead><tbody>';
            dsHienTai.forEach(function (r, i) {
                var ten = function (t, u) { return '<b>' + esc(t || u) + '</b><div class="uq-phu">' + esc(u) + '</div>'; };
                var nguoi = tab === 'cap' ? ten(r.NguoiNhanTen, r.NguoiNhanUser) : tab === 'nhan' ? ten(r.NguoiUyQuyenTen, r.NguoiUyQuyenUser)
                    : ten(r.NguoiUyQuyenTen, r.NguoiUyQuyenUser) + '<div class="uq-phu">→ ' + esc(r.NguoiNhanTen || r.NguoiNhanUser) + ' (' + esc(r.NguoiNhanUser) + ')</div>';
                var pham = (r.ToanBo ? '<span class="uq-chip">Toàn bộ</span>' : '<span class="uq-chip">' + (r.SoMan || 0) + ' màn</span>') + (r.ChoLamThay ? '<span class="uq-chip lt">Làm thay</span>' : '');
                var han = ngay(r.TuNgay) + ' → ' + (r.DenNgay ? ngay(r.DenNgay) : '<b>vĩnh viễn</b>');
                var tt = '<span class="uq-chip ' + esc(r.TinhTrang) + '">' + esc(TT[r.TinhTrang] || r.TinhTrang) + '</span>'
                    + (r.TrangThai === 0 && r.NguoiThuHoi ? '<div class="uq-phu">' + esc(r.NguoiThuHoi) + ' · ' + gio(r.NgayThuHoi) + '</div>' : '');
                var nut = '<button type="button" class="btn btn-light btn-sm uq-nut" data-xem="' + i + '"><i class="fas fa-eye mr-1"></i>Xem</button>';
                if (r.TrangThai === 1) {
                    if (tab === 'cap') nut += '<button type="button" class="btn btn-light btn-sm uq-nut" data-sua="' + i + '"><i class="fas fa-pen mr-1"></i>Sửa</button>';
                    if (tab === 'nhan' && r.TinhTrang === 'HIEULUC' && r.ToanBo && r.ChoLamThay)
                        nut += '<button type="button" class="btn btn-light btn-sm uq-nut text-primary" data-lamthay="' + i + '"><i class="fas fa-user-friends mr-1"></i>Làm thay</button>';
                    nut += '<button type="button" class="btn btn-light btn-sm uq-nut text-danger" data-thuhoi="' + i + '"><i class="fas fa-ban mr-1"></i>' + (tab === 'nhan' ? 'Trả lại' : 'Thu hồi') + '</button>';
                }
                h += '<tr><td>' + nguoi + '</td><td>' + pham + '</td><td style="white-space:nowrap">' + han + '</td><td>' + esc(r.LyDo) + '</td><td>' + tt + '</td><td class="uq-tt">' + nut + '</td></tr>';
            });
            khung.innerHTML = h + '</tbody></table>';
        }).catch(function (e) { khung.innerHTML = '<div class="uq-rong text-danger">' + esc(e.message) + '</div>'; });
    }

    $('#uqKhung').addEventListener('click', function (e) {
        var b = e.target.closest('button'); if (!b) return;
        var r = function (k) { return dsHienTai[+b.getAttribute(k)]; };
        if (b.hasAttribute('data-xem')) xem(r('data-xem'));
        else if (b.hasAttribute('data-sua')) moForm(r('data-sua'));
        else if (b.hasAttribute('data-thuhoi')) thuHoi(r('data-thuhoi'));
        else if (b.hasAttribute('data-lamthay')) lamThay(r('data-lamthay'));
    });

    function napNhatKy(khung, uyQuyenId) {
        return goi('nhat-ky', { Id: uyQuyenId }).then(function (ds) {
            ds = ds || [];
            if (!ds.length) { khung.innerHTML = '<div class="uq-rong" style="min-height:120px">Chưa có thao tác làm thay.</div>'; return; }
            var h = '<table class="uq-bang"><thead><tr><th>Thời gian</th><th>Người thực hiện</th><th>Làm thay cho</th><th>Hành động</th><th>Lệnh</th></tr></thead><tbody>';
            ds.forEach(function (r) {
                h += '<tr><td style="white-space:nowrap">' + gio(r.ThoiGian) + '</td><td>' + esc(r.NguoiThucHien) + '</td><td>' + esc(r.LamThayCho) + '</td><td>' + esc(HD[r.HanhDong] || r.HanhDong)
                    + '</td><td class="uq-phu" style="word-break:break-all">' + esc(r.DuongDan) + (r.IP ? ' · ' + esc(r.IP) : '') + '</td></tr>';
            });
            khung.innerHTML = h + '</tbody></table>';
        }).catch(function (e) { khung.innerHTML = '<div class="uq-rong text-danger">' + esc(e.message) + '</div>'; });
    }

    // ---------- Chi tiết ----------
    function xem(r) {
        var than = $('#uqXemThan');
        than.innerHTML = '<div class="uq-rong" style="min-height:120px">Đang tải…</div>'; mo('#uqXem');
        goi('chi-tiet', { Id: r.Id }).then(function (ct) {
            var h = '<div class="uq-luoi2">'
                + '<div><div class="uq-phu">Người uỷ quyền</div><b>' + esc(r.NguoiUyQuyenTen || r.NguoiUyQuyenUser) + '</b> (' + esc(r.NguoiUyQuyenUser) + ')</div>'
                + '<div><div class="uq-phu">Người nhận</div><b>' + esc(r.NguoiNhanTen || r.NguoiNhanUser) + '</b> (' + esc(r.NguoiNhanUser) + ')</div>'
                + '<div><div class="uq-phu">Thời hạn</div>' + ngay(r.TuNgay) + ' → ' + (r.DenNgay ? ngay(r.DenNgay) : 'vĩnh viễn') + '</div>'
                + '<div><div class="uq-phu">Tình trạng</div><span class="uq-chip ' + esc(r.TinhTrang) + '">' + esc(TT[r.TinhTrang] || r.TinhTrang) + '</span>' + (r.ChoLamThay ? '<span class="uq-chip lt">Cho làm thay</span>' : '') + '</div>'
                + '</div><div><div class="uq-phu">Lý do</div>' + esc(r.LyDo) + (r.LyDoThuHoi ? '<div class="uq-phu mt-1">Lý do thu hồi: ' + esc(r.LyDoThuHoi) + '</div>' : '') + '</div>';
            h += '<div><b>Phạm vi</b>';
            if (r.ToanBo) h += '<div>Toàn bộ quyền hiện tại của người uỷ quyền (trừ màn quản trị tài khoản / phân quyền / cấu hình hệ thống).</div>';
            else {
                h += '<div class="uq-pv mt-1"><table><thead><tr><th>Màn</th>' + QUYEN.map(function (q) { return '<th>' + q[2] + '</th>'; }).join('') + '</tr></thead><tbody>';
                (ct.PhamVi || []).forEach(function (p) {
                    h += '<tr><td>' + esc(p.TenMan) + '<div class="uq-phu">' + esc(p.TenNhom) + '</div></td>' + QUYEN.map(function (q) { return '<td>' + (p[q[0]] ? '✓' : '') + '</td>'; }).join('') + '</tr>';
                });
                h += '</tbody></table></div>';
            }
            h += '</div><div><b>Lịch sử</b><table class="uq-bang mt-1"><tbody>';
            (ct.LichSu || []).forEach(function (l) { h += '<tr><td style="white-space:nowrap">' + gio(l.ThoiGian) + '</td><td>' + esc(HD[l.HanhDong] || l.HanhDong) + '</td><td>' + esc(l.NguoiThucHien) + '</td></tr>'; });
            h += '</tbody></table></div><div><b>Nhật ký làm thay</b><div id="uqXemNk" class="mt-1"></div></div>';
            than.innerHTML = h;
            napNhatKy($('#uqXemNk'), r.Id);
        }).catch(function (e) { than.innerHTML = '<div class="text-danger">' + esc(e.message) + '</div>'; });
    }

    // ---------- Thu hồi / trả lại ----------
    function thuHoi(r) {
        var tra = tab === 'nhan';
        var lyDo = prompt((tra ? 'Trả lại uỷ quyền của ' + (r.NguoiUyQuyenTen || r.NguoiUyQuyenUser) : 'Thu hồi uỷ quyền cho ' + (r.NguoiNhanTen || r.NguoiNhanUser)) + '?\nLý do (không bắt buộc):', '');
        if (lyDo === null) return;
        goi('thu-hoi', { Id: r.Id, LyDo: lyDo }).then(function () { bao(tra ? 'Đã trả lại uỷ quyền' : 'Đã thu hồi uỷ quyền'); napDs(); }).catch(function (e) { bao(e.message, true); });
    }

    // ---------- Làm thay ----------
    function lamThay(r) {
        if (!confirm('Bật chế độ làm thay cho ' + (r.NguoiUyQuyenTen || r.NguoiUyQuyenUser) + '?\nMọi thao tác sẽ được xử lý như người này và ghi nhật ký người thực hiện là bạn.')) return;
        fetch('/TaiKhoan/UyQuyenLamThay?id=' + encodeURIComponent(r.NguoiUyQuyenId), { method: 'POST', credentials: 'same-origin', headers: { 'X-Requested-With': 'XMLHttpRequest' } })
            .then(function (x) { return x.json(); })
            .then(function (x) { if (!x.IsSuccess) throw new Error(x.Message || 'Không bật được làm thay'); location.href = '/'; })
            .catch(function (e) { bao(e.message, true); });
    }
    function thoatLamThay() {
        fetch('/TaiKhoan/UyQuyenThoatLamThay', { method: 'POST', credentials: 'same-origin', headers: { 'X-Requested-With': 'XMLHttpRequest' } })
            .then(function () { location.reload(); });
    }

    // ---------- Form tạo / sửa ----------
    var dangSua = null, taiKhoan = null, quyenToi = null;
    function napTaiKhoan(chon) {
        var p = taiKhoan ? Promise.resolve(taiKhoan) : goi('tai-khoan', {}).then(function (d) { taiKhoan = d || []; return taiKhoan; });
        return p.then(function () { locTaiKhoan(chon); });
    }
    function locTaiKhoan(chon) {
        var tk = ($('#uqTim').value || '').trim().toLowerCase(), sel = $('#uqNhan'), cu = chon != null ? chon : sel.value;
        var ds = taiKhoan.filter(function (t) { return !tk || sbCo((String(t.HoTen || '') + ' ' + t.UserName + ' ' + (t.PhongBan || '')), tk) || t.Id === cu; });
        sel.innerHTML = '<option value="">— Chọn người nhận —</option>' + ds.map(function (t) {
            return '<option value="' + esc(t.Id) + '"' + (t.Id === cu ? ' selected' : '') + '>' + esc((t.HoTen || t.UserName) + ' (' + t.UserName + ')' + (t.PhongBan ? ' · ' + t.PhongBan : '')) + '</option>';
        }).join('');
    }
    $('#uqTim').addEventListener('input', function () { if (taiKhoan) locTaiKhoan(); });

    function napQuyen(daChon) {
        var p = quyenToi ? Promise.resolve(quyenToi) : goi('quyen-cua-toi', {}).then(function (d) { quyenToi = d || []; return quyenToi; });
        return p.then(function () {
            var chon = {}; (daChon || []).forEach(function (x) { chon[x.ControllerName] = x; });
            var nhom = null, h = '<table><thead><tr><th>Màn</th>' + QUYEN.map(function (q) { return '<th>' + q[2] + '</th>'; }).join('') + '</tr></thead><tbody>';
            if (!quyenToi.length) h += '<tr><td colspan="7">Bạn chưa có quyền nào uỷ quyền được.</td></tr>';
            quyenToi.forEach(function (m) {
                if (m.TenNhom !== nhom) { nhom = m.TenNhom; h += '<tr class="nhom" data-nhom="' + esc(nhom) + '"><td colspan="7"><label style="margin:0;display:inline-flex;gap:6px;align-items:center"><input type="checkbox" data-canhom="' + esc(nhom) + '" /> ' + esc(nhom) + '</label></td></tr>'; }
                var c = chon[m.ControllerName] || {};
                h += '<tr data-c="' + esc(m.ControllerName) + '" data-g="' + esc(m.TenNhom) + '" data-ten="' + esc((m.TenMan + ' ' + m.TenNhom).toLowerCase()) + '"><td>' + esc(m.TenMan) + '</td>'
                    + QUYEN.map(function (q) { return '<td>' + (m[q[0]] ? '<input type="checkbox" data-q="' + q[1] + '"' + (c[q[0]] ? ' checked' : '') + ' aria-label="' + q[2] + '" />' : '<span class="uq-phu">—</span>') + '</td>'; }).join('') + '</tr>';
            });
            $('#uqPv').innerHTML = h + '</tbody></table>';
        });
    }
    $('#uqPv').addEventListener('change', function (e) {
        var g = e.target.getAttribute('data-canhom'); if (g == null) return;
        $$('#uqPv tr[data-g]').forEach(function (tr) { if (tr.getAttribute('data-g') === g && tr.style.display !== 'none') $$('input[data-q]', tr).forEach(function (i) { i.checked = e.target.checked; }); });
    });
    $('#uqPvTim').addEventListener('input', function () {
        var tk = this.value.trim().toLowerCase();
        $$('#uqPv tr[data-c]').forEach(function (tr) { tr.style.display = !tk || tr.getAttribute('data-ten').indexOf(tk) >= 0 ? '' : 'none'; });
        $$('#uqPv tr.nhom').forEach(function (tr) { tr.style.display = tk ? 'none' : ''; });
    });

    function capNhatPham() {
        var toanBo = $('input[name="uqPham"]:checked').value === '1';
        $('#uqPvKhoi').style.display = toanBo ? 'none' : '';
        $('#uqLamThay').disabled = !toanBo; if (!toanBo) $('#uqLamThay').checked = false;
        if (!toanBo && !$('#uqPv').innerHTML) napQuyen(dangSua && dangSua._pv);
    }
    $$('input[name="uqPham"]').forEach(function (r) { r.addEventListener('change', capNhatPham); });
    $('#uqVinhVien').addEventListener('change', function () { $('#uqDen').disabled = this.checked; if (this.checked) $('#uqDen').value = ''; });

    function moForm(r) {
        dangSua = r || null;
        $('#uqFormTieuDe').textContent = r ? 'Sửa uỷ quyền' : 'Uỷ quyền mới';
        $('#uqTim').value = ''; $('#uqPvTim').value = ''; $('#uqPv').innerHTML = '';
        $('input[name="uqPham"][value="' + (r && !r.ToanBo ? '0' : '1') + '"]').checked = true;
        $('#uqLamThay').checked = !!(r && r.ChoLamThay);
        $('#uqTu').value = r ? String(r.TuNgay).slice(0, 10) : iso(new Date());
        $('#uqVinhVien').checked = !!(r && !r.DenNgay);
        $('#uqDen').disabled = $('#uqVinhVien').checked;
        $('#uqDen').value = r && r.DenNgay ? String(r.DenNgay).slice(0, 10) : '';
        $('#uqLyDo').value = r ? (r.LyDo || '') : '';
        mo('#uqForm');
        napTaiKhoan(r ? r.NguoiNhanId : '').catch(function (e) { bao(e.message, true); });
        var tiep = r && !r.ToanBo ? goi('chi-tiet', { Id: r.Id }).then(function (ct) { r._pv = ct.PhamVi || []; }) : Promise.resolve();
        tiep.then(capNhatPham).catch(function (e) { bao(e.message, true); });
    }
    $('#uqThem').addEventListener('click', function () { moForm(null); });

    $('#uqLuu').addEventListener('click', function () {
        var toanBo = $('input[name="uqPham"]:checked').value === '1';
        var du = {
            Id: dangSua ? dangSua.Id : null, NguoiNhanId: $('#uqNhan').value, ToanBo: toanBo, ChoLamThay: toanBo && $('#uqLamThay').checked,
            TuNgay: $('#uqTu').value, DenNgay: $('#uqVinhVien').checked ? null : ($('#uqDen').value || null), LyDo: $('#uqLyDo').value.trim(), PhamVi: []
        };
        if (!du.NguoiNhanId) return bao('Chọn người nhận uỷ quyền', true);
        if (!du.TuNgay) return bao('Chọn ngày bắt đầu', true);
        if (!du.DenNgay && !$('#uqVinhVien').checked) return bao('Chọn đến ngày hoặc tích «Vĩnh viễn»', true);
        if (!du.LyDo) return bao('Nhập lý do uỷ quyền', true);
        if (!toanBo) {
            $$('#uqPv tr[data-c]').forEach(function (tr) {
                var p = { c: tr.getAttribute('data-c'), x: 0, t: 0, u: 0, d: 0, a: 0, k: 0 }, co = false;
                $$('input[data-q]', tr).forEach(function (i) { if (i.checked) { p[i.getAttribute('data-q')] = 1; co = true; } });
                if (co) du.PhamVi.push(p);
            });
            if (!du.PhamVi.length) return bao('Chọn ít nhất một màn và thao tác', true);
        }
        if (du.ChoLamThay && !confirm('«Cho làm thay»: người nhận xử lý dữ liệu như chính bạn (duyệt, giao việc…). Tiếp tục?')) return;
        var nut = this; nut.disabled = true;
        goi('luu', du).then(function () { bao('Đã lưu uỷ quyền — người nhận đã được thông báo'); dong($('#uqForm')); if (tab !== 'cap' && tab !== 'tatca') chonTab('cap'); else napDs(); })
            .catch(function (e) { bao(e.message, true); }).then(function () { nut.disabled = false; });
    });

    window.SBUyQuyen = { thoatLamThay: thoatLamThay, nap: napDs };
    chonTab(tab);
})();
