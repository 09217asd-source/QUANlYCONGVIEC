/* sb-kh-lapnhanh.js (06/12/2026) — «Lập nhanh» trong popup Lập / Sửa kế hoạch chi phí (Views/DuAn/KeHoachChiPhi/PopupDetailNew.cshtml).
   Chủ dự án: «Bổ sung thêm lập kế hoạch kinh phí nhanh nhất cho người dùng».
   Điền sẵn dòng vào listChiTiet (cùng cấu trúc «Điền theo quy chế»), người dùng xem lại / sửa kiểu bảng tính rồi Lưu bằng nút sẵn có:
     1) Chép kế hoạch của dự án tương tự (xếp theo cùng loại dự án / chủ đầu tư / tỉnh), tuỳ chọn quy đổi theo tỷ lệ giá trị hợp đồng;
     2) Tạo dòng từ công việc đã chấm công của chính dự án (số người, ngày công, mức công, thành tiền thực tế);
     3) Điền theo quy chế (nút sẵn có của popup, hiện khi dự án có hợp đồng + quy chế);
     4) [06/12] Nhân công hưởng lương (nội suy): nhân viên bảng lương + CTV (theo chi lương hằng tháng) đã ghi giờ / được phân công dự án — giờ đã ghi + bình quân 3 tháng × số tháng
        còn lại, × đơn giá giờ bảng lương gần nhất, gộp theo chức vụ (khcp-lapnhanh-luong; cần quyền xem lương).
   Dữ liệu chỉ đọc: /ChiPhiDuAn/LaiLoApi/khcp-lapnhanh-* (sp_DUAN_KHCP_LapNhanh, DOCUMENTS/TaiChinh/khcp_lapnhanh_06-12.sql).
     5) [06/12 khuya] «Bảng công việc» — nhập kế hoạch như bảng chấm công nhập sản lượng (bangCv bên dưới).
   Công việc gắn dòng lưu cùng lúc lưu kế hoạch qua sb-kh-congviec.js (SBKhCongViec.dat). Không sửa thân hàm popup. */
