/* 07/12/2026 — «＋ Thêm» danh mục ngay trong ô chọn của màn nghiệp vụ.
   Chủ dự án: «những gì liên quan đến thao tác bổ sung đến quản lý thì cho gọi trực tiếp trong chức năng đó» (sau khi chỉ admin quản lý danh mục).
   · Tự nhận ô chọn Kendo (DropDownList / ComboBox) đọc từ /<DanhMuc>/… (vd /ChucDanh/GetAllCombobox, /GiaiDoanDuAn/GetAllComboBox) hoặc có data-sb-dm="loai".
   · Nút «＋ Thêm …» ở chân danh sách chỉ hiện khi người dùng có Thêm/Sửa ở một màn nghiệp vụ dùng danh mục (/Home/DmThemNhanhQuyen — quyền dùng chung).
   · Chỉ THÊM (trùng tên → chọn bản có sẵn); sửa/xoá/gộp vẫn ở màn danh mục (admin). BE kiểm quyền thật + ghi nhật ký DM_THEMNHANH_LS.
   · Bỏ qua ô lọc (id bắt đầu bằng «Filter»), ô khoá/chỉ đọc; tắt từng ô bằng data-sb-dm="0". */
(function (w, $) {
    'use strict';
    if (!$ || !w.kendo || !kendo.ui || w.SBDmThemNhanh) return;
    var LOAI = ['chucdanh', 'nhomchucdanh', 'chucvu', 'loaihopdonglaodong', 'hinhthucdaotao', 'hinhthuckhenthuong', 'danhhieukhenthuong', 'dantoc', 'tongiao',
        'loaitaisan', 'chungloaitaisan', 'hangsanxuat', 'donvitinh', 'loaiduan', 'giaidoanduan', 'congviectronggiaidoan', 'loaihoso',
        'loaitaichinh', 'lydo', 'phanloaithuchi', 'nganhang', 'loaicongviec', 'loaihopdong', 'loaihanghoa'];
    var TEN = { chucdanh: 'chức danh', nhomchucdanh: 'nhóm chức danh', chucvu: 'chức vụ', loaihopdonglaodong: 'loại HĐLĐ', hinhthucdaotao: 'hình thức đào tạo',
        hinhthuckhenthuong: 'hình thức khen thưởng', danhhieukhenthuong: 'danh hiệu', dantoc: 'dân tộc', tongiao: 'tôn giáo', loaitaisan: 'loại tài sản',
        chungloaitaisan: 'chủng loại', hangsanxuat: 'hãng sản xuất', donvitinh: 'đơn vị tính', loaiduan: 'loại dự án', giaidoanduan: 'giai đoạn',
        congviectronggiaidoan: 'công việc giai đoạn', loaihoso: 'loại hồ sơ', loaitaichinh: 'loại tài chính', lydo: 'lý do', phanloaithuchi: 'phân loại thu chi',
        nganhang: 'ngân hàng', loaicongviec: 'loại công việc', loaihopdong: 'loại hợp đồng', loaihanghoa: 'loại hàng hoá' };
    var quyen = {}, cho = {};

    function hoiQuyen(loai) {
        if (quyen[loai] !== undefined) return $.Deferred().resolve(quyen[loai]).promise();
        if (!cho[loai]) cho[loai] = $.getJSON('/Home/DmThemNhanhQuyen', { ds: loai }).then(function (r) {
            quyen[loai] = !!(r && r.IsSuccess && r.Data && r.Data[loai]); return quyen[loai];
        }, function () { quyen[loai] = false; return false; });
        return cho[loai];
    }

    function urlDoc(ds) {
        try { var r = ds && ds.transport && ds.transport.options && ds.transport.options.read; var u = r && (typeof r === 'string' ? r : r.url); return typeof u === 'function' ? u() : (u || ''); }
        catch (e) { return ''; }
    }
    function thamSoDoc(ds) {
        try {
            var r = ds.transport.options.read, d = r && r.data; d = typeof d === 'function' ? d() : d; var kq = {};
            if (d && typeof d === 'object') Object.keys(d).forEach(function (k) { if (/id$/i.test(k) && d[k]) kq[k] = String(d[k]); });
            return Object.keys(kq).length ? JSON.stringify(kq) : null;
        } catch (e) { return null; }
    }
    function loaiCua(wg) {
        var el = wg.element, dm = (el.attr('data-sb-dm') || '').toLowerCase();
        if (dm === '0' || /^filter/i.test(el.attr('id') || '') || el.is('[readonly],[disabled]')) return null;
        if (dm) return LOAI.indexOf(dm) >= 0 ? dm : null;
        var m = /^\/?([A-Za-z_]+)\//.exec(urlDoc(wg.dataSource).replace(/^https?:\/\/[^/]+/i, ''));
        var c = m && m[1].toLowerCase();
        return c && LOAI.indexOf(c) >= 0 ? c : null;
    }
    function chuGo(wg) { return $.trim((wg.filterInput && wg.filterInput.val()) || (wg.input && wg.input.is('input') ? wg.input.val() : '') || ''); }

    function gan(wg) {
        if (wg._sbDmTN !== undefined) return wg._sbDmTN && capNhatNut(wg);
        var loai = loaiCua(wg); wg._sbDmTN = null; if (!loai) return;
        hoiQuyen(loai).then(function (co) {
            if (!co || !wg.list) return;
            wg._sbDmTN = loai;
            var chan = $('<div class="sb-dmtn"><button type="button" class="sb-dmtn__nut"><i class="far fa-plus"></i><span></span></button></div>').appendTo(wg.list);
            chan.on('mousedown', function (e) { e.preventDefault(); });   // giữ ô không mất tiêu điểm trước khi bấm
            chan.find('button').on('click', function () { var t = chuGo(wg); try { wg.close(); } catch (e) { } moHop(wg, loai, t); });
            if (wg.filterInput) wg.filterInput.on('input.sbdmtn', function () { capNhatNut(wg); });
            else if (wg.input) wg.input.on('input.sbdmtn', function () { capNhatNut(wg); });
            capNhatNut(wg);
        });
    }
    function capNhatNut(wg) {
        var t = chuGo(wg), ten = TEN[wg._sbDmTN] || 'mục';
        $(wg.list).find('.sb-dmtn__nut span').text(t ? 'Thêm ' + ten + ' «' + (t.length > 40 ? t.slice(0, 40) + '…' : t) + '»' : 'Thêm ' + ten + ' mới…');
        return true;
    }

    function chonGiaTri(wg, id) {
        var vf = wg.options.dataValueField || 'Id', lo = String(id).toLowerCase(), giu = id;
        (wg.dataSource.data() || []).forEach(function (x) { var v = x && x[vf]; if (v != null && String(v).toLowerCase() === lo) giu = v; });
        wg.value(giu); wg.trigger('change');
    }
    function moHop(wg, loai, t) {
        var ten = TEN[loai] || 'mục';
        var nen = $('<div class="sb-dmtn-nen" role="dialog" aria-modal="true"><div class="sb-dmtn-hop">' +
            '<div class="sb-dmtn-hop__dau"><b><i class="far fa-plus"></i> Thêm ' + ten + '</b><button type="button" class="sb-dmtn-tat" title="Đóng (Esc)" aria-label="Đóng">✕</button></div>' +
            '<label>Tên ' + ten + '<input type="text" maxlength="250" class="form-control k-textbox" /></label>' +
            '<small>Trùng tên có sẵn thì chọn luôn bản có sẵn. Sửa / xoá / gộp danh mục: nhờ admin.</small>' +
            '<div class="sb-dmtn-hop__chan"><button type="button" class="sb-dmtn-huy">Huỷ</button><button type="button" class="sb-dmtn-luu"><i class="far fa-check"></i> Thêm &amp; chọn</button></div>' +
            '</div></div>').appendTo('body');
        var o = nen.find('input').val(t || '');
        function dong() { $(document).off('keydown.sbdmtn'); nen.remove(); }
        function luu() {
            var v = $.trim(o.val()); if (!v) { o.trigger('focus'); return; }
            var nut = nen.find('.sb-dmtn-luu').prop('disabled', true);
            $.ajax({ url: '/Home/DmThemNhanh', type: 'POST', contentType: 'application/json',
                data: JSON.stringify({ Loai: loai, Ten: v, ThamSo: thamSoDoc(wg.dataSource), Nguon: location.pathname + location.search }) })
                .done(function (r) {
                    if (!r || !r.IsSuccess || !r.Data) { nut.prop('disabled', false); thongBao('error', (r && r.Message) || 'Không thêm được.'); return; }
                    var d = r.Data; dong();
                    $.when(wg.dataSource.read()).always(function () { chonGiaTri(wg, d.Id); });
                    thongBao(d.DaCo ? 'info' : 'success', d.DaCo ? 'Đã có sẵn «' + d.Ten + '» — đã chọn.' : 'Đã thêm ' + ten + ' «' + d.Ten + '».');
                })
                .fail(function () { nut.prop('disabled', false); thongBao('error', 'Không kết nối được máy chủ.'); });
        }
        nen.on('click', function (e) { if (e.target === nen[0]) dong(); });
        nen.find('.sb-dmtn-tat,.sb-dmtn-huy').on('click', dong);
        nen.find('.sb-dmtn-luu').on('click', luu);
        o.on('keydown', function (e) { if (e.key === 'Enter') { e.preventDefault(); luu(); } });
        $(document).on('keydown.sbdmtn', function (e) { if (e.key === 'Escape') dong(); });
        setTimeout(function () { o.trigger('focus').select(); }, 30);
    }
    function thongBao(kieu, s) { if (w.toastr && toastr[kieu]) toastr[kieu](s); else if (kieu === 'error') alert(s); }

    ['DropDownList', 'ComboBox'].forEach(function (k) {
        var W = kendo.ui[k]; if (!W || !W.fn || !W.fn.open) return;
        var goc = W.fn.open;
        W.fn.open = function () { var kq = goc.apply(this, arguments); try { gan(this); } catch (e) { } return kq; };
    });
    w.SBDmThemNhanh = { gan: gan, loai: LOAI };
})(window, window.jQuery);
