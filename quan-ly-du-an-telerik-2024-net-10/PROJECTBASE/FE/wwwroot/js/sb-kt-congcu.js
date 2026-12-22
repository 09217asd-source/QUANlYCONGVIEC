/* sb-kt-congcu.js (30/11/2026) — Bộ công cụ chung PHÂN HỆ KẾ TOÁN, như phần mềm kế toán chuyên nghiệp:
   - SBKT.dinhKem(refType, refId, tieuDe, onDoi)   : cửa sổ đính kèm chứng từ gốc (tải lên nhiều tệp/kéo thả, xem, tải về, xóa)
   - SBKT.demDinhKem(refType, ids)                  : Promise {refId(lowercase): số tệp} để hiện huy hiệu 📎 trên lưới
   - SBKT.nutDinhKem(refType, id, so)               : HTML nút 📎 (dùng trong template cột lưới)
   - SBKT.nhapExcel(loai, {cheDo, xong})            : cửa sổ nhập Excel theo mẫu (TAIKHOAN | BUTTOAN | HOADON | TSCD), báo lỗi theo dòng
   - SBKT.taiMau(loai)                              : tải file Excel mẫu
   - SBKT.xuatExcel(ten, cot, dong) / xuatLuoi(grid, ten) / xuatBang(table, ten) : xuất Excel
   - SBKT.api(id, obj)                              : gọi /KeToan/KtTienIch/{id} → BE api/ketoan-tienich/{id}
   Cột mẫu trùng danh sách COT trong CORE/REPONSITORY/KETOAN/KeToanTienIchService.cs. */