(function ($) {
    "use strict";
    var API = "/ChiPhiDuAn/LaiLoApi/", RONG = "00000000-0000-0000-0000-000000000000";
    var mau = [], cc = [], daNap = "";

    function goi(ten, data) {
        return $.ajax({ url: API + ten, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(data || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "Lỗi").promise(); });
    }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function duAnId() { var v = $("#DuAnId").val(); return v && v !== RONG ? v : ""; }
    function so(x) { var n = Number(x); return isFinite(n) ? n : 0; }
    function tien(x) { return Math.round(so(x)).toLocaleString("vi-VN") + " đ"; }
    function trieu(x) { var n = so(x) / 1e6; return (n >= 100 ? Math.round(n) : Math.round(n * 10) / 10).toLocaleString("vi-VN") + " tr"; }
    function bao(ok, m) { var f = ok ? window.showSuccessNotify : window.showErrorNotify; if (typeof f === "function") f(m); }
    function ds() { return (window.listChiTiet = window.listChiTiet || []); }

    /* ----- nhóm việc: theo danh mục của popup (ô Nhóm việc) ----- */
    function dmNhom() { var d = $("#detail_NhomViecId").data("kendoDropDownList"); return d ? d.dataSource.data().toJSON().filter(function (x) { return x.Value; }) : []; }
    function nhom(id, ten, sort) {
        var dm = dmNhom(), x = id ? dm.filter(function (n) { return String(n.Value).toLowerCase() === String(id).toLowerCase(); })[0] : null;
        if (x) { ten = x.Text; sort = x.Sort != null ? x.Sort : sort; }
        sort = sort != null && sort !== "" ? Number(sort) : 999;
        return { NhomViecId: id, TenNhomViec: ten || "Chưa phân nhóm", NhomViecSort: sort, NhomViecGroupKey: typeof window.getGroupKey === "function" ? window.getGroupKey(sort, ten) : ten };
    }
    function nhomNhanSu() {
        var dem = {}; ds().forEach(function (x) { if (x.NhomViecId) dem[x.NhomViecId] = (dem[x.NhomViecId] || 0) + 1; });
        var top = Object.keys(dem).sort(function (a, b) { return dem[b] - dem[a]; })[0];
        if (top) { var it = ds().filter(function (x) { return x.NhomViecId === top; })[0]; return nhom(top, it.TenNhomViec, it.NhomViecSort); }
        var dm = dmNhom(), low = function (n) { return String(n.Text || "").toLowerCase(); };
        var x = dm.filter(function (n) { return low(n).indexOf("nhân sự") >= 0 && low(n).indexOf("thi công") >= 0; })[0]
            || dm.filter(function (n) { return low(n).indexOf("nhân sự") >= 0; })[0] || dm[0];
        return x ? nhom(x.Value, x.Text, x.Sort) : null;
    }

    function themDong(d, cvId) {
        var r = { rowId: typeof window.generateRowId === "function" ? window.generateRowId() : "row_" + Math.random().toString(36).slice(2) + "_" + Date.now(), Id: null };
        $.extend(r, d);
        ds().push(r);
        if (cvId && window.SBKhCongViec && window.SBKhCongViec.dat) window.SBKhCongViec.dat(r.rowId, cvId);
    }
    function xong(n, boQua, nguon) {
        if (typeof window.renderTableChiTiet === "function") window.renderTableChiTiet();
        if (typeof window.qcVe === "function") try { window.qcVe(); } catch (e) { }
        bao(true, "Đã điền " + n + " dòng " + nguon + (boQua ? " (bỏ " + boQua + " dòng trùng nội dung)" : "") + ". Xem lại, sửa rồi bấm Lưu.");
        var $g = $("#gridChiTiet"); if ($g.length && $g[0].scrollIntoView) $g[0].scrollIntoView({ behavior: "smooth", block: "start" });
    }
    function hoiRoi(lam) {
        var n = ds().length;
        if (!n) return lam();
        if (window.xoFunc && xoFunc.confirmDialogYesNo) xoFunc.confirmDialogYesNo("Kế hoạch đã có " + n + " dòng. Thêm các dòng điền nhanh vào sau (dòng trùng nội dung sẽ bỏ qua)?", "Lập nhanh", lam);
        else if (window.confirm("Kế hoạch đã có " + n + " dòng. Thêm vào sau?")) lam();
    }
    function daCo() { var o = {}; ds().forEach(function (x) { o[String(x.NoiDungChi || "").trim().toLowerCase()] = 1; }); return o; }

    /* ----- 1) chép kế hoạch dự án tương tự ----- */
    function heSo() {
        var m = mau.filter(function (x) { return x.DuAnId === $("#khlnMau").val(); })[0];
        return m && so(m.GiaTriHD) > 0 && so(m.GiaTriHDDangLap) > 0 ? so(m.GiaTriHDDangLap) / so(m.GiaTriHD) : null;
    }
    function veHeSo() {
        var k = heSo(), $c = $("#khlnQuyDoi");
        $c.prop("disabled", !k); if (!k) $c.prop("checked", false);
        $("#khlnHeSo").text(k ? "× " + (Math.round(k * 100) / 100).toLocaleString("vi-VN") : "(thiếu giá trị HĐ)");
        $("#khlnChep").prop("disabled", !$("#khlnMau").val());
    }
    function chep() {
        var nguon = $("#khlnMau").val(); if (!nguon) return bao(false, "Chọn dự án để chép kế hoạch.");
        var k = $("#khlnQuyDoi").is(":checked") ? heSo() : null, $b = $("#khlnChep").prop("disabled", true);
        goi("khcp-lapnhanh-dong", { DuAnId: duAnId() || null, Id: nguon }).done(function (dong) {
            dong = dong || []; if (!dong.length) return bao(false, "Dự án này chưa có dòng kế hoạch.");
            hoiRoi(function () {
                var co = daCo(), n = 0, bo = 0, ten = ($("#khlnMau option:selected").data("ma") || "");
                dong.forEach(function (d) {
                    var key = String(d.NoiDungChi || "").trim().toLowerCase(); if (!key || co[key]) { bo++; return; } co[key] = 1;
                    var sl = d.SoLuong, tg = d.ThoiGian, dg = d.DonGia, tt = so(d.ThanhTien);
                    if (k) {
                        if (dg != null) dg = Math.round(so(dg) * k / 1000) * 1000;
                        tt = so(sl) > 0 && so(tg) > 0 && so(dg) > 0 ? so(sl) * so(tg) * so(dg) : Math.round(tt * k / 1000) * 1000;
                    }
                    themDong($.extend(nhom(d.NhomViecId, d.TenNhomViec, d.NhomViecSort), {
                        NoiDungChi: String(d.NoiDungChi).trim(), DVT: d.DVT || "", CachTinhId: so(d.CachTinhId), SoLuong: sl, ThoiGian: tg, DonGia: dg, ThanhTien: tt,
                        GhiChu: (d.GhiChu ? d.GhiChu + " · " : "") + "Chép từ " + ten + (k ? " (quy đổi × " + (Math.round(k * 100) / 100) + ")" : ""),
                        IsDauRa: !!d.IsDauRa, HeSoQuyDoi: so(d.HeSoQuyDoi) || 1
                    }), d.CongViecId);
                    n++;
                });
                xong(n, bo, "từ kế hoạch " + ten);
            });
        }).fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
    }

    /* ----- 2) từ công việc đã chấm công của dự án ----- */
    function tuChamCong() {
        if (!cc.length) return bao(false, "Dự án chưa có công việc chấm công.");
        hoiRoi(function () {
            var nv = nhomNhanSu(); if (!nv) return bao(false, "Chưa có danh mục nhóm việc — chờ ô Nhóm việc nạp xong rồi bấm lại.");
            var co = daCo(), n = 0, bo = 0;
            cc.forEach(function (c) {
                var key = String(c.TenGoi || "").trim().toLowerCase(); if (!key || co[key]) { bo++; return; } co[key] = 1;
                var nguoi = so(c.SoNguoi) || 1, ngay = so(c.NgayCong), tg = ngay > 0 ? Math.round(ngay / nguoi * 10) / 10 : null;
                var tt = Math.round(so(c.ThanhTien)), dg = so(c.MucCong) || (nguoi && tg ? Math.round(tt / nguoi / tg) : null);
                themDong($.extend({}, nv, {
                    NoiDungChi: String(c.TenGoi).trim(), DVT: c.DVT || "Ngày công", CachTinhId: 0, SoLuong: nguoi, ThoiGian: tg, DonGia: dg, ThanhTien: tt,
                    GhiChu: "Theo chấm công " + (c.TuNgay || "") + (c.DenNgay && c.DenNgay !== c.TuNgay ? " → " + c.DenNgay : "") + ": " + ngay.toLocaleString("vi-VN") + " ngày công" +
                        (so(c.KhoiLuong) ? ", khối lượng " + so(c.KhoiLuong).toLocaleString("vi-VN") : ""),
                    IsDauRa: false, HeSoQuyDoi: 1
                }), c.CongViecId);
                n++;
            });
            xong(n, bo, "từ chấm công");
        });
    }

    /* ----- 4) [06/12] nhân công hưởng lương tham gia dự án (nội suy) ----- */
    function tuLuong() {
        var id = duAnId(); if (!id) return bao(false, "Chọn dự án trước.");
        var t = $("#khlnThang").val(), $b = $("#khlnLuong").prop("disabled", true);
        goi("khcp-lapnhanh-luong", { DuAnId: id, SoThangConLai: t === "" ? null : so(t) }).done(function (r) {
            r = (r || []).filter(function (x) { return so(x.TongGio) > 0; });
            if (!r.length) return bao(false, "Chưa có nhân viên / CTV hưởng lương ghi giờ công vào dự án này.");
            hoiRoi(function () {
                var nv = nhomNhanSu(); if (!nv) return bao(false, "Chưa có danh mục nhóm việc — chờ ô Nhóm việc nạp xong rồi bấm lại.");
                var co = daCo(), n = 0, bo = 0;
                r.forEach(function (x) {
                    var key = String(x.NoiDungChi || "").trim().toLowerCase(); if (!key || co[key]) { bo++; return; } co[key] = 1;
                    var nguoi = so(x.SoNguoi) - so(x.ChuaCoGio) || 1, gio = Math.round(so(x.TongGio) / nguoi * 10) / 10;
                    themDong($.extend({}, nv, {
                        NoiDungChi: String(x.NoiDungChi).trim(), DVT: x.DVT || "Giờ", CachTinhId: 0, SoLuong: nguoi, ThoiGian: gio, DonGia: so(x.DonGiaGio), ThanhTien: so(x.ThanhTien),
                        GhiChu: "Nội suy lương: đã ghi " + so(x.GioDaGhi).toLocaleString("vi-VN") + " giờ + dự kiến " + so(x.GioDuKien).toLocaleString("vi-VN") + " giờ (" +
                            so(x.SoThangConLai).toLocaleString("vi-VN") + " tháng còn lại" + (x.HetHopDong ? ", HĐ đến " + x.HetHopDong : "") + ") × đơn giá giờ bảng lương gần nhất (gồm BH công ty)",
                        IsDauRa: false, HeSoQuyDoi: 1
                    }));
                    n++;
                });
                xong(n, bo, "nhân công hưởng lương");
            });
        }).fail(function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
    }

    /* ----- nạp dữ liệu theo dự án đang chọn ----- */
    function nap(epBuoc) {
        var id = duAnId(); if (!epBuoc && id === daNap) return; daNap = id;
        var $s = $("#khlnMau").html("<option value=''>Đang tải…</option>").prop("disabled", true);
        goi("khcp-lapnhanh-mau", { DuAnId: id || null }).done(function (r) {
            mau = r || [];
            $s.html("<option value=''>— Chọn dự án đã có kế hoạch (" + mau.length + ") —</option>" + mau.map(function (m) {
                var g = so(m.DoGiong), nhan = [g >= 4 ? "cùng loại" : "", g % 4 >= 2 ? "cùng CĐT" : "", g % 2 ? "cùng tỉnh" : ""].filter(Boolean).join(", ");
                return "<option value='" + E(m.DuAnId) + "' data-ma='" + E(m.MaDuAn) + "'>" + E((nhan ? "★ " : "") + m.MaDuAn + " — " + m.TenDuAn) +
                    E(" · " + m.SoDong + " dòng · " + trieu(m.TongKeHoach) + (nhan ? " · " + nhan : "")) + "</option>";
            }).join("")).prop("disabled", !mau.length);
            veHeSo();
        }).fail(function (m) { $s.html("<option value=''>Không tải được: " + E(m) + "</option>"); });
        cc = []; $("#khlnCc").prop("disabled", true); $("#khlnCcSo").text(id ? "…" : "chọn dự án");
        if (!id) return;
        goi("khcp-lapnhanh-chamcong", { DuAnId: id }).done(function (r) {
            if (duAnId() !== id) return;
            cc = r || [];
            var t = cc.reduce(function (a, c) { return a + so(c.ThanhTien); }, 0);
            $("#khlnCcSo").text(cc.length ? cc.length + " việc · " + tien(t) : "chưa có");
            $("#khlnCc").prop("disabled", !cc.length);
        }).fail(function () { $("#khlnCcSo").text("không tải được"); });
    }

    /* ===== 5) BẢNG CÔNG VIỆC (06/12/2026 khuya) — chủ dự án: «thiết kế khi lập kế hoạch chi phí dự án cũng giống như bảng chấm công
       nhập sản lượng cho đơn giản; cho linh hoạt thêm vô congviecController và điền số liệu vào».
       Mỗi dòng = một công việc danh mục (DM_CONGVIEC). Cách «Theo công»: khối lượng ÷ định mức / ngày = số công; số công ÷ số người = số ngày;
       thành tiền = số công × đơn giá công / ngày (mặc định = mức công của công việc). Cách «Theo đơn vị»: thành tiền = khối lượng × đơn giá / đơn vị.
       Ghi vào dòng kế hoạch: theo công → ĐVT = ĐVT công việc, SL = số người, TG = số ngày, ĐG = đơn giá công (SP 'CV' tính lại KL = TT ÷ ĐG × định mức);
       theo đơn vị → SL = khối lượng, TG = 1, ĐG = đơn giá / đơn vị. Dòng đã có (gắn công việc) mở lại để sửa; Áp dụng → lưới dòng kế hoạch, Lưu như cũ.
       Thêm công việc: ô chọn có tìm (danh mục) hoặc «＋ Công việc mới» (sb-cv-taonhanh.js → thêm vào congviecController). Lưới: Enter / ↑↓ / Tab, dán cột từ Excel. */
    var NG_CONG = 20000;
    function kdau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/[đĐ]/g, "d").toLowerCase().trim(); }
    function soVN(v) { if (v == null || v === "") return null; var t = String(v).trim().replace(/\s/g, ""); if (/,\d{1,2}$/.test(t) || (t.indexOf(",") >= 0 && t.indexOf(".") >= 0)) t = t.replace(/\./g, "").replace(",", "."); else t = t.replace(/[.,](?=\d{3}(\D|$))/g, ""); var n = parseFloat(t); return isFinite(n) ? n : null; }
    function fm(v, d) { return v == null || v === "" || !isFinite(v) ? "" : (+v).toLocaleString("vi-VN", { maximumFractionDigits: d == null ? 2 : d }); }
    function bangCv() {
        var mo = $(".khbc-nhung")[0]; if (mo && mo._dong) return mo._dong();   // 07/12: đang mở nhúng → bấm lại = đóng
        var KC = window.SBKhCongViec;
        if (!duAnId()) return bao(false, "Chọn dự án trước.");
        if (!KC || !KC.dm) return bao(false, "Chưa nạp danh mục công việc.");
        var dmCv = function () { return KC.dm() || []; };
        var nhomMd = nhomNhanSu(), dsNhom = dmNhom();
        var R = [];
        // đơn giá công / ngày mặc định khi công việc chưa có mức công: đơn giá công hay dùng nhất trong kế hoạch đang lập
        var dgHay = (function () { var d = {}; ds().forEach(function (x) { var g = so(x.DonGia); if (g >= NG_CONG) d[g] = (d[g] || 0) + 1; }); var k = Object.keys(d).sort(function (a, b) { return d[b] - d[a]; })[0]; return k ? +k : null; })();
        function tuCv(cv, it) {
            var dm = so(cv.DonVi), r = { cv: cv, rowId: it ? it.rowId : null, nhom: it ? it.NhomViecId : (nhomMd && nhomMd.NhomViecId), nd: it ? it.NoiDungChi : cv.TenGoi,
                cach: dm > 0 ? "cong" : "dv", kl: null, nguoi: 1, dg: dm > 0 ? (so(cv.MucCongMin) || dgHay) : null, cong: null };
            if (it) {
                var dg = so(it.DonGia), tt = so(it.ThanhTien);
                if (dg >= NG_CONG) { r.cach = "cong"; r.dg = dg; r.cong = tt / dg; r.nguoi = so(it.SoLuong) || 1; r.kl = dm > 0 ? Math.round(r.cong * dm) : null; }
                else { r.cach = "dv"; r.dg = dg || null; r.kl = dg > 0 ? tt / dg : so(it.SoLuong) * (so(it.ThoiGian) || 1); }
            }
            return r;
        }
        ds().forEach(function (it) {
            var id = KC.cua ? KC.cua(it) : null; if (!id) return;
            var cv = dmCv().filter(function (c) { return String(c.Id).toLowerCase() === String(id).toLowerCase(); })[0];
            if (cv) R.push(tuCv(cv, it));
        });
        function tinh(r) {
            var dm = so(r.cv.DonVi);
            if (r.cach === "cong") {
                if (dm > 0 && r.kl != null) r.cong = Math.round(r.kl / dm * 100) / 100;
                r.ngay = r.cong != null && so(r.nguoi) > 0 ? r.cong / so(r.nguoi) : null;
                r.tt = r.cong != null && r.dg != null ? Math.round(r.cong * r.dg) : null;
            } else { r.cong = null; r.ngay = null; r.tt = r.kl != null && r.dg != null ? Math.round(r.kl * r.dg) : null; }
        }
        /* 07/12/2026 (chủ dự án «tự động nhúng các nút»): Bảng công việc hiện NGAY TRONG kế hoạch — khối trên «Dòng kế hoạch» (#boxNhapDongKeHoach),
           không phủ nền / cửa sổ; ✕ / Đóng / Esc (chỉ đóng bảng) / bấm lại nút. Không có khối neo → hộp nổi như cũ. */
        var $neo = $("#boxNhapDongKeHoach"), nhung = $neo.length > 0;
        var $n = $("<div class='khbc-nen" + (nhung ? " khbc-nhung" : "") + "' role='" + (nhung ? "region" : "dialog") + "'" + (nhung ? "" : " aria-modal='true'") + " aria-label='Bảng công việc'><div class='khbc'>" +
            "<div class='khbc-dau'><h5><i class='fas fa-th' aria-hidden='true'></i>Bảng công việc — lập kế hoạch như nhập sản lượng</h5><button type='button' class='khbc-tat' aria-label='Đóng' title='Đóng (Esc)'>✕</button></div>" +
            "<div class='khbc-them'><input type='text' class='form-control' id='khbcTim' list='khbcDs' placeholder='Gõ tên / mã công việc để thêm dòng (danh mục Công việc)…' aria-label='Thêm công việc'><datalist id='khbcDs'></datalist>" +
            "<span id='khbcMoi'></span><button type='button' class='btn btn-light border' data-k='nhom' title='Thêm mọi công việc thường dùng của dự án số hoá: scan, check scan, nhập liệu, check nhập liệu, đặt tên, tích hợp'><i class='fas fa-layer-group mr-1' aria-hidden='true'></i>Bộ số hoá</button></div>" +
            "<div class='khbc-cuon'><table class='khbc-bang'><thead><tr><th class='cv'>Công việc · nội dung chi</th><th>Nhóm việc</th><th>Cách tính</th><th class='so'>Khối lượng</th><th class='so'>Định mức<small>/ ngày</small></th>" +
            "<th class='so'>Số công</th><th class='so'>Số người</th><th class='so'>Số ngày</th><th class='so'>Đơn giá<small>đ / công · đ / đv</small></th><th class='so'>Thành tiền</th><th></th></tr></thead><tbody></tbody>" +
            "<tfoot><tr><td colspan='9'>Cộng</td><td class='so' id='khbcTong'></td><td></td></tr></tfoot></table></div>" +
            "<div class='khbc-chan'><small class='text-muted'>Enter / ↑↓ đi dòng · Tab sang ô · dán cột từ Excel. Định mức / ngày, mức công lấy ở danh mục «Công việc».</small>" +
            "<span class='khbc-nut'><button type='button' class='btn btn-light border' data-k='dong'>Đóng</button><button type='button' class='btn btn-primary' data-k='apdung'><i class='fas fa-check mr-1' aria-hidden='true'></i>Áp dụng vào kế hoạch</button></span></div></div></div>");
        if (nhung) { $n.insertBefore($neo); $("#khlnBang,#khlnBang2,#khlnBang3").addClass("active").attr("aria-expanded", "true"); setTimeout(function () { try { $n[0].scrollIntoView({ block: "start", behavior: "smooth" }); } catch (e) { } }, 30); }
        else $n.appendTo("body");
        var z = 1050; $(".k-window,.modal.show,.sln-nen").filter(":visible").each(function () { z = Math.max(z, (parseInt($(this).css("z-index"), 10) || 0) + 10); });
        $n.css("z-index", z);
        function veDs() { $n.find("#khbcDs").html(dmCv().map(function (c) { return "<option value='" + E(c.TenGoi + (c.Ma ? " [" + String(c.Ma).trim() + "]" : "")) + "'></option>"; }).join("")); }
        function oSo(k, v, d, khoa) { return "<td class='so'><input type='text' inputmode='decimal' class='khbc-o' data-f='" + k + "' value='" + fm(v, d) + "'" + (khoa ? " readonly tabindex='-1'" : "") + "></td>"; }
        function ve() {
            var tong = 0;
            $n.find("tbody").html(R.length ? R.map(function (r, i) {
                tinh(r); tong += so(r.tt); var dm = so(r.cv.DonVi), dv = E(r.cv.DinhMuc || "");
                return "<tr data-i='" + i + "'><td class='cv'><b>" + E(r.cv.TenGoi) + "</b> <small>" + E(String(r.cv.Ma || "").trim()) + (dv ? " · " + dv : "") + (r.rowId ? " · dòng có sẵn" : "") + "</small>" +
                    "<input type='text' class='form-control form-control-sm' data-f='nd' value='" + E(r.nd) + "' aria-label='Nội dung chi'></td>" +
                    "<td><select class='form-control form-control-sm' data-f='nhom' aria-label='Nhóm việc'>" + dsNhom.map(function (n) { return "<option value='" + E(n.Value) + "'" + (String(n.Value).toLowerCase() === String(r.nhom || "").toLowerCase() ? " selected" : "") + ">" + E(n.Text) + "</option>"; }).join("") + "</select></td>" +
                    "<td><select class='form-control form-control-sm' data-f='cach' aria-label='Cách tính'><option value='cong'" + (r.cach === "cong" ? " selected" : "") + ">Theo công</option><option value='dv'" + (r.cach === "dv" ? " selected" : "") + ">Theo đơn vị</option></select></td>" +
                    oSo("kl", r.kl, 0) + "<td class='so mo'>" + (dm ? fm(dm, 0) : "<span title='Công việc chưa có định mức / ngày — nhập số công trực tiếp hoặc sửa ở danh mục Công việc'>—</span>") + "</td>" +
                    oSo("cong", r.cong, 2, r.cach !== "cong" || dm > 0) + oSo("nguoi", r.cach === "cong" ? r.nguoi : null, 2, r.cach !== "cong") +
                    "<td class='so mo'>" + fm(r.ngay, 2) + "</td>" + oSo("dg", r.dg, 2) +
                    "<td class='so tt'>" + (r.tt != null ? fm(r.tt, 0) : "—") + "</td><td><button type='button' class='khbc-xoa' data-k='xoa' aria-label='Bỏ dòng' title='Bỏ dòng (không xoá dòng kế hoạch đã có)'><i class='fas fa-times' aria-hidden='true'></i></button></td></tr>";
            }).join("") : "<tr><td colspan='11' class='khbc-trong'>Chưa có công việc — gõ tên ở ô trên, chọn «Bộ số hoá» hoặc «＋ Công việc mới».</td></tr>");
            $n.find("#khbcTong").text(fm(tong, 0) + " đ");
        }
        function them(cv) {
            if (!cv) return;
            var x = KC.themDm ? KC.themDm(cv) : cv;
            if (R.some(function (r) { return String(r.cv.Id).toLowerCase() === String(x.Id).toLowerCase() && !r.rowId; })) { bao(false, "«" + x.TenGoi + "» đã có trong bảng."); return; }
            R.push(tuCv(x, null)); ve(); veDs();
            setTimeout(function () { $n.find("tbody tr").last().find("[data-f='kl']").focus(); }, 30);
        }
        ve(); veDs();
        if (!dmCv().length && KC.nap) { KC.nap(); setTimeout(veDs, 1500); }
        if (window.SBCvTaoNhanh) $n.find("#khbcMoi").append(SBCvTaoNhanh.nut({ ten: function () { return $n.find("#khbcTim").val() || ""; }, duAnId: duAnId, khiXong: function (cv) { $n.find("#khbcTim").val(""); them(cv); } }));
        $n.find("#khbcTim").on("change", function () {
            var v = this.value, m = /\[([^\]]+)\]\s*$/.exec(v), k = kdau(v.replace(/\s*\[[^\]]*\]\s*$/, ""));
            var cv = dmCv().filter(function (c) { return (m && String(c.Ma || "").trim() === m[1]) || kdau(c.TenGoi) === k; })[0];
            if (cv) { this.value = ""; them(cv); }
        });
        $n.on("click", "[data-k='nhom']", function () {
            ["scanA4", "scanA3", "scanA2A0", "checkscan", "nl", "checknl", "datten", "bm12-tichhop"].forEach(function (ma) {
                var cv = dmCv().filter(function (c) { return String(c.Ma || "").trim() === ma; })[0];
                if (cv && !R.some(function (r) { return r.cv.Id === cv.Id; })) R.push(tuCv(cv, null));
            });
            ve();
        });
        function dong() { $n.remove(); window.removeEventListener("keydown", esc, true); $("#khlnBang,#khlnBang2,#khlnBang3").removeClass("active").attr("aria-expanded", "false"); }
        $n[0]._dong = dong;
        function esc(e) { if (e.key === "Escape" && document.contains($n[0]) && $n.is($(".khbc-nen").last()) && !$(".sbcvtn-nen:visible,.sb-cvtn:visible,.k-window:visible,.swal2-container").length) { e.preventDefault(); e.stopImmediatePropagation(); dong(); } }
        window.addEventListener("keydown", esc, true);
        $n.on("click", function (e) { if (e.target === this) dong(); });
        $n.on("click", ".khbc-tat,[data-k='dong']", dong);
        $n.on("click", "[data-k='xoa']", function () { R.splice(+$(this).closest("tr").data("i"), 1); ve(); });
        $n.on("change", "select[data-f], input[data-f='nd']", function () {
            var r = R[+$(this).closest("tr").data("i")], f = $(this).data("f");
            if (f === "cach") { r.cach = this.value; if (r.cach === "dv" && r.dg >= NG_CONG && so(r.cv.DonVi) > 0) r.dg = Math.round(r.dg / so(r.cv.DonVi) * 100) / 100; else if (r.cach === "cong" && r.dg != null && r.dg < NG_CONG && so(r.cv.DonVi) > 0) r.dg = Math.round(r.dg * so(r.cv.DonVi)); ve(); }
            else if (f === "nhom") r.nhom = this.value; else r.nd = this.value;
        });
        $n.on("change", "input.khbc-o", function () {
            var $o = $(this), i = +$o.closest("tr").data("i"), f = $o.data("f"), r = R[i], v = soVN(this.value);
            r[f] = v; if (f === "nguoi" && !(v > 0)) r.nguoi = 1;
            var foc = document.activeElement && $(document.activeElement).is("input.khbc-o") ? [$(document.activeElement).closest("tr").data("i"), $(document.activeElement).data("f")] : null;
            ve(); if (foc) $n.find("tr[data-i='" + foc[0] + "'] [data-f='" + foc[1] + "']").focus().select();
        });
        $n.on("focus", "input.khbc-o", function () { this.select(); });
        $n.on("keydown", "input.khbc-o", function (e) {
            var $tr = $(this).closest("tr"), f = $(this).data("f"), di = e.key === "Enter" || e.key === "ArrowDown" ? 1 : e.key === "ArrowUp" ? -1 : 0;
            if (!di) return; e.preventDefault(); $(this).trigger("change");
            var $d = $n.find("tr[data-i='" + ($tr.data("i") + di) + "'] [data-f='" + f + "']"); if ($d.length) $d.focus();
        });
        $n.on("paste", "input.khbc-o", function (e) {
            var t = (e.originalEvent.clipboardData || window.clipboardData).getData("text"); if (!t || t.indexOf("\n") < 0 && t.indexOf("\t") < 0) return;
            e.preventDefault();
            var dong0 = +$(this).closest("tr").data("i"), cot = ["kl", "cong", "nguoi", "dg"], c0 = cot.indexOf($(this).data("f"));
            t.replace(/\r/g, "").split("\n").filter(function (x, k, a) { return x !== "" || k < a.length - 1; }).forEach(function (h, k) {
                var r = R[dong0 + k]; if (!r) return;
                h.split("\t").forEach(function (v, j) { var f = cot[c0 + j]; if (f) r[f] = soVN(v); });
            });
            ve();
        });
        $n.on("click", "[data-k='apdung']", function () {
            $n.find("input.khbc-o:focus").trigger("change");
            var moi = 0, sua = 0, bo = 0;
            R.forEach(function (r) {
                tinh(r);
                if (!(so(r.tt) > 0)) { bo++; return; }
                var nv = nhom(r.nhom, null, null), dvCv = r.cv.DinhMuc || "";
                var d = $.extend({}, nv, { NoiDungChi: $.trim(r.nd) || r.cv.TenGoi, CachTinhId: 0, GhiChu: "", IsDauRa: false, HeSoQuyDoi: 1, ThanhTien: Math.round(r.tt) });
                if (r.cach === "cong") $.extend(d, { DVT: dvCv || "Công", SoLuong: so(r.nguoi) || 1, ThoiGian: Math.round(so(r.ngay) * 100) / 100, DonGia: r.dg });
                else $.extend(d, { DVT: dvCv, SoLuong: r.kl, ThoiGian: 1, DonGia: r.dg });
                var it = r.rowId ? ds().filter(function (x) { return x.rowId === r.rowId; })[0] : null;
                if (it) { $.extend(it, d, { GhiChu: it.GhiChu, IsDauRa: it.IsDauRa, HeSoQuyDoi: it.HeSoQuyDoi }); sua++; }
                else { themDong(d, r.cv.Id); moi++; }
            });
            if (!moi && !sua) return bao(false, "Chưa có dòng nào có thành tiền — nhập khối lượng / số công và đơn giá.");
            dong();
            if (typeof window.renderTableChiTiet === "function") window.renderTableChiTiet();
            bao(true, "Đã đưa " + (moi ? moi + " dòng mới" : "") + (moi && sua ? ", " : "") + (sua ? "sửa " + sua + " dòng" : "") + " vào kế hoạch" + (bo ? " (bỏ " + bo + " dòng chưa có thành tiền)" : "") + ". Xem lại rồi bấm Lưu.");
        });
        if (!$("#sbKhbcCss").length) $("head").append("<style id='sbKhbcCss'>" +
            ".khbc-nen{position:fixed;inset:0;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".khbc{background:var(--bg-card, #fff);border-radius:var(--sb-bo-khung,10px);width:min(1280px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
            ".khbc-dau{display:flex;align-items:center;gap:10px;padding:12px 14px 6px}.khbc-dau h5{margin:0;font-size:16px;font-weight:700;flex:1;min-width:0}.khbc-dau h5 i{color:var(--primary-color);margin-right:6px}" +
            ".khbc-tat{border:0;background:none;font-size:18px;min-width:41px;min-height:41px;border-radius:var(--sb-bo-o,8px)}.khbc-tat:hover{background:#f1f3f5}" +
            ".khbc-them{display:flex;gap:8px;padding:6px 14px 10px;flex-wrap:wrap}.khbc-them #khbcTim{flex:1 1 320px;min-height:41px}.khbc-them .btn,.khbc-them button{min-height:41px;min-width:max-content}" +
            ".khbc-cuon{overflow:auto;flex:1 1 auto;min-height:300px;border-top:1px solid var(--border-color, #eef0f3);border-bottom:1px solid var(--border-color, #eef0f3)}" +
            ".khbc-bang{width:100%;border-collapse:collapse;font-size:13px}.khbc-bang th{position:sticky;top:0;background:var(--bg-body, #f6f8fb);z-index:2;padding:6px;font-size:12px;font-weight:600;white-space:nowrap;text-align:left;vertical-align:bottom}" +
            ".khbc-bang th small{display:block;font-weight:400;color:var(--text-muted, #6c757d)}.khbc-bang td{padding:4px 6px;border-bottom:1px solid var(--border-color, #f1f3f5);vertical-align:middle}.khbc-bang .so{text-align:right}" +
            ".khbc-bang td.cv{min-width:240px}.khbc-bang td.cv small{color:var(--text-muted, #6c757d)}.khbc-bang td.cv input{margin-top:3px}.khbc-bang select{min-width:130px}" +
            ".khbc-o{width:104px;min-height:36px;text-align:right;border:1px solid var(--border-color, #dee2e6);border-radius:6px;padding:2px 6px}.khbc-o:focus{outline:2px solid var(--primary-color,#4b69bd);border-color:transparent}" +
            ".khbc-o[readonly]{background:#f5f8ff;color:var(--color-label, #495057)}.khbc-bang td.mo{color:var(--text-muted, #6c757d)}.khbc-bang td.tt{font-weight:700;white-space:nowrap}" +
            ".khbc-bang tfoot td{position:sticky;bottom:0;background:var(--bg-body, #f6f8fb);font-weight:700;padding:8px 6px}.khbc-trong{text-align:center;color:var(--text-muted, #6c757d);padding:60px 10px!important}" +
            ".khbc-xoa{border:0;background:none;color:var(--color-danger-text, #c0392b);min-width:36px;min-height:36px;border-radius:6px}.khbc-xoa:hover{background:#fdecea}" +
            ".khbc-chan{display:flex;align-items:center;gap:10px;padding:10px 14px;flex-wrap:wrap}.khbc-chan small{flex:1 1 260px}.khbc-nut{display:inline-flex;gap:8px;margin-left:auto}.khbc-nut .btn{min-height:41px;min-width:max-content}" +
            ".khbc-nen.khbc-nhung{position:static;inset:auto;background:none;display:block;padding:0;margin:0 0 10px;z-index:auto!important}.khbc-nhung .khbc{width:100%;max-height:min(640px,calc(100vh - 160px));box-shadow:none;border:1px solid var(--primary-color,#4b69bd);border-left-width:3px}.khbc-nhung .khbc-cuon{min-height:200px}" +
            "@media (max-width:767.98px){.khbc-nhung .khbc{height:auto;max-height:none;border-radius:var(--sb-bo-khung,10px)}.khbc-nhung .khbc-cuon{max-height:60vh}}" +
            "@media (max-width:767.98px){.khbc-nen{padding:0}.khbc{max-height:100vh;height:100vh;border-radius:0}.khbc-nut{width:100%;margin:0}.khbc-nut .btn{flex:1 1 0}.khbc-them #khbcTim{flex-basis:100%}}</style>");
    }

    function gan() {
        if (!$("#boxNhapDongKeHoach").length || $("#boxLapNhanh").length) return;
        if (!$("#sbKhlnCss").length) $("head").append("<style id='sbKhlnCss'>" +
            "#boxLapNhanh .khln-hang{display:grid;grid-template-columns:minmax(0,1fr) auto auto;gap:8px;align-items:center;margin-bottom:8px}" +
            "#boxLapNhanh .khln-hang2{display:flex;flex-wrap:wrap;gap:8px;align-items:center}" +
            "#boxLapNhanh .btn{min-height:41px;min-width:max-content}#boxLapNhanh select{min-height:41px}" +
            "#boxLapNhanh .khln-luong{display:inline-flex;gap:8px;align-items:center}#boxLapNhanh #khlnThang{width:96px;min-height:41px}" +
            "#boxLapNhanh .khln-qd{display:flex;align-items:center;gap:6px;margin:0;white-space:nowrap;font-size:13px}" +
            "@media (max-width:767.98px){#boxLapNhanh .khln-hang{grid-template-columns:minmax(0,1fr) auto}#boxLapNhanh .khln-hang select{grid-column:1/-1;width:100%;min-width:0;max-width:100%}#boxLapNhanh .khln-hang>*{min-width:0}#boxLapNhanh .khln-luong{flex-wrap:wrap;min-width:0;max-width:100%}" +
            "#boxLapNhanh .khln-hang2 .btn{flex:1 1 100%}#boxLapNhanh .khln-luong{flex:1 1 100%}#boxLapNhanh .khln-luong .btn{flex:1 1 auto}}</style>");
        $("<div class='card border mb-3' data-panel id='boxLapNhanh'>" +
            "<div class='card-header bg-transparent d-flex align-items-center py-2'>" +
            "<span class='mr-2' data-card-icon='sm' aria-hidden='true'><i class='fas fa-bolt'></i></span>" +
            "<div><h6 class='h6 font-weight-bold text-primary mb-0'>Lập nhanh</h6><small class='text-muted'>Điền sẵn dòng kế hoạch — xem lại, sửa trên lưới rồi bấm Lưu</small></div></div>" +
            "<div class='card-body px-3 py-2'>" +
            "<div class='khln-hang'><select id='khlnMau' class='form-control' title='Dự án đã có kế hoạch, giống dự án đang lập xếp trước (★)'></select>" +
            "<label class='khln-qd' title='Nhân đơn giá theo tỷ lệ giá trị hợp đồng dự án đang lập ÷ dự án mẫu'><input type='checkbox' id='khlnQuyDoi' disabled> Quy đổi theo giá trị HĐ <span class='text-muted' id='khlnHeSo'></span></label>" +
            "<button type='button' class='btn btn-outline-primary' id='khlnChep' disabled><i class='far fa-copy mr-2' aria-hidden='true'></i>Chép kế hoạch</button></div>" +
            "<div class='khln-hang2'>" +
            "<button type='button' class='btn btn-outline-primary' id='khlnBang' title='Lập kế hoạch như bảng chấm công nhập sản lượng: mỗi dòng một công việc (danh mục Công việc), gõ khối lượng → tự ra số công, thành tiền; thêm / tạo công việc ngay trong bảng'><i class='fas fa-th mr-2' aria-hidden='true'></i>Bảng công việc</button>" +
            "<button type='button' class='btn btn-outline-primary' id='khlnCc' disabled title='Mỗi công việc đã chấm công của dự án thành một dòng: số người × ngày công × mức công, thành tiền = thực tế'><i class='fas fa-user-clock mr-2' aria-hidden='true'></i>Từ chấm công dự án <span class='text-muted ml-1' id='khlnCcSo'>chọn dự án</span></button>" +
            "<span class='khln-luong'><button type='button' class='btn btn-outline-primary' id='khlnLuong' title='Nhân viên hưởng lương + cộng tác viên (theo chi lương hằng tháng) đã ghi giờ / được phân công dự án: giờ đã ghi + bình quân 3 tháng × số tháng còn lại, × đơn giá giờ bảng lương gần nhất (gồm BH công ty), gộp theo chức vụ (CTV tách nhóm riêng). Cần quyền xem lương.'><i class='fas fa-user-tie mr-2' aria-hidden='true'></i>Nhân công hưởng lương</button>" +
            "<input type='number' min='0' step='0.5' id='khlnThang' class='form-control' placeholder='theo HĐ' title='Số tháng dự kiến còn lại (để trống = đến hết hiệu lực hợp đồng dự án; 0 = chỉ giờ đã ghi)' aria-label='Số tháng còn lại'><small class='text-muted'>tháng còn lại</small></span>" +
            "<button type='button' class='btn btn-outline-primary d-none' id='khlnQc'><i class='fas fa-magic mr-2' aria-hidden='true'></i>Theo quy chế tài chính</button>" +
            "</div></div></div>").insertBefore("#boxNhapDongKeHoach");
        $("#khlnMau").on("change", veHeSo);
        $("#khlnChep").on("click", chep);
        $("#khlnCc").on("click", tuChamCong);
        $("#khlnBang").on("click", bangCv);
        // nút chính ở đầu thẻ «Nhập dòng kế hoạch»: công việc (congviecController) thêm vào và nhập như màn nhập sản lượng
        if (!$("#khlnBang2").length) $("#boxNhapDongKeHoach > .card-header").append("<button type='button' class='btn btn-sm btn-outline-primary ml-auto' id='khlnBang2' style='min-height:41px;min-width:max-content' title='Thêm công việc (danh mục Công việc) và nhập khối lượng / đơn giá như màn nhập sản lượng'><i class='fas fa-th mr-1' aria-hidden='true'></i>Nhập theo bảng công việc</button>");
        $("#khlnBang2").off("click").on("click", bangCv);
        $("#khlnLuong").on("click", tuLuong);
        $("#khlnQc").on("click", function () { $("#qcDien").trigger("click"); });
        // nút «Theo quy chế» hiện cùng hộp quy chế sẵn có (khi dự án có hợp đồng + quy chế)
        var dongBoQc = function () { $("#khlnQc").toggleClass("d-none", $("#boxQuyChe").hasClass("d-none") || !$("#qcDien").is(":visible")); };
        if (window.MutationObserver && $("#boxQuyChe").length) new MutationObserver(dongBoQc).observe($("#boxQuyChe")[0], { attributes: true, attributeFilter: ["class"] });
        $("#DuAnId").off("change.khln").on("change.khln", function () { setTimeout(function () { nap(); }, 0); });
        setTimeout(function () { nap(true); dongBoQc(); }, 300);
    }

    window.SBKhLapNhanh = { gan: gan, nap: nap };
    $(function () { gan(); });
})(jQuery);