(function () {
    if (window.SBKT) return;
    var COT = {
        TAIKHOAN: { ten: 'Hệ thống tài khoản', cot: [['SoHieu', 'Số hiệu', '6421'], ['Ten', 'Tên tài khoản', 'Chi phí nhân viên quản lý'], ['SoHieuCha', 'TK cha', '642'], ['TinhChat', 'Tính chất', 'Dư Nợ'], ['LoaiTK', 'Loại TK', 'Chi phí']] },
        BUTTOAN: { ten: 'Bút toán (nhật ký chung)', cot: [['SoChungTu', 'Số chứng từ', 'PK0001'], ['NgayChungTu', 'Ngày chứng từ', '01/12/2026'], ['DienGiai', 'Diễn giải', 'Chi tiền điện tháng 11'], ['TaiKhoanNo', 'TK Nợ', '6427'], ['TaiKhoanCo', 'TK Có', '1111'], ['SoTien', 'Số tiền', 1500000], ['DuAn', 'Dự án', ''], ['DienGiaiDong', 'Diễn giải dòng', '']] },
        HOADON: { ten: 'Hóa đơn', cot: [['Loai', 'Loại (RA/VAO)', 'VAO'], ['MauSo', 'Mẫu số', '1'], ['KyHieu', 'Ký hiệu', 'C26TAA'], ['SoHoaDon', 'Số hóa đơn', '0000123'], ['NgayLap', 'Ngày lập', '01/12/2026'], ['DoiTac', 'Đối tác', 'Công ty ABC'], ['MST', 'MST', '0301234567'], ['NoiDung', 'Nội dung', 'Mua văn phòng phẩm'], ['TienTruocThue', 'Tiền trước thuế', 1000000], ['ThueSuat', 'Thuế suất (%)', 10], ['DuAn', 'Dự án', ''], ['NhomDoanhThu', 'Nhóm doanh thu', ''], ['TaiKhoanChiPhi', 'TK chi phí', '6423'], ['TrangThai', 'Trạng thái', 'Nháp']] },
        TSCD: { ten: 'Tài sản cố định / CCDC', cot: [['Ma', 'Mã tài sản', 'TS001'], ['Ten', 'Tên tài sản', 'Máy tính xách tay'], ['Loai', 'Loại (TSCD/CCDC)', 'TSCD'], ['NhomTS', 'Nhóm', 'Thiết bị văn phòng'], ['NguyenGia', 'Nguyên giá', 30000000], ['NgaySuDung', 'Ngày sử dụng', '01/12/2026'], ['SoKyKhauHao', 'Số kỳ khấu hao (tháng)', 36], ['DuAn', 'Dự án', ''], ['BoPhan', 'Bộ phận', ''], ['TaiKhoanTS', 'TK tài sản', '211'], ['TaiKhoanKH', 'TK khấu hao', '214'], ['TaiKhoanChiPhi', 'TK chi phí', '642'], ['TrangThai', 'Trạng thái', 'Đang dùng']] }
    };
    var GHI_CHU = {
        BUTTOAN: 'Các dòng cùng «Số chứng từ» được gộp thành một bút toán nhiều dòng định khoản. Số chứng từ đã có trong sổ sẽ bỏ qua (không ghi đè).',
        HOADON: 'Loại: RA = bán ra, VAO = mua vào. Số hóa đơn trùng (cùng ký hiệu) sẽ bị từ chối.',
        TSCD: 'Mã tài sản đã có sẽ bỏ qua (không ghi đè). Bỏ trống TK thì dùng mặc định 211/214/642 (CCDC: 153/242).',
        TAIKHOAN: 'Chỉ thêm tài khoản chi tiết (có TK cha). Tài khoản đã có sẽ được cập nhật tên/tính chất.'
    };

    function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
    function kb(n) { n = +n || 0; return n >= 1048576 ? (n / 1048576).toFixed(1) + ' MB' : Math.max(1, Math.round(n / 1024)) + ' KB'; }
    function ngay(v) { if (!v) return ''; var d = new Date(v); return isNaN(d) ? String(v) : kendo.toString(d, 'dd/MM/yyyy HH:mm'); }
    function bao(msg, loai) { try { if (window.toastr) { toastr[loai || 'info'](msg); return; } } catch (e) { } alert(msg); }

    function api(id, obj, duong) {
        return fetch((duong || '/KeToan/KtTienIch/') + id, {   // [04/12] duong: cầu nối khác (vd /Luong/QtDinhKem/ — quyền Lương)
            method: 'POST', credentials: 'same-origin',
            headers: { 'Content-Type': 'application/json; charset=utf-8', 'X-Requested-With': 'XMLHttpRequest' },
            body: JSON.stringify(obj || {})
        }).then(function (r) { return r.json(); }).then(function (j) {
            if (!j || j.IsSuccess === false) throw new Error((j && j.Message) || 'Lỗi gọi máy chủ');
            return j.Data;
        });
    }
    function docBase64(file) {
        return new Promise(function (ok, loi) {
            var fr = new FileReader();
            fr.onload = function () { var s = String(fr.result || ''); ok(s.substring(s.indexOf(',') + 1)); };
            fr.onerror = function () { loi(new Error('Không đọc được tệp ' + file.name)); };
            fr.readAsDataURL(file);
        });
    }
    function blobTu(b64, loai) {
        var bin = atob(b64 || ''), n = bin.length, u = new Uint8Array(n);
        for (var i = 0; i < n; i++) u[i] = bin.charCodeAt(i);
        return new Blob([u], { type: loai || 'application/octet-stream' });
    }

    // Cửa sổ Kendo luôn có nút đóng (nguyên tắc chung: mọi cửa sổ nổi đều có nút tắt)
    function moCuaSo(tieuDe, html, rong) {
        var $w = $('<div class="sbkt-win"></div>').html(html).appendTo('body');
        var w = $w.kendoWindow({
            title: tieuDe, modal: true, width: rong || 760, maxHeight: '88vh', actions: ['Close'], resizable: true,
            close: function () { setTimeout(function () { try { w.destroy(); } catch (e) { } $w.remove(); }, 50); }
        }).data('kendoWindow');
        w.center().open();
        // 10/12/2026 (demo PROD: hộp «Tệp đính kèm» không đóng bằng Esc — tiêu điểm còn ở nút 📎 ngoài cửa sổ nên Kendo không nhận phím):
        // đưa tiêu điểm vào cửa sổ + bấm nền mờ cũng đóng; chỉ cửa sổ TRÊN CÙNG (trình xem tệp mở chồng lên vẫn đóng trước)
        try { w.wrapper.attr('tabindex', w.wrapper.attr('tabindex') || '-1').trigger('focus'); } catch (e) { }
        var daDong = false;
        var trenCung = function () {
            if (daDong) return false;
            var z = parseInt(w.wrapper.css('z-index'), 10) || 0;
            return !$('.k-window:visible').filter(function () { return this !== w.wrapper[0] && (parseInt($(this).css('z-index'), 10) || 0) > z; }).length;
        };
        // 10/12/2026: trình xem tệp (body > .xt, không phải .k-window) đang mở chồng → Esc chỉ đóng trình xem, giữ hộp đính kèm
        var phim = function (e) { if ((e.key === 'Escape' || e.keyCode === 27) && !(e.isPropagationStopped && e.isPropagationStopped()) && !$('body > .xt').length && !$('body').hasClass('xt-mo') && trenCung() && !$(e.target).closest('.k-window').not(w.wrapper).length) { e.preventDefault(); w.close(); } };
        var nen = function (e) { if (trenCung()) w.close(); };
        $(document).on('keydown', phim); $(document).on('click', '.k-overlay', nen);
        w.bind('close', function () { daDong = true; $(document).off('keydown', phim); $(document).off('click', '.k-overlay', nen); });
        return { $w: $w, w: w };
    }

    // ===================== ĐÍNH KÈM =====================
    var LOAI_XEM = /^(application\/pdf|image\/|text\/plain)/i;
    /* 06/12/2026: thẻ tệp cùng kiểu khối «Tệp đính kèm» popup (sb-chuan-giao-dien.css .sbdk-* / .sbkt-the-bang) */
    var LOAI_TEP = [[/\.pdf$/i, 'pdf', 'fas fa-file-pdf'], [/\.(docx?|odt|rtf)$/i, 'word', 'fas fa-file-word'], [/\.(xlsx?|xlsm|ods|csv)$/i, 'excel', 'fas fa-file-excel'], [/\.(pptx?|odp)$/i, 'ppt', 'fas fa-file-powerpoint'],
        [/\.(jpe?g|png|gif|bmp|webp|heic|svg)$/i, 'anh', 'fas fa-file-image'], [/\.(zip|rar|7z|gz|tar)$/i, 'nen', 'fas fa-file-archive'], [/\.(mp4|mov|avi|mkv|webm)$/i, 'video', 'fas fa-file-video'], [/\.(mp3|wav|m4a|ogg)$/i, 'am', 'fas fa-file-audio']];
    function theTep(ten, phu, mo) {
        var l = LOAI_TEP.filter(function (x) { return x[0].test(ten || ''); })[0] || [0, 'khac', 'fas fa-file-alt'];
        return '<td class="sbkt-ten' + (mo ? ' sbkt-mo' : '') + '"><span class="sbdk-ic" data-l="' + l[1] + '"><i class="' + l[2] + '" aria-hidden="true"></i></span><span class="sbdk-chu"><b class="sbkt-tenchu" title="' + esc(ten) + '">' + esc(ten) + '</b><small>' + phu + '</small></span></td>';
    }
    function phuTep(r, ai, khi) { return [kb(r.KichThuoc), esc(ai || ''), ngay(khi)].filter(Boolean).join(' · '); }
    // [06/12] Mọi hộp 📎 có mục «Tệp đã xoá» + nút Phục hồi (mọi cầu nối đều cho dinh-kem-daxoa / dinh-kem-phuchoi). Tắt cho loại nào: thêm vào KHONG_PHUC_HOI.
    var KHONG_PHUC_HOI = {};
    function dinhKem(refType, refId, tieuDe, onDoi, duong) {
        var goi = function (id, obj) { if (duong && obj && obj.RefId == null) obj.RefId = refId; return api(id, obj, duong); };   // [07/12] cầu nối riêng nhận kèm RefId để kiểm tệp thuộc chứng từ («Dự án của tôi»)   // [04/12] cầu nối riêng (nếu có), chỉ trong cửa sổ này
        if (!refId) { bao('Hãy lưu chứng từ trước khi đính kèm tệp.', 'warning'); return; }
        var c = moCuaSo('Tệp đính kèm' + (tieuDe ? ' — ' + tieuDe : ''),
            '<div class="sbkt-dk-keo sbtl-the" tabindex="0"><span class="sbtl-ic" aria-hidden="true"><i class="fas fa-cloud-upload-alt"></i></span><b class="sbtl-tieu">Kéo thả tệp vào đây</b><small class="sbtl-phu2">Chứng từ gốc: PDF, ảnh, Word, Excel… tối đa 20MB mỗi tệp</small><div class="sbtl-hang"><button type="button" class="sbkt-chon sbtl-chon"><i class="fas fa-folder-open" aria-hidden="true"></i>Chọn tệp</button></div>' +   /* 06/12/2026: giao diện tải lên dùng chung (sb-chuan-giao-dien.css .sbtl-*) */
            '<input type="file" multiple hidden /></div>' +
            '<div class="sbkt-dk-tt"></div><div class="sbkt-dk-ds"><div class="sbkt-rong">Đang tải…</div></div>' +
            // 06/12/2026: mở Hồ sơ dùng chung › Tất cả tệp lọc sẵn bản ghi này (gắn / chia sẻ / xem cùng các tệp liên quan)
            '<a class="sbkt-dk-hsc d-none" href="/HoSoDuAn/HoSoChung?tab=tep&dt=' + encodeURIComponent(refId) + '" target="_blank" rel="noopener"><i class="fas fa-archive" aria-hidden="true"></i> Xem trong Hồ sơ dùng chung</a>' +
            (!KHONG_PHUC_HOI[String(refType || '').toUpperCase()] ? '<div class="sbkt-dk-dx" style="margin-top:10px"><a href="javascript:void(0)" class="sbkt-dx-mo"><i class="fas fa-trash-restore"></i> Tệp đã xoá…</a><div class="sbkt-dx-ds"></div></div>' : ''), 720);
        var $w = c.$w, $ds = $w.find('.sbkt-dk-ds'), $tt = $w.find('.sbkt-dk-tt'), soTep = -1;
        function napLai() {
            return goi('dinh-kem-list', { RefType: refType, RefId: refId }).then(function (rows) {
                rows = rows || [];
                if (soTep >= 0 && soTep !== rows.length && onDoi) onDoi(rows.length);
                soTep = rows.length; $w.find('.sbkt-dk-hsc').toggleClass('d-none', !rows.length); $w.find('.sbkt-dk-keo').toggleClass('sbkt-gon', !!rows.length);
                if (!rows.length) { $ds.html('<div class="sbkt-rong">Chưa có tệp đính kèm.</div>'); return; }
                $ds.html('<table class="table sbkt-bang sbkt-the-bang"><tbody>' +
                    rows.map(function (r) {
                        return '<tr data-id="' + esc(r.Id) + '" data-loai="' + esc(r.LoaiFile || '') + '" data-ten="' + esc(r.TenFile) + '">' + theTep(r.TenFile, phuTep(r, r.NguoiTao, r.NgayTao), false) +
                            '<td class="sbkt-nut">' + (LOAI_XEM.test(r.LoaiFile || '') || window.sbXemTepDs ? '<button type="button" class="btn btn-sm btn-light sbkt-xem" title="Xem"><i class="fas fa-eye"></i></button> ' : '') +
                            '<button type="button" class="btn btn-sm btn-light sbkt-tai" title="Tải về"><i class="fas fa-download"></i></button> ' +
                            '<button type="button" class="btn btn-sm btn-light text-danger sbkt-xoa" title="Xóa"><i class="fas fa-trash"></i></button></td></tr>';
                    }).join('') + '</tbody></table>');
                anhDau(rows);
            }).catch(function (e) { $ds.html('<div class="sbkt-rong text-danger">' + esc(e.message) + '</div>'); });
        }
        /* 06/12/2026 — ảnh trang đầu cho thẻ tệp (ảnh, PDF, TIFF, Office có ảnh nhúng) ≤ 2 MB: tệp lưu DB nên tải lần lượt qua dinh-kem-tai
           (tối đa 30 tệp, từng tệp một) → địa chỉ blob → sbTepAnhDau/sbTrangDau (site.js). Đóng cửa sổ / nạp lại thì giải phóng blob. */
        var blobDau = [], lanDau = 0;
        function boBlob() { blobDau.forEach(function (u) { URL.revokeObjectURL(u); }); blobDau = []; }
        function anhDau(rows) {
            var lan = ++lanDau; boBlob();
            if (!window.sbTepAnhDau || !window.sbTrangDau) return;
            var hang = rows.filter(function (r) { var k = +r.KichThuoc || 0; return k > 0 && k <= 2 * 1048576 && /\.(pdf|tiff?|jpe?g|jfif|png|gif|webp|bmp|pptx|docx|xlsx|odt|ods|odp)$/i.test(r.TenFile || ''); }).slice(0, 30);
            (function tiep(i) {
                if (i >= hang.length || lan !== lanDau || !document.body.contains($ds[0])) return;
                var r = hang[i];
                goi('dinh-kem-tai', { Id: r.Id }).then(function (d) {
                    if (lan !== lanDau) return;
                    var url = URL.createObjectURL(blobTu(d.NoiDungBase64, d.LoaiFile)); blobDau.push(url);
                    var ten = r.TenFile || '', c = ten.lastIndexOf('.');
                    var at = window.sbTepAnhDau({ Ten: ten, MoRong: c > 0 ? ten.slice(c) : '', Url: url, Goc: 'DB', DoLon: +r.KichThuoc }, { url: function () { return url; }, rong: 120 });
                    var ic = $ds.find('tr').filter(function () { return String($(this).data('id')) === String(r.Id); }).find('.sbdk-ic > i')[0];
                    if (!at || !ic) return;
                    var t = document.createElement('div'); t.innerHTML = '<i' + at + '></i>';
                    Array.prototype.forEach.call(t.firstChild.attributes, function (x) { ic.setAttribute(x.name, x.value); });
                    window.sbTrangDau(ic.parentNode);
                }).catch(function () { }).then(function () { tiep(i + 1); });
            })(0);
        }
        if (c.w && c.w.bind) c.w.bind('close', function () { lanDau++; setTimeout(boBlob, 1000); });
        function taiLen(files) {
            files = Array.prototype.slice.call(files || []);
            if (!files.length) return;
            var lon = files.filter(function (f) { return f.size > 20 * 1048576; });
            if (lon.length) { bao('Tệp vượt quá 20MB: ' + lon.map(function (f) { return f.name; }).join(', '), 'warning'); files = files.filter(function (f) { return f.size <= 20 * 1048576; }); }
            var i = 0;
            (function tiep() {
                if (i >= files.length) { $tt.text(''); napLai(); return; }
                var f = files[i++];
                $tt.text('Đang tải lên ' + i + '/' + files.length + ': ' + f.name + '…');
                docBase64(f).then(function (b64) {
                    return goi('dinh-kem-luu', { RefType: refType, RefId: refId, TenFile: f.name, LoaiFile: f.type || '', NoiDungBase64: b64 });
                }).catch(function (e) { bao(f.name + ': ' + e.message, 'error'); }).then(tiep);
            })();
        }
        var $in = $w.find('input[type=file]'), $keo = $w.find('.sbkt-dk-keo');
        $w.on('click', '.sbkt-chon', function () { $in.trigger('click'); });
        $in.on('change', function () { taiLen(this.files); this.value = ''; });
        $keo.on('dragover dragenter', function (e) { e.preventDefault(); $keo.addClass('dang-keo'); })
            .on('dragleave drop', function (e) { e.preventDefault(); $keo.removeClass('dang-keo'); if (e.type === 'drop') taiLen(e.originalEvent.dataTransfer.files); });
        $w.on('click', '.sbkt-the-bang:not(.sbkt-daxoa) .sbkt-tenchu', function () { var $x = $(this).closest('tr').find('.sbkt-xem, .sbkt-tai').first(); $x.trigger('click'); });
        $w.on('click', '.sbkt-tai, .sbkt-xem', function () {
            var $tr = $(this).closest('tr'), xem = $(this).hasClass('sbkt-xem');
            var chung = xem && window.sbXemTepDs;   // 06/12/2026: xem trong trình xem tệp chung (mọi loại: PDF, ảnh, Word/Excel/PowerPoint, tệp nén…)
            var cuaSo = xem && !chung ? window.open('', '_blank') : null;
            goi('dinh-kem-tai', { Id: $tr.data('id') }).then(function (d) {
                var url = URL.createObjectURL(blobTu(d.NoiDungBase64, d.LoaiFile));
                if (chung) { window.sbXemTepDs([{ Url: url, Ten: d.TenFile || $tr.data('ten') || 'tep', DoLon: 0 }], 0, { dong: function () { URL.revokeObjectURL(url); }, tai: function () { var a = document.createElement('a'); a.href = url; a.download = d.TenFile || 'tep'; document.body.appendChild(a); a.click(); a.remove(); } }); return; }
                if (xem && cuaSo) { cuaSo.location.href = url; }
                else { var a = document.createElement('a'); a.href = url; a.download = d.TenFile || 'tep'; document.body.appendChild(a); a.click(); a.remove(); }
                setTimeout(function () { URL.revokeObjectURL(url); }, 60000);
            }).catch(function (e) { if (cuaSo) cuaSo.close(); bao(e.message, 'error'); });
        });
        // [06/12] Tệp đã xoá (xoá mềm) → Phục hồi
        var moDaXoa = false;
        function napDaXoa() {
            var $dx = $w.find('.sbkt-dx-ds'); if (!$dx.length || !moDaXoa) return;
            $dx.html('<div class="sbkt-rong">Đang tải…</div>');
            goi('dinh-kem-daxoa', { RefType: refType, RefId: refId }).then(function (rows) {
                rows = rows || [];
                if (!rows.length) { $dx.html('<div class="sbkt-rong">Không có tệp đã xoá.</div>'); return; }
                $dx.html('<table class="table sbkt-bang sbkt-the-bang sbkt-daxoa"><tbody>' +
                    rows.map(function (r) {
                        return '<tr data-id="' + esc(r.Id) + '" data-ten="' + esc(r.TenFile) + '">' + theTep(r.TenFile, 'Đã xoá · ' + phuTep(r, r.NguoiXoa, r.NgayXoa), false) +
                            '<td class="sbkt-nut"><button type="button" class="btn btn-sm btn-light text-primary sbkt-phuchoi" title="Phục hồi"><i class="fas fa-undo"></i> Phục hồi</button></td></tr>';
                    }).join('') + '</tbody></table>');
            }).catch(function (e) { $dx.html('<div class="sbkt-rong text-danger">' + esc(e.message) + '</div>'); });
        }
        $w.on('click', '.sbkt-dx-mo', function () {
            moDaXoa = !moDaXoa;
            $(this).html(moDaXoa ? '<i class="fas fa-chevron-up"></i> Ẩn tệp đã xoá' : '<i class="fas fa-trash-restore"></i> Tệp đã xoá…');
            if (moDaXoa) napDaXoa(); else $w.find('.sbkt-dx-ds').empty();
        });
        $w.on('click', '.sbkt-phuchoi', function () {
            var $tr = $(this).closest('tr');
            goi('dinh-kem-phuchoi', { RefType: refType, Id: $tr.data('id') }).then(function () {
                bao('Đã phục hồi «' + $tr.data('ten') + '».', 'success'); napLai(); napDaXoa();
            }).catch(function (e) { bao(e.message, 'error'); });
        });
        $w.on('click', '.sbkt-xoa', function () {
            var $tr = $(this).closest('tr');
            if (!confirm('Xóa tệp «' + $tr.data('ten') + '»?')) return;
            goi('dinh-kem-xoa', { Id: $tr.data('id') }).then(function () { napLai(); napDaXoa(); }).catch(function (e) { bao(e.message, 'error'); });
        });
        napLai();
    }
    function demDinhKem(refType, ids) {
        ids = (ids || []).filter(Boolean);
        if (!ids.length) return Promise.resolve({});
        return api('dinh-kem-dem', { RefType: refType, Ids: ids }).catch(function () { return {}; });
    }
    function nutDinhKem(refType, id, so) {
        if (!id) return '';
        return '<button type="button" class="sbkt-nut-dk' + (so ? ' co' : '') + '" title="Tệp đính kèm" onclick="event.stopPropagation();SBKT.dinhKem(\'' + refType + '\',\'' + id + '\')"><i class="fas fa-paperclip"></i>' + (so ? '<span>' + so + '</span>' : '') + '</button>';
    }

    // ===================== EXCEL =====================
    function luuXlsx(ten, sheets) {
        var wb = new kendo.ooxml.Workbook({ sheets: sheets });
        kendo.saveAs({ dataURI: wb.toDataURL(), fileName: ten.replace(/[\\/:*?"<>|]/g, '-') + '.xlsx' });
    }
    function oTieuDe(t) { return { value: t, bold: true, background: '#E8F1FF', color: '#1F3B66', borderBottom: { color: '#9DB6DA', size: 1 } }; }
    function taiMau(loai) {
        var m = COT[loai]; if (!m) return;
        luuXlsx('Mau_nhap_' + loai, [{
            title: 'Du lieu', frozenRows: 1,
            columns: m.cot.map(function () { return { autoWidth: true }; }),
            rows: [{ cells: m.cot.map(function (c) { return oTieuDe(c[1]); }) }, { cells: m.cot.map(function (c) { return { value: c[2] }; }) }]
        }, {
            title: 'Huong dan', columns: [{ width: 640 }],
            rows: [{ cells: [oTieuDe('Hướng dẫn nhập ' + m.ten)] }, { cells: [{ value: 'Giữ nguyên dòng tiêu đề; mỗi dòng bên dưới là một bản ghi. Ngày dạng dd/MM/yyyy. Số tiền không cần dấu phân cách.', wrap: true }] },
                { cells: [{ value: GHI_CHU[loai] || '', wrap: true }] }, { cells: [{ value: 'Dòng ví dụ trong sheet «Du lieu» có thể xóa hoặc sửa.' }] }]
        }]);
    }
    function xuatExcel(ten, cot, dong) {
        luuXlsx(ten, [{
            title: 'Du lieu', frozenRows: 1, filter: { from: 0, to: Math.max(0, cot.length - 1) },
            columns: cot.map(function () { return { autoWidth: true }; }),
            rows: [{ cells: cot.map(function (c) { return oTieuDe(c.title); }) }].concat((dong || []).map(function (r) {
                return { cells: cot.map(function (c) { var v = typeof c.field === 'function' ? c.field(r) : r[c.field]; if (v instanceof Date) return { value: v, format: 'dd/MM/yyyy' }; return { value: v == null ? '' : v, format: typeof v === 'number' ? '#,##0' : undefined }; }) };
            }))
        }]);
    }
    // Xuất lưới Kendo: toàn bộ dữ liệu đang lọc (không chỉ trang hiện tại), các cột có field và đang hiện
    function xuatLuoi(grid, ten) {
        if (grid && !grid.dataSource && grid.data) grid = grid.data('kendoGrid');
        if (!grid) return;
        var cot = (grid.columns || []).filter(function (c) { return c.field && !c.hidden; }).map(function (c) { return { field: c.field, title: $('<div>').html(c.title || c.field).text() }; });
        var ds = grid.dataSource, dong = ds.data().toJSON ? ds.data().toJSON() : ds.data();
        var loc = ds.filter(); if (loc) dong = new kendo.data.Query(dong).filter(loc).toArray();
        var sx = ds.sort(); if (sx && sx.length) dong = new kendo.data.Query(dong).sort(sx).toArray();
        xuatExcel(ten, cot, dong);
    }
    // Xuất bảng HTML (báo cáo): lấy văn bản từng ô, số dạng 1.234.567 chuyển về số
    function xuatBang(table, ten) {
        var $t = $(table); if (!$t.length) return;
        var rows = [];
        $t.find('tr:visible').each(function () {
            var cells = [];
            $(this).children('th,td').each(function () {
                // Ô có ô chọn/nút: lấy lựa chọn đang chọn, bỏ nút và ô tick
                // (clone không giữ giá trị đang chọn/đang gõ → đọc từ ô gốc theo thứ tự)
                var goc = $(this), $o = goc.clone();
                var chon = goc.find('select').map(function () { return $(this).find('option:selected').text() || ''; }).get();
                var go = goc.find('input:not([type=checkbox]):not([type=radio]),textarea').map(function () { return this.value || ''; }).get();
                $o.find('select').each(function (i) { $(this).replaceWith(document.createTextNode(' ' + (chon[i] || '') + ' ')); });
                $o.find('button,script,style,input[type=checkbox],input[type=radio]').remove();
                $o.find('input,textarea').each(function (i) { $(this).replaceWith(document.createTextNode(' ' + (go[i] || '') + ' ')); });
                var s = $o.text().replace(/\s+/g, ' ').trim(), th = this.tagName === 'TH';
                var so = /^-?[\d.]+(,\d+)?$/.test(s) && /\d/.test(s) ? parseFloat(s.replace(/\./g, '').replace(',', '.')) : null;
                var cel = th ? oTieuDe(s) : (so !== null && !isNaN(so) ? { value: so, format: '#,##0' } : { value: s });
                var cs = +this.colSpan || 1; if (cs > 1) cel.colSpan = cs;
                cells.push(cel);
            });
            rows.push({ cells: cells });
        });
        var n = 0; rows.forEach(function (r) { var k = 0; r.cells.forEach(function (c) { k += c.colSpan || 1; }); n = Math.max(n, k); });
        var cols = []; for (var i = 0; i < n; i++) cols.push({ autoWidth: true });
        luuXlsx(ten, [{ title: 'Bao cao', columns: cols, rows: rows }]);
    }

    function nhapExcel(loai, tuyChon) {
        var m = COT[loai]; if (!m) return;
        tuyChon = tuyChon || {};
        var c = moCuaSo('Nhập Excel — ' + m.ten,
            '<ol class="sbkt-buoc"><li><b>Tải file mẫu</b>, điền dữ liệu (giữ dòng tiêu đề). <button type="button" class="kt-btn kt-btn-soft sbkt-mau"><i class="fas fa-file-download"></i> Tải file mẫu</button></li>' +
            '<li><b>Chọn tệp</b> (.xlsx, .xls, .csv): <input type="file" accept=".xlsx,.xls,.csv" class="sbkt-tep" /></li>' +
            '<li><b>Nhập dữ liệu</b>' + (tuyChon.cheDo ? ' vào chế độ <b>' + esc(tuyChon.cheDo) + '</b>' : '') + '. <button type="button" class="kt-btn kt-btn-primary sbkt-nhap" disabled><i class="fas fa-file-import"></i> Nhập dữ liệu</button></li></ol>' +
            '<div class="sbkt-ghichu">' + esc(GHI_CHU[loai] || '') + '</div><div class="sbkt-kq"></div>', 720);
        var $w = c.$w, tep = null;
        $w.on('click', '.sbkt-mau', function () { taiMau(loai); });
        $w.on('change', '.sbkt-tep', function () { tep = this.files && this.files[0]; $w.find('.sbkt-nhap').prop('disabled', !tep); });
        $w.on('click', '.sbkt-nhap', function () {
            if (!tep) return;
            var $b = $(this).prop('disabled', true).html('<i class="fas fa-spinner fa-spin"></i> Đang nhập…'), $kq = $w.find('.sbkt-kq').empty();
            docBase64(tep).then(function (b64) {
                return api('nhap-excel', { Loai: loai, CheDo: tuyChon.cheDo || '', TenFile: tep.name, NoiDungBase64: b64 });
            }).then(function (d) {
                var loi = (d && d.Loi) || [];
                $kq.html('<div class="sbkt-tom"><span class="ok">✔ Thành công: <b>' + (d.ThanhCong || 0) + '</b></span><span class="bq">↷ Bỏ qua (trùng): <b>' + (d.BoQua || 0) + '</b></span><span class="loi">✖ Lỗi: <b>' + Math.max(0, d.SoLoi || 0) + '</b></span><span>/ ' + (d.TongDong || 0) + ' dòng</span></div>' +
                    (loi.length ? '<table class="table sbkt-bang"><thead><tr><th style="width:80px">Dòng</th><th>Nội dung</th></tr></thead><tbody>' +
                        loi.map(function (x) { return '<tr><td>' + x.Dong + '</td><td>' + esc(x.Loi) + '</td></tr>'; }).join('') + '</tbody></table>' : ''));
                if ((d.ThanhCong || 0) > 0 && tuyChon.xong) tuyChon.xong(d);
            }).catch(function (e) { $kq.html('<div class="text-danger">' + esc(e.message) + '</div>'); })
              .then(function () { $b.prop('disabled', false).html('<i class="fas fa-file-import"></i> Nhập dữ liệu'); });
        });
    }

    // Thanh công cụ chuẩn: SBKT.thanhCongCu({nhap:'BUTTOAN', cheDo:fn, xong:fn, xuat:fn}) → jQuery nhóm nút (Nhập Excel · Mẫu · Xuất Excel)
    function thanhCongCu(o) {
        var $g = $('<div class="sbkt-cc"></div>');
        if (o.nhap) $('<button type="button" class="kt-btn kt-btn-ghost" title="Nhập dữ liệu từ Excel theo mẫu"><i class="fas fa-file-import"></i> Nhập Excel</button>')
            .on('click', function () { nhapExcel(o.nhap, { cheDo: typeof o.cheDo === 'function' ? o.cheDo() : o.cheDo, xong: o.xong }); }).appendTo($g);
        if (o.xuat) $('<button type="button" class="kt-btn kt-btn-ghost" title="Xuất Excel"><i class="fas fa-file-excel"></i> Xuất Excel</button>').on('click', o.xuat).appendTo($g);
        return $g;
    }

    var css = '.sbkt-cc{display:inline-flex;gap:8px;flex-wrap:wrap;align-items:center}' +
        '.sbkt-win .kt-btn,.sbkt-cc .kt-btn{display:inline-flex;align-items:center;gap:6px;min-height:41px!important;height:41px;padding:0 14px;border-radius:9px;border:1px solid transparent;font-weight:600;cursor:pointer;vertical-align:middle}' +
        '.sbkt-win .kt-btn-ghost,.sbkt-cc .kt-btn-ghost{background:var(--bg-card, #fff);border-color:var(--border-color-second, #d5deeb);color:var(--primary-color,#3166B3)}.sbkt-win .kt-btn[disabled]{opacity:.55;cursor:not-allowed}' +
        '.sbkt-win input[type=file]{max-width:100%}.sbkt-buoc{list-style:decimal!important}' +
        '.sbkt-dk-keo{display:flex;gap:14px;align-items:center;border:2px dashed color-mix(in srgb, var(--primary-color, #3166b3) 35%, transparent);border-radius:12px;padding:16px 18px;background:var(--bg-body, #f7faff);color:var(--color-label, #41506a);margin-bottom:13px}' +
        '.sbkt-dk-keo i{font-size:30px;color:var(--primary-color,#3166B3)}.sbkt-dk-keo.dang-keo{background:#e8f1ff;border-color:var(--primary-color,#3166B3)}' +
        '.sbkt-dk-tt{min-height:20px;font-size:.85rem;color:var(--primary-color, #3166B3);margin-bottom:6px}.sbkt-rong{padding:18px;text-align:center;color:var(--text-muted, #8a94a6)}' +
        '.sbkt-bang{margin:0}.sbkt-bang td{vertical-align:middle}.sbkt-ten{word-break:break-all}.sbkt-bang .btn-sm{min-height:0!important;height:30px;width:32px;padding:0}' +
        '.sbkt-bang .btn-sm.sbkt-phuchoi{width:auto!important;min-width:max-content;padding:0 12px}' +   /* 06/12: nút có chữ «Phục hồi» không bị bóp 32px */
        /* 06/12/2026: điện thoại — bảng tệp thành thẻ (tên trọn hàng; dung lượng + người/ngày bên trái, nút bên phải) thay vì bóp cột tên còn 1 ký tự */
        '@media (max-width:575.98px){.sbkt-win .sbkt-bang thead{display:none}.sbkt-win .sbkt-bang tr{display:grid;grid-template-columns:minmax(0,1fr) auto;column-gap:10px;row-gap:2px;padding:10px 0;border-top:1px solid var(--border-color, #edf0f5)}' +
        '.sbkt-win .sbkt-bang td{display:block;border:0!important;padding:0!important;width:auto!important}.sbkt-win .sbkt-bang td.sbkt-ten{grid-column:1/-1;font-weight:600;word-break:break-word}' +
        '.sbkt-win .sbkt-bang td:last-child{grid-column:2;grid-row:2/span 2;align-self:center;white-space:nowrap}.sbkt-win .sbkt-bang .btn-sm{height:40px;width:40px;margin-left:8px}}' +
        '.sbkt-nut-dk{border:0;background:transparent;color:var(--text-muted, #9aa6b8);padding:2px 6px;border-radius:6px;cursor:pointer;min-height:0!important;white-space:nowrap}' +
        '.sbkt-nut-dk:hover{background:var(--primary-subtle, #eef3fb);color:var(--primary-color,#3166B3)}.sbkt-nut-dk.co{color:var(--primary-color,#3166B3)}' +
        '.sbkt-nut-dk span{display:inline-block;margin-left:3px;font-size:.72rem;font-weight:700;background:var(--primary-color,#3166B3);color:#fff;border-radius:9px;padding:0 6px;line-height:16px}' +
        '.sbkt-buoc{padding-left:20px;margin:0 0 13px}.sbkt-buoc li{margin-bottom:13px;line-height:41px}.sbkt-buoc .kt-btn{margin-left:8px}' +
        '.sbkt-ghichu{font-size:.85rem;color:var(--text-muted, #6b778c);background:var(--bg-body, #f6f8fb);border-radius:8px;padding:9px 12px;margin-bottom:13px}' +
        '.sbkt-tom{display:flex;gap:18px;flex-wrap:wrap;font-size:.95rem;margin-bottom:10px}.sbkt-tom .ok{color:var(--color-success-text, #1e8e3e)}.sbkt-tom .bq{color:var(--color-warning-text, #b26a00)}.sbkt-tom .loi{color:var(--color-danger-text, #c5221f)}';
    var st = document.createElement('style'); st.textContent = css; document.head.appendChild(st);

    window.SBKT = { api: api, dinhKem: dinhKem, demDinhKem: demDinhKem, nutDinhKem: nutDinhKem, nhapExcel: nhapExcel, taiMau: taiMau,
        xuatExcel: xuatExcel, xuatLuoi: xuatLuoi, xuatBang: xuatBang, thanhCongCu: thanhCongCu, COT: COT };
})();
