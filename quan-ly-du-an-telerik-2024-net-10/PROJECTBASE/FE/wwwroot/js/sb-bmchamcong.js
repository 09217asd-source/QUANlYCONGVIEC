/* 12/12/2026 (chủ dự án «bổ sung chức năng export ra các file excel theo tất cả những mẫu đã từng import trước đây của các dự án,
   nhưng chỉnh chu dòng cột lại, đặt tên file BMChamCong_BM1, BMChamCong_BM2…») — XUẤT CHẤM CÔNG DỰ ÁN THEO MẪU.
   Mẫu (đều từng nhập vào phần mềm):
     BM1  Bảng chấm công tháng cộng tác viên  — mẫu Google Sheet «chấm công tính lương CL – SH UBND VT» (ô 1 · 1/2 · 3h30p · +OT) + TT NHAN SU + KHOI LUONG
     BM2  Chấm công Giờ · Khối lượng theo ngày — mẫu «CHAMCONG CM_CL_SL» (Cà Mau): mỗi người một khối dòng công việc + Tổng + OT
     BM3  Chấm công theo công việc từng ngày   — mẫu «CHAM CONG ĐHDN»: mỗi ngày 4 cột T.gian · Loại · Nội dung · K.lượng
     BM4  Bảng lương dự án + chi phí nhân công — mẫu sổ «BM12 HNV» (sheet Bang luong + CP NC chi tiet)
   Chỉnh chu so với tệp gốc: tiêu đề + kỳ rõ, đầu bảng gộp ô đúng, ngày thật (không lệch năm), chỉ dòng có số, cột tổng + thành tiền, ghim đầu bảng / tên,
   định dạng số, cột rộng vừa chữ, CN tô nhạt, mỗi mẫu kèm sheet «Danh mục công việc» (mã, định mức, đơn vị, mức công).
   Nguồn: lệnh `ds` + `mau` của /ChamCongNhanVien/SanLuongNhanhApi (quyền như Nhập nhanh sản lượng; hồ sơ CCCD/STK chỉ khi có quyền ghi dự án). Chỉ FE, không SQL.
   Dùng: SBBmChamCong.mo({ duAnId, tuNgay, denNgay, chon: ["BM1"] }) — cửa sổ chọn mẫu (✕ / Esc / bấm nền). */
(function (w, $) {
    "use strict";
    if (w.SBBmChamCong) return;
    var API = "/ChamCongNhanVien/SanLuongNhanhApi/";
    var MAU = [
        { ma: "BM1", ten: "Bảng chấm công tháng cộng tác viên", goc: "mẫu chấm công tính lương CL – UBND Vũng Tàu", tep: "BangCongThang", thang: true },
        { ma: "BM2", ten: "Chấm công Giờ · Khối lượng theo ngày", goc: "mẫu CHAMCONG CM_CL_SL (Cà Mau)", tep: "GioKhoiLuong" },
        { ma: "BM3", ten: "Chấm công theo công việc từng ngày", goc: "mẫu CHAM CONG ĐHDN (T.gian · Loại · Nội dung · K.lượng)", tep: "CongViecNgay" },
        { ma: "BM4", ten: "Bảng lương dự án + chi phí nhân công theo việc", goc: "mẫu sổ BM12 HNV (Bang luong · CP NC chi tiet)", tep: "BangLuongDuAn" }
    ];
    function api(lenh, d) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập." : "Không kết nối được máy chủ."); });
    }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function lo(x) { return String(x || "").toLowerCase(); }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function ngayTu(s) { var p = String(s).split("-"); return new Date(+p[0], +p[1] - 1, +p[2]); }
    function r2(x) { return Math.round((+x || 0) * 100) / 100; }
    function gioChu(g) { var h = Math.floor(g + 1e-9), p = Math.round((g - h) * 60); return h + "h" + (p ? p + "p" : ""); }
    var THU = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"], THU_DAI = ["CN", "Thứ 2", "Thứ 3", "Thứ 4", "Thứ 5", "Thứ 6", "Thứ 7"];
    function bao(ok, m) { try { if (ok && w.showSuccessNotify) return showSuccessNotify(m); if (!ok && w.showErrorNotify) return showErrorNotify(m); } catch (e) { } if (!ok) alert(m); }

    /* ---------- kiểu ô dùng chung ---------- */
    var B = { color: "#9aa5b5", size: 1 }, VIEN = { borderTop: B, borderBottom: B, borderLeft: B, borderRight: B };
    var DAU = { bold: true, background: "#dbe5f1", textAlign: "center", verticalAlign: "center", wrap: true };
    var CN_NEN = "#fdeeee", TONG_NEN = "#f2f5f9", NHOM_NEN = "#eef3f8";
    function c0(v, x) { return $.extend({ value: v == null ? "" : v, fontSize: 10 }, x || {}); }
    function c_(v, x) { return $.extend({ value: v == null || v === 0 && x && x.anKhong ? "" : v, fontSize: 10, verticalAlign: "center" }, VIEN, x || {}); }
    function so(v, x) { v = r2(v); return c_(v || "", $.extend({ format: "#,##0.##", textAlign: "right" }, x || {})); }
    function tien(v, x) { v = Math.round(+v || 0); return c_(v || "", $.extend({ format: "#,##0", textAlign: "right" }, x || {})); }
    function tieuDe(t, nc, phu) {
        var r = [{ cells: [c0(t, { colSpan: nc, bold: true, fontSize: 14, textAlign: "center" })], height: 28 }];
        if (phu) r.push({ cells: [c0(phu, { colSpan: nc, italic: true, textAlign: "center", color: "#555555" })] });
        return r;
    }
    function ghiChuCuoi(nc, t) { return { cells: [c0(t + " Nguồn: chấm công dự án trên SmartBee, xuất " + kendo.toString(new Date(), "HH:mm dd/MM/yyyy") + ".", { colSpan: nc, italic: true, color: "#666666", wrap: true })], height: 30 }; }

    /* ---------- chuẩn hoá dữ liệu ---------- */
    function chuanBi(ds, mau, tu, den, kemTrong) {
        var cv = {}, dsCv = [];
        (ds.CongViec || []).forEach(function (c) { cv[lo(c.CongViecId)] = c; });
        var ngay = [], d = ngayTu(tu), e = ngayTu(den);
        while (d <= e) { ngay.push(iso(d)); d = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1); }
        var o = {}, coCv = {};
        (ds.O || []).forEach(function (x) {
            var g = +x.TGian || 0, t = +x.OT_TGian || 0, k = +x.KLuong || 0, kt = +x.OT_KLuong || 0, tt = +x.ThanhTien || 0;
            if (!g && !t && !k && !kt && !tt) return;
            var n = lo(x.NhanSuId); (o[n] = o[n] || []).push(x); coCv[lo(x.CongViecId)] = 1;
        });
        Object.keys(coCv).forEach(function (k) { dsCv.push(cv[k] || { CongViecId: k, TenGoi: "(công việc đã xoá)", Ma: "" }); });
        dsCv.sort(function (a, b) { return String(a.Ma || a.TenGoi || "").localeCompare(String(b.Ma || b.TenGoi || ""), "vi"); });
        var thong = {}; (ds.Nguoi || []).forEach(function (n) { thong[lo(n.NhanSuId)] = n; });
        var nguoi = (mau.Nguoi || []).slice();
        nguoi.forEach(function (n) { thong[lo(n.NhanSuId)] = $.extend({}, thong[lo(n.NhanSuId)] || {}, n); });
        Object.keys(o).forEach(function (k) { if (!nguoi.some(function (n) { return lo(n.NhanSuId) === k; })) nguoi.push(thong[k] || { NhanSuId: k, HoTen: "(không rõ)" }); });
        if (!kemTrong) nguoi = nguoi.filter(function (n) { return o[lo(n.NhanSuId)]; });
        nguoi.sort(function (a, b) { return String(a.TenTo || "").localeCompare(String(b.TenTo || ""), "vi") || String(a.HoTen || "").localeCompare(String(b.HoTen || ""), "vi"); });
        return { cv: cv, dsCv: dsCv, ngay: ngay, o: o, nguoi: nguoi, mau: mau, ds: ds, tu: tu, den: den };
    }
    function nhanCv(c) { return (c.Ma ? c.Ma + " — " : "") + (c.TenGoi || ""); }
    function laThangDu(tu, den) { var a = ngayTu(tu), b = ngayTu(den); return a.getDate() === 1 && b.getMonth() === a.getMonth() && new Date(b.getFullYear(), b.getMonth(), b.getDate() + 1).getDate() === 1; }
    function kyChu(tu, den) {
        if (laThangDu(tu, den)) return "THÁNG " + tu.slice(5, 7) + "/" + tu.slice(0, 4);
        return "TỪ " + tu.slice(8, 10) + "/" + tu.slice(5, 7) + "/" + tu.slice(0, 4) + " ĐẾN " + den.slice(8, 10) + "/" + den.slice(5, 7) + "/" + den.slice(0, 4);
    }
    function kyTep(tu, den) { return laThangDu(tu, den) ? "T" + tu.slice(5, 7) + "-" + tu.slice(0, 4) : tu.slice(8, 10) + "-" + tu.slice(5, 7) + "_" + den.slice(8, 10) + "-" + den.slice(5, 7) + "-" + den.slice(0, 4); }
    function tenDa(D) { return String(((D.mau.DuAn || {}).TenDuAn) || ""); }
    function sheetDanhMuc(D) {
        var rows = [{ cells: [c0("DANH MỤC CÔNG VIỆC — ĐỊNH MỨC", { colSpan: 7, bold: true, fontSize: 13 })], height: 24 }];
        rows.push({ cells: ["STT", "Mã công việc", "Công việc", "Định mức / 8h", "Đơn vị", "Mức công (đ / 8h)", "Cách tính"].map(function (t) { return c_(t, DAU); }), height: 32 });
        D.dsCv.forEach(function (c, i) {
            var cach = { GIO: "Theo giờ", SANLUONG: "Theo sản lượng", KY: "Theo kỳ", KHOANDUAN: "Khoán dự án" }[c.Cach] || (c.TheoGio ? "Theo giờ" : "Theo sản lượng");
            rows.push({ cells: [c_(i + 1, { textAlign: "center" }), c_(c.Ma || ""), c_(c.TenGoi || "", { wrap: true }), so(c.DinhMuc), c_(c.DonVi || ""), tien(c.MucCong), c_(cach)] });
        });
        if (!D.dsCv.length) rows.push({ cells: [c_("Không có công việc nào có số trong kỳ.", { colSpan: 7, italic: true })] });
        return { title: "Danh muc cong viec", columns: [40, 110, 280, 90, 80, 110, 110].map(function (x) { return { width: x }; }), rows: rows, freezePane: { rowSplit: 2 } };
    }
    function tongNguoi(D, n) {
        var t = { g: 0, ot: 0, kl: 0, klot: 0, tt: 0, ng: {}, cv: {} };
        (D.o[lo(n.NhanSuId)] || []).forEach(function (x) {
            var g = +x.TGian || 0, ot = +x.OT_TGian || 0, k = +x.KLuong || 0, kt = +x.OT_KLuong || 0, tt = +x.ThanhTien || 0, ng = x.Ngay, c = lo(x.CongViecId);
            t.g += g; t.ot += ot; t.kl += k; t.klot += kt; t.tt += tt;
            var a = t.ng[ng] = t.ng[ng] || { g: 0, ot: 0, kl: 0, klot: 0, tt: 0, cv: {} };
            a.g += g; a.ot += ot; a.kl += k; a.klot += kt; a.tt += tt;
            var b = a.cv[c] = a.cv[c] || { g: 0, ot: 0, kl: 0, klot: 0, nd: "" }; b.g += g; b.ot += ot; b.kl += k; b.klot += kt; if (x.NoiDung && !b.nd) b.nd = x.NoiDung;
            var z = t.cv[c] = t.cv[c] || { g: 0, ot: 0, kl: 0, klot: 0, tt: 0 }; z.g += g; z.ot += ot; z.kl += k; z.klot += kt; z.tt += tt;
        });
        return t;
    }
    function dauNgay(D, soCot, them) {   // 2 hàng đầu ngày: «Thứ» + «dd/MM», mỗi ngày soCot cột
        var h1 = [], h2 = [];
        D.ngay.forEach(function (s) {
            var dt = ngayTu(s), cn = dt.getDay() === 0, x = cn ? { background: "#fde2e2" } : {};
            h1.push(c_(THU_DAI[dt.getDay()], $.extend({ colSpan: soCot }, DAU, x)));
            h2.push(c_(s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4), $.extend({ colSpan: soCot }, DAU, x)));
        });
        return { h1: h1, h2: h2 };
    }

    /* ---------- BM1: bảng chấm công tháng CTV (mẫu Vũng Tàu) ---------- */
    function bm1(D) {
        var tu = D.tu, y = +tu.slice(0, 4), m = +tu.slice(5, 7), mm = ("0" + m).slice(-2), soNgay = D.ngay.length, mau = D.mau;
        var oNgay = function (g, ot) {
            var v = g ? (Math.abs(g - 8) < 0.01 ? 1 : Math.abs(g - 4) < 0.01 ? "1/2" : gioChu(g)) : "";
            if (ot) v = (v === "" ? "" : v + " ") + "+" + gioChu(ot);
            return v;
        };
        var nc = 4 + soNgay + 6, rows = tieuDe("BẢNG CHẤM CÔNG CỘNG TÁC VIÊN DỰ ÁN " + tenDa(D).toUpperCase() + " - " + kyChu(D.tu, D.den), nc, ((mau.DuAn || {}).MaDuAn || ""));
        var h1 = [c_("STT", $.extend({ rowSpan: 2 }, DAU)), c_("Họ và tên", $.extend({ rowSpan: 2 }, DAU)), c_("Tổng công", $.extend({ colSpan: 2 }, DAU))], h2 = [c_("Công CB", DAU), c_("Công OT", DAU)];
        D.ngay.forEach(function (s) { var dt = ngayTu(s), x = dt.getDay() === 0 ? { background: "#fde2e2" } : {}; h1.push(c_(s.slice(8, 10) + "/" + s.slice(5, 7), $.extend({}, DAU, x))); h2.push(c_(THU[dt.getDay()], $.extend({}, DAU, x))); });
        ["Nội dung công việc giao", "K.lượng giao", "Khối lượng đạt", "Giờ ngoài 8h/ngày hoặc ngày CN", "Năng suất vượt", "Ghi chú"].forEach(function (t) { h1.push(c_(t, $.extend({ rowSpan: 2 }, DAU))); });
        rows.push({ cells: h1, height: 42 }); rows.push({ cells: h2 });
        var to = {}, dsTo = []; D.nguoi.forEach(function (n) { var k = n.TenTo || ""; if (!to[k]) { to[k] = []; dsTo.push(k); } to[k].push(n); });
        var tong = { cb: 0, ot: 0, ng: {} }, ngd = function (s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) : ""; }, stt = 0;
        dsTo.forEach(function (k) {
            if (dsTo.length > 1) rows.push({ cells: [c_(""), c_("Nhóm " + (k || "chưa phân tổ"), { bold: true, colSpan: nc - 1, background: NHOM_NEN })] });
            to[k].forEach(function (n) {
                var t = tongNguoi(D, n), viec = {}, kl = {}, gioNgoai = 0;
                Object.keys(t.cv).forEach(function (c) { var cc = D.cv[c] || {}; if (cc.TenGoi) viec[cc.TenGoi] = 1; var q = t.cv[c].kl + t.cv[c].klot; if (q && !cc.TheoGio) { var dv = cc.DonVi || ""; kl[dv] = (kl[dv] || 0) + q; } });
                var r = [c_(++stt, { textAlign: "center" }), c_(n.HoTen + (n.VaiTro ? " (" + n.VaiTro + ")" : ""), { bold: !!n.VaiTro }), so(t.g / 8), so(t.ot / 8)];
                D.ngay.forEach(function (s) {
                    var z = t.ng[s], cn = ngayTu(s).getDay() === 0;
                    if (z && cn) gioNgoai += z.g; if (z) { gioNgoai += z.ot; tong.ng[s] = (tong.ng[s] || 0) + z.g / 8; }
                    r.push(c_(z ? oNgay(z.g, z.ot) : "", $.extend({ textAlign: "center" }, cn ? { background: CN_NEN } : {})));
                });
                var gc = []; if (n.NgayVao && n.NgayVao >= D.tu && n.NgayVao <= D.den) gc.push("Vào " + ngd(n.NgayVao)); if (n.NgayRa && n.NgayRa <= D.den) gc.push("Nghỉ sau " + ngd(n.NgayRa));
                r.push(c_(Object.keys(viec).join("; "), { wrap: true }), c_(""), c_(Object.keys(kl).map(function (dv) { return r2(kl[dv]).toLocaleString("vi-VN") + (dv ? " " + dv : ""); }).join("; "), { wrap: true }),
                       so(gioNgoai), c_(""), c_(gc.join(" · "), { wrap: true }));
                tong.cb += t.g / 8; tong.ot += t.ot / 8; rows.push({ cells: r });
            });
        });
        var rt = [c_("", { background: TONG_NEN }), c_("Tổng cộng", { bold: true, background: TONG_NEN }), so(tong.cb, { bold: true, background: TONG_NEN }), so(tong.ot, { bold: true, background: TONG_NEN })];
        D.ngay.forEach(function (s) { rt.push(so(tong.ng[s], { bold: true, textAlign: "center", background: TONG_NEN })); });
        for (var e = 0; e < 6; e++) rt.push(c_("", { background: TONG_NEN }));
        rows.push({ cells: rt });
        rows.push(ghiChuCuoi(nc, "Ô ngày: 1 = đủ 8 giờ · 1/2 = 4 giờ · 3h30p = số giờ làm · «+2h» = giờ làm thêm (OT). Công = giờ ÷ 8."));
        var cols1 = [{ width: 36 }, { width: 190 }, { width: 58 }, { width: 58 }];
        D.ngay.forEach(function () { cols1.push({ width: 46 }); });
        cols1.push({ width: 200 }, { width: 70 }, { width: 110 }, { width: 110 }, { width: 70 }, { width: 160 });
        /* TT NHAN SU — đúng 19 cột mẫu */
        var hs = mau.CoHoSo, nd = function (s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; };
        var cot2 = ["STT", "Ngày vào", "Mã ctv", "HỌ VÀ LÓT", "TÊN", "NGÀY SINH\n(dd/mm/yyyy)", "SỐ CCCD", "NGÀY CẤP\n(dd/mm/yyyy)", "NƠI CẤP CCCD", "Chụp CCCD mặt trước", "Chụp CCCD mặt sau",
                    "Đã ký Thỏa thuận bảo mật thông tin chưa ?", "SĐT", "EMAIL / địa chỉ", "SỐ TÀI KHOẢN", "NGƯỜI THỤ HƯỞNG", "TÊN NGÂN HÀNG", "CHI NHÁNH NGÂN HÀNG", "GHI CHÚ"];
        var rows2 = [{ cells: cot2.map(function (t) { return c_(t, DAU); }), height: 46 }];
        D.nguoi.forEach(function (n, i) {
            var ht = String(n.HoTen || "").trim(), cat = ht.lastIndexOf(" "), anh = +n.SoAnhCCCD || 0;
            var gc = [n.TenTo ? "Nhóm " + n.TenTo : "", n.VaiTro || "", n.NgayRa ? "Nghỉ sau " + nd(n.NgayRa) : "", n.GhiChu || ""].filter(Boolean).join(" · ");
            rows2.push({ cells: [c_(i + 1, { textAlign: "center" }), c_(nd(n.NgayVao)), c_(n.MaNhanSu || ""), c_(cat > 0 ? ht.slice(0, cat) : ""), c_(cat > 0 ? ht.slice(cat + 1) : ht),
                c_(nd(n.NgaySinh)), c_(n.CCCD || ""), c_(nd(n.NgayCap)), c_(n.NoiCap || ""), c_(anh ? "Đã có (" + anh + " ảnh)" : ""), c_(anh > 1 ? "Đã có" : ""), c_(""),
                c_(n.SoDienThoai || ""), c_(n.Email || ""), c_(n.SoTaiKhoan || ""), c_(n.ChuTaiKhoan || ""), c_(n.NganHang || ""), c_(n.ChiNhanh || ""), c_(gc, { wrap: true })] });
        });
        if (!hs) rows2.push({ cells: [c_("Bạn chỉ có quyền xem dự án — các cột hồ sơ (CCCD, SĐT, tài khoản) để trống.", { colSpan: cot2.length, italic: true })] });
        /* KHOI LUONG */
        var rows3 = [];
        if ((mau.KhoiLuong || []).length) {
            rows3.push({ cells: [c0("KHỐI LƯỢNG TÀI LIỆU CẦN HOÀN THIỆN (mét)", { colSpan: 8, bold: true, fontSize: 12 })] });
            rows3.push({ cells: ["STT", "Khối tài liệu", "ĐVT KH (mét)", "TL trần / kiểm tra trước (mét)", "Phụ lục điều chỉnh", "Hồ sơ loại", "Còn lại (mét)", "Ghi chú"].map(function (t) { return c_(t, DAU); }), height: 32 });
            var s3 = { m: 0, t: 0 };
            mau.KhoiLuong.forEach(function (k, i) {
                var con = k.KiemTraMoi != null ? (+k.KiemTraMoi || 0) - (+k.HoSoLoai || 0) : ""; s3.m += +k.KiemTraMoi || 0; s3.t += +k.KiemTraTruoc || 0;
                rows3.push({ cells: [c_(i + 1, { textAlign: "center" }), c_(k.DiaBan), so(k.KiemTraMoi), so(k.KiemTraTruoc), so(k.PhuLucDieuChinh), so(k.HoSoLoai), so(con), c_(k.GhiChu || "", { wrap: true })] });
            });
            rows3.push({ cells: [c_("", { background: TONG_NEN }), c_("Tổng cộng", { bold: true, background: TONG_NEN }), so(s3.m, { bold: true, background: TONG_NEN }), so(s3.t, { bold: true, background: TONG_NEN }), c_("", { background: TONG_NEN }), c_("", { background: TONG_NEN }), c_("", { background: TONG_NEN }), c_("", { background: TONG_NEN })] });
            rows3.push({ cells: [c0("")] });
        }
        var klT = {}; (D.ds.O || []).forEach(function (x) { var k = lo(x.CongViecId); klT[k] = klT[k] || { kl: 0, g: 0 }; klT[k].kl += (+x.KLuong || 0) + (+x.OT_KLuong || 0); klT[k].g += (+x.TGian || 0) + (+x.OT_TGian || 0); });
        rows3.push({ cells: [c0("KẾ HOẠCH ↔ ĐẠT " + kyChu(D.tu, D.den) + " THEO CÔNG VIỆC", { colSpan: 8, bold: true, fontSize: 12 })] });
        rows3.push({ cells: ["STT", "Nội dung chi phí (kế hoạch)", "Công việc", "ĐVT", "Số lượng kế hoạch", "Khối lượng đạt trong kỳ", "Giờ công trong kỳ", "Công (giờ ÷ 8)"].map(function (t) { return c_(t, DAU); }), height: 32 });
        (mau.KeHoach || []).forEach(function (k, i) {
            var z = klT[lo(k.CongViecId)] || { kl: 0, g: 0 };
            rows3.push({ cells: [c_(i + 1, { textAlign: "center" }), c_(k.NoiDungChi, { wrap: true }), c_(k.CongViec, { wrap: true }), c_(k.DVT || ""), so(k.SoLuong), so(z.kl), so(z.g), so(z.g / 8)] });
        });
        if (!(mau.KeHoach || []).length) rows3.push({ cells: [c_("Dự án chưa có kế hoạch chi phí theo công việc.", { colSpan: 8, italic: true })] });
        return [
            { title: "Cham cong T" + m, columns: cols1, rows: rows, freezePane: { rowSplit: 4, colSplit: 2 } },
            { title: "TT NHAN SU", columns: [36, 80, 110, 120, 70, 90, 110, 90, 120, 110, 110, 110, 100, 150, 120, 160, 110, 120, 220].map(function (x) { return { width: x }; }), rows: rows2, freezePane: { rowSplit: 1, colSplit: 5 } },
            { title: "KHOI LUONG", columns: [36, 260, 160, 70, 100, 110, 100, 200].map(function (x) { return { width: x }; }), rows: rows3 },
            sheetDanhMuc(D)];
    }

    /* ---------- BM2: Giờ · KL theo ngày (mẫu Cà Mau) ---------- */
    function bm2(D) {
        var nc = 3 + D.ngay.length * 2 + 3, rows = tieuDe("BẢNG CHẤM CÔNG GIỜ · KHỐI LƯỢNG — " + tenDa(D).toUpperCase(), nc, ((D.mau.DuAn || {}).MaDuAn || "") + " · " + kyChu(D.tu, D.den));
        var dn = dauNgay(D, 2);
        rows.push({ cells: [c_("STT", $.extend({ rowSpan: 3 }, DAU)), c_("HỌ VÀ TÊN", $.extend({ rowSpan: 3 }, DAU)), c_("Mã công việc", $.extend({ rowSpan: 3 }, DAU))].concat(dn.h1, [c_("Tổng giờ", $.extend({ rowSpan: 3 }, DAU)), c_("Tổng khối lượng", $.extend({ rowSpan: 3 }, DAU)), c_("Thành tiền (đ)", $.extend({ rowSpan: 3 }, DAU))]), height: 22 });
        rows.push({ cells: dn.h2 });
        var h3 = []; D.ngay.forEach(function (s) { var x = ngayTu(s).getDay() === 0 ? { background: "#fde2e2" } : {}; h3.push(c_("Giờ", $.extend({}, DAU, x)), c_("KL", $.extend({}, DAU, x))); });
        rows.push({ cells: h3 });
        var tc = { g: 0, kl: 0, tt: 0, ng: {} };
        D.nguoi.forEach(function (n, i) {
            var t = tongNguoi(D, n), cvs = D.dsCv.filter(function (c) { return t.cv[lo(c.CongViecId)]; }), coOt = t.ot || t.klot, soDong = cvs.length + 1 + (coOt ? 1 : 0);
            cvs.forEach(function (c, j) {
                var k = lo(c.CongViecId), z = t.cv[k], r = j === 0 ? [c_(i + 1, { rowSpan: soDong, textAlign: "center", verticalAlign: "top" }), c_(n.HoTen, { rowSpan: soDong, bold: true, verticalAlign: "top", wrap: true })] : [];
                r.push(c_(nhanCv(c), { wrap: true }));
                D.ngay.forEach(function (s) { var a = (t.ng[s] || { cv: {} }).cv[k], cn = ngayTu(s).getDay() === 0 ? { background: CN_NEN } : {}; r.push(so(a && a.g, cn), so(a && a.kl, cn)); });
                r.push(so(z.g), so(z.kl), tien(z.tt)); rows.push({ cells: r });
            });
            var rt = cvs.length ? [] : [c_(i + 1, { rowSpan: soDong, textAlign: "center" }), c_(n.HoTen, { rowSpan: soDong, bold: true })];
            rt.push(c_("Tổng", { bold: true, background: TONG_NEN }));
            D.ngay.forEach(function (s) { var a = t.ng[s]; rt.push(so(a && a.g, { bold: true, background: TONG_NEN }), so(a && a.kl, { bold: true, background: TONG_NEN })); if (a) { tc.ng[s] = tc.ng[s] || { g: 0, kl: 0 }; tc.ng[s].g += a.g + a.ot; tc.ng[s].kl += a.kl + a.klot; } });
            rt.push(so(t.g, { bold: true, background: TONG_NEN }), so(t.kl, { bold: true, background: TONG_NEN }), tien(t.tt, { bold: true, background: TONG_NEN })); rows.push({ cells: rt });
            if (coOt) {
                var ro = [c_("OT", { bold: true, color: "#b45309" })];
                D.ngay.forEach(function (s) { var a = t.ng[s]; ro.push(so(a && a.ot, { color: "#b45309" }), so(a && a.klot, { color: "#b45309" })); });
                ro.push(so(t.ot, { color: "#b45309", bold: true }), so(t.klot, { color: "#b45309", bold: true }), c_("")); rows.push({ cells: ro });
            }
            tc.g += t.g + t.ot; tc.kl += t.kl + t.klot; tc.tt += t.tt;
        });
        var rs = [c_("", { background: "#dbe5f1" }), c_("TỔNG CỘNG (" + D.nguoi.length + " người)", { bold: true, background: "#dbe5f1", colSpan: 2 })];
        D.ngay.forEach(function (s) { var a = tc.ng[s]; rs.push(so(a && a.g, { bold: true, background: "#dbe5f1" }), so(a && a.kl, { bold: true, background: "#dbe5f1" })); });
        rs.push(so(tc.g, { bold: true, background: "#dbe5f1" }), so(tc.kl, { bold: true, background: "#dbe5f1" }), tien(tc.tt, { bold: true, background: "#dbe5f1" }));
        rows.push({ cells: rs });
        rows.push(ghiChuCuoi(nc, "Mỗi người một khối: dòng theo công việc đã làm, «Tổng» = giờ / khối lượng thường, «OT» = làm thêm. Tổng cộng cuối bảng gồm cả OT. KL theo đơn vị của từng công việc (sheet Danh mục công việc)."));
        var cols = [{ width: 36 }, { width: 170 }, { width: 170 }]; D.ngay.forEach(function () { cols.push({ width: 40 }, { width: 52 }); }); cols.push({ width: 64 }, { width: 80 }, { width: 100 });
        return [{ title: "Cham cong Gio-KL", columns: cols, rows: rows, freezePane: { rowSplit: 5, colSplit: 3 } }, sheetDanhMuc(D)];
    }

    /* ---------- BM3: công việc từng ngày, 4 cột/ngày (mẫu ĐHDN) ---------- */
    function bm3(D) {
        var nc = 2 + D.ngay.length * 4 + 3, rows = tieuDe("BẢNG CHẤM CÔNG THEO CÔNG VIỆC — " + tenDa(D).toUpperCase(), nc, ((D.mau.DuAn || {}).MaDuAn || "") + " · " + kyChu(D.tu, D.den));
        var dn = dauNgay(D, 4);
        rows.push({ cells: [c_("Họ và tên", $.extend({ rowSpan: 3 }, DAU)), c_("CV", $.extend({ rowSpan: 3 }, DAU))].concat(dn.h1, [c_("Tổng giờ CC", $.extend({ rowSpan: 3 }, DAU)), c_("Tổng giờ OT", $.extend({ rowSpan: 3 }, DAU)), c_("Thành tiền (đ)", $.extend({ rowSpan: 3 }, DAU))]), height: 22 });
        rows.push({ cells: dn.h2 });
        var h3 = []; D.ngay.forEach(function (s) { var x = ngayTu(s).getDay() === 0 ? { background: "#fde2e2" } : {}; ["T.gian", "Loại", "Nội dung", "K.lượng"].forEach(function (t) { h3.push(c_(t, $.extend({}, DAU, x))); }); });
        rows.push({ cells: h3 });
        var tc = { g: 0, ot: 0, tt: 0 };
        D.nguoi.forEach(function (n) {
            var t = tongNguoi(D, n), dong = [];
            D.dsCv.forEach(function (c) { var k = lo(c.CongViecId), z = t.cv[k]; if (!z) return; if (z.g || z.kl || !z.ot) dong.push({ c: c, k: k, ot: false }); if (z.ot || z.klot) dong.push({ c: c, k: k, ot: true }); });
            var soDong = dong.length + 2, stt = 0;
            dong.forEach(function (dd, j) {
                var r = j === 0 ? [c_(n.HoTen, { rowSpan: soDong, bold: true, verticalAlign: "top", wrap: true })] : [];
                r.push(c_("CV" + (++stt), { textAlign: "center", color: dd.ot ? "#b45309" : undefined }));
                D.ngay.forEach(function (s) {
                    var a = (t.ng[s] || { cv: {} }).cv[dd.k], cn = ngayTu(s).getDay() === 0 ? { background: CN_NEN } : {}, g = a ? (dd.ot ? a.ot : a.g) : 0, kl = a ? (dd.ot ? a.klot : a.kl) : 0, co = g || kl;
                    r.push(so(g, cn), c_(co ? (dd.ot ? "CC.OT" : "CC") : "", $.extend({ textAlign: "center" }, cn)), c_(co ? (a.nd || dd.c.TenGoi || "") : "", $.extend({ wrap: true }, cn)), so(kl, cn));
                });
                var z = t.cv[dd.k]; r.push(so(dd.ot ? 0 : z.g), so(dd.ot ? z.ot : 0), dd.ot ? c_("") : tien(z.tt)); rows.push({ cells: r });
            });
            [["CC", false], ["OT", true]].forEach(function (p, j) {
                var r = dong.length || j ? [] : [c_(n.HoTen, { rowSpan: soDong, bold: true })];
                r.push(c_(p[0], { bold: true, textAlign: "center", background: TONG_NEN }));
                D.ngay.forEach(function (s) { var a = t.ng[s], g = a ? (p[1] ? a.ot : a.g) : 0, kl = a ? (p[1] ? a.klot : a.kl) : 0; r.push(so(g, { bold: true, background: TONG_NEN }), c_("", { background: TONG_NEN }), c_("", { background: TONG_NEN }), so(kl, { bold: true, background: TONG_NEN })); });
                r.push(so(p[1] ? 0 : t.g, { bold: true, background: TONG_NEN }), so(p[1] ? t.ot : 0, { bold: true, background: TONG_NEN }), p[1] ? c_("", { background: TONG_NEN }) : tien(t.tt, { bold: true, background: TONG_NEN }));
                rows.push({ cells: r });
            });
            tc.g += t.g; tc.ot += t.ot; tc.tt += t.tt;
        });
        var rs = [c_("TỔNG CỘNG (" + D.nguoi.length + " người)", { bold: true, background: "#dbe5f1", colSpan: 2 + D.ngay.length * 4 })];
        rs.push(so(tc.g, { bold: true, background: "#dbe5f1" }), so(tc.ot, { bold: true, background: "#dbe5f1" }), tien(tc.tt, { bold: true, background: "#dbe5f1" }));
        rows.push({ cells: rs });
        rows.push(ghiChuCuoi(nc, "CV1, CV2… = các công việc người đó làm trong kỳ (dòng chữ cam = làm thêm OT, Loại CC.OT). Dòng CC / OT = tổng giờ và khối lượng trong ngày."));
        var cols = [{ width: 170 }, { width: 44 }]; D.ngay.forEach(function () { cols.push({ width: 44 }, { width: 50 }, { width: 150 }, { width: 58 }); }); cols.push({ width: 70 }, { width: 70 }, { width: 100 });
        return [{ title: "Cham cong theo CV", columns: cols, rows: rows, freezePane: { rowSplit: 5, colSplit: 2 } }, sheetDanhMuc(D)];
    }

    /* ---------- BM4: bảng lương dự án + chi phí nhân công (mẫu BM12 HNV) ---------- */
    function bm4(D) {
        var nc = 13, rows = tieuDe("BẢNG LƯƠNG DỰ ÁN: " + tenDa(D).toUpperCase(), nc, ((D.mau.DuAn || {}).MaDuAn || "") + " · " + kyChu(D.tu, D.den));
        rows.push({ cells: [c_("STT", $.extend({ rowSpan: 2 }, DAU)), c_("Họ tên", $.extend({ rowSpan: 2 }, DAU)), c_("Mã nhân sự", $.extend({ rowSpan: 2 }, DAU)), c_("Nhóm / vai trò", $.extend({ rowSpan: 2 }, DAU)),
            c_("Giờ thường", $.extend({ colSpan: 2 }, DAU)), c_("Thêm giờ (OT)", $.extend({ colSpan: 2 }, DAU)), c_("Lương dự án (đ)", $.extend({ rowSpan: 2 }, DAU)),
            c_("Phát sinh tăng", $.extend({ rowSpan: 2 }, DAU)), c_("Phát sinh giảm", $.extend({ rowSpan: 2 }, DAU)), c_("Tổng cộng (đ)", $.extend({ rowSpan: 2 }, DAU)), c_("Ký nhận", $.extend({ rowSpan: 2 }, DAU))], height: 26 });
        rows.push({ cells: [c_("Giờ", DAU), c_("Số NC", DAU), c_("Giờ", DAU), c_("Số NC", DAU)] });
        var r0 = rows.length + 1, tc = { g: 0, ot: 0, tt: 0 };
        D.nguoi.forEach(function (n, i) {
            var t = tongNguoi(D, n), rr = rows.length + 1;
            rows.push({ cells: [c_(i + 1, { textAlign: "center" }), c_(n.HoTen, { wrap: true }), c_(n.MaNhanSu || ""), c_([n.TenTo, n.VaiTro || n.Khoi].filter(Boolean).join(" · ") || "thời vụ"),
                so(t.g), so(t.g / 8), so(t.ot), so(t.ot / 8), tien(t.tt), c_("", { format: "#,##0" }), c_("", { format: "#,##0" }),
                c_(Math.round(t.tt), { formula: "I" + rr + "+J" + rr + "-K" + rr, format: "#,##0", textAlign: "right", bold: true }), c_("")] });
            tc.g += t.g; tc.ot += t.ot; tc.tt += t.tt;
        });
        var r1 = rows.length, rt = rows.length + 1, T = { bold: true, background: TONG_NEN };
        var sum = function (col, v, x) { return c_(v, $.extend({ formula: r1 >= r0 ? "SUM(" + col + r0 + ":" + col + r1 + ")" : undefined, format: x || "#,##0.##", textAlign: "right" }, T)); };
        rows.push({ cells: [c_("", T), c_("Tổng cộng (" + D.nguoi.length + " người)", T), c_("", T), c_("", T), sum("E", r2(tc.g)), sum("F", r2(tc.g / 8)), sum("G", r2(tc.ot)), sum("H", r2(tc.ot / 8)),
            sum("I", Math.round(tc.tt), "#,##0"), sum("J", 0, "#,##0"), sum("K", 0, "#,##0"), sum("L", Math.round(tc.tt), "#,##0"), c_("", T)] });
        rows.push(ghiChuCuoi(nc, "Số NC = giờ ÷ 8. Lương dự án = thành tiền chấm công dự án (mức công từng người × công việc). Phát sinh tăng / giảm nhập tay — cột Tổng cộng tự tính."));
        var sh1 = { title: "Bang luong", columns: [36, 200, 120, 140, 64, 60, 64, 60, 110, 90, 90, 120, 110].map(function (x) { return { width: x }; }), rows: rows, freezePane: { rowSplit: 4, colSplit: 2 } };
        /* CP NC chi tiet — người × công việc: SLG · TG(h) */
        var nc2 = 3 + D.dsCv.length * 2 + 2, rows2 = tieuDe("CHI PHÍ NHÂN CÔNG CHI TIẾT THEO CÔNG VIỆC", nc2, tenDa(D) + " · " + kyChu(D.tu, D.den));
        var a1 = [c_("STT", $.extend({ rowSpan: 3 }, DAU)), c_("Họ tên", $.extend({ rowSpan: 3 }, DAU)), c_("Tổng TG (h)", $.extend({ rowSpan: 3 }, DAU))], a2 = [], a3 = [];
        D.dsCv.forEach(function (c) { a1.push(c_(nhanCv(c), $.extend({ colSpan: 2 }, DAU))); a2.push(c_("Định mức/8h: " + (c.DinhMuc ? r2(c.DinhMuc).toLocaleString("vi-VN") + (c.DonVi ? " " + c.DonVi : "") : "—"), $.extend({ colSpan: 2 }, DAU, { bold: false, fontSize: 9 }))); a3.push(c_("SLG", DAU), c_("TG (h)", DAU)); });
        a1.push(c_("Thành tiền (đ)", $.extend({ rowSpan: 3 }, DAU)), c_("Ghi chú", $.extend({ rowSpan: 3 }, DAU)));
        rows2.push({ cells: a1, height: 34 }); rows2.push({ cells: a2 }); rows2.push({ cells: a3 });
        var tcv = {}, tTg = 0;
        D.nguoi.forEach(function (n, i) {
            var t = tongNguoi(D, n), r = [c_(i + 1, { textAlign: "center" }), c_(n.HoTen, { wrap: true }), so(t.g + t.ot, { bold: true })];
            D.dsCv.forEach(function (c) { var k = lo(c.CongViecId), z = t.cv[k]; r.push(so(z && z.kl + z.klot), so(z && z.g + z.ot)); if (z) { tcv[k] = tcv[k] || { kl: 0, g: 0 }; tcv[k].kl += z.kl + z.klot; tcv[k].g += z.g + z.ot; } });
            r.push(tien(t.tt), c_(t.ot ? "Có " + r2(t.ot).toLocaleString("vi-VN") + " giờ OT" : "")); rows2.push({ cells: r }); tTg += t.g + t.ot;
        });
        var rs = [c_("", T), c_("Tổng sản lượng / giờ", T), so(tTg, T)];
        D.dsCv.forEach(function (c) { var z = tcv[lo(c.CongViecId)]; rs.push(so(z && z.kl, T), so(z && z.g, T)); });
        rs.push(tien(tc.tt, T), c_("", T)); rows2.push({ cells: rs });
        var cols2 = [{ width: 36 }, { width: 190 }, { width: 70 }]; D.dsCv.forEach(function () { cols2.push({ width: 72 }, { width: 56 }); }); cols2.push({ width: 110 }, { width: 140 });
        return [sh1, { title: "CP NC chi tiet", columns: cols2, rows: rows2, freezePane: { rowSplit: 5, colSplit: 2 } }, sheetDanhMuc(D)];
    }
    var LAM = { BM1: bm1, BM2: bm2, BM3: bm3, BM4: bm4 };

    /* ---------- tải về ---------- */
    function b64(wb) { var u = wb.toDataURL(); return u.slice(u.indexOf(",") + 1); }
    function taiVe(tep, gop, tenZip) {
        if (gop && tep.length > 1 && w.JSZip) {
            var z = new JSZip(); tep.forEach(function (t) { z.file(t.ten, b64(t.wb), { base64: true }); });
            var xong = function (s) { kendo.saveAs({ dataURI: "data:application/zip;base64," + s, fileName: tenZip }); };
            if (z.generateAsync) return z.generateAsync({ type: "base64" }).then(xong);
            xong(z.generate({ type: "base64" })); return;
        }
        tep.forEach(function (t, i) { setTimeout(function () { kendo.saveAs({ dataURI: t.wb.toDataURL(), fileName: t.ten }); }, i * 700); });
    }
    function xuat(o) {
        var tu = o.tuNgay, den = o.denNgay;
        if (!o.duAnId) return $.Deferred().reject("Chọn dự án trước.").promise();
        if (!w.kendo || !kendo.ooxml) return $.Deferred().reject("Chưa nạp bộ xuất Excel.").promise();
        if (!tu || !den || den < tu) return $.Deferred().reject("Kỳ xuất không hợp lệ.").promise();
        if ((ngayTu(den) - ngayTu(tu)) / 864e5 > 30) return $.Deferred().reject("Mỗi lần xuất tối đa 31 ngày (một tháng).").promise();
        var chon = (o.chon || []).filter(function (m) { return LAM[m]; }); if (!chon.length) return $.Deferred().reject("Chọn ít nhất một mẫu.").promise();
        var thang = { tu: tu.slice(0, 7) + "-01", den: iso(new Date(+tu.slice(0, 4), +tu.slice(5, 7), 0)) };
        var canThang = chon.indexOf("BM1") >= 0 && (thang.tu !== tu || thang.den !== den);
        return $.when(api("ds", { DuAnId: o.duAnId, TuNgay: tu, DenNgay: den }), api("mau", { DuAnId: o.duAnId, TuNgay: tu, DenNgay: den }),
                      canThang ? api("ds", { DuAnId: o.duAnId, TuNgay: thang.tu, DenNgay: thang.den }) : null, canThang ? api("mau", { DuAnId: o.duAnId, TuNgay: thang.tu, DenNgay: thang.den }) : null)
            .then(function (ds, mau, dsT, mauT) {
                var ma = String(((mau && mau.DuAn) || {}).MaDuAn || "DuAn").replace(/[^\w.-]+/g, "_"), tep = [], kem = !!o.kemTrong;
                chon.forEach(function (m) {
                    var bm1Thang = m === "BM1" && canThang, D = bm1Thang ? chuanBi(dsT, mauT, thang.tu, thang.den, kem) : chuanBi(ds, mau, tu, den, kem);
                    var info = MAU.filter(function (x) { return x.ma === m; })[0];
                    tep.push({ ten: "BMChamCong_" + m + "_" + ma + "_" + kyTep(D.tu, D.den) + ".xlsx", wb: new kendo.ooxml.Workbook({ creator: "SmartBee", sheets: LAM[m](D) }), so: D.nguoi.length, info: info });
                });
                return $.when(taiVe(tep, o.gop, "BMChamCong_" + ma + "_" + kyTep(tu, den) + ".zip")).then(function () { return tep; });
            });
    }

    /* ---------- cửa sổ chọn mẫu ---------- */
    var cssXong = false;
    function css() {
        if (cssXong) return; cssXong = true;
        var s = document.createElement("style"); s.id = "sbbm-css";
        s.textContent =
            ".sbbm-nen{position:fixed;inset:0;background:rgba(15,23,42,.45);z-index:10060;display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".sbbm-hop{background:var(--bg-card,#fff);color:var(--text-color,#333);border-radius:var(--sb-bo-khung,10px);width:min(640px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
            ".sbbm-hop .dau{display:flex;align-items:center;gap:8px;padding:10px 14px;border-bottom:1px solid var(--border-color,#e3e6ef)}.sbbm-hop .dau h4{flex:1;margin:0;font-size:15px;font-weight:700}" +
            ".sbbm-hop .dau .x{border:0;background:none;min-width:41px;min-height:41px;font-size:18px;color:var(--text-muted,#6b7280);cursor:pointer}" +
            ".sbbm-hop .than{overflow:auto;flex:1 1 auto;min-height:0;padding:12px 14px;display:flex;flex-direction:column;gap:12px}" +
            ".sbbm-ky{display:grid;grid-template-columns:1fr 1fr;gap:8px}.sbbm-ky label{display:flex;flex-direction:column;gap:4px;font-size:12px;color:var(--text-muted,#6b7280);margin:0}" +
            ".sbbm-ky input{min-height:41px}.sbbm-nhanh{display:flex;gap:8px;flex-wrap:wrap}.sbbm-nhanh button{min-height:36px}" +
            ".sbbm-mau{display:flex;flex-direction:column;gap:8px}.sbbm-m{display:flex;gap:10px;align-items:flex-start;padding:10px 12px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);cursor:pointer;margin:0}" +
            ".sbbm-m.on{border-color:var(--primary-color,#1769aa);background:color-mix(in srgb,var(--primary-color,#1769aa) 6%,var(--bg-card,#fff))}" +
            ".sbbm-m input{width:20px;height:20px;margin-top:2px;flex:0 0 auto}.sbbm-m b{display:block;font-size:13px}.sbbm-m small{display:block;color:var(--text-muted,#6b7280);font-size:12px}" +
            ".sbbm-m code{font-size:11px;color:var(--primary-color,#1769aa);background:none;padding:0}" +
            ".sbbm-tuy{display:flex;flex-direction:column;gap:6px;font-size:13px}.sbbm-tuy label{display:flex;gap:8px;align-items:center;margin:0;min-height:32px}.sbbm-tuy input{width:18px;height:18px}" +
            ".sbbm-chan{display:flex;gap:8px;justify-content:flex-end;padding:10px 14px;border-top:1px solid var(--border-color,#e3e6ef)}.sbbm-chan .btn{min-height:41px;min-width:max-content}" +
            ".sbbm-tb{font-size:12px;color:var(--text-muted,#6b7280)}" +
            "@media (max-width:767.98px){.sbbm-nen{padding:0}.sbbm-hop{width:100%;height:100%;max-height:none;border-radius:0}.sbbm-chan .btn{flex:1 1 0}}";
        document.head.appendChild(s);
    }
    function mo(o) {
        o = o || {};
        if (!o.duAnId) { bao(false, "Chọn dự án trước."); return; }
        css();
        var hn = new Date(), tu = o.tuNgay || iso(new Date(hn.getFullYear(), hn.getMonth(), 1)), den = o.denNgay || iso(new Date(ngayTu(tu).getFullYear(), ngayTu(tu).getMonth() + 1, 0));
        var chon = o.chon && o.chon.length ? o.chon : MAU.map(function (m) { return m.ma; });
        var nen = document.createElement("div"); nen.className = "sbbm-nen";
        nen.innerHTML = "<div class='sbbm-hop' role='dialog' aria-modal='true' aria-label='Xuất Excel theo mẫu'>" +
            "<div class='dau'><i class='fas fa-file-excel text-success' aria-hidden='true'></i><h4>Xuất chấm công theo mẫu" + (o.tenDuAn ? " · " + esc(o.tenDuAn) : "") + "</h4><button type='button' class='x' data-x aria-label='Đóng'>✕</button></div>" +
            "<div class='than'>" +
            "<div class='sbbm-ky'><label>Từ ngày<input type='date' class='form-control' data-tu value='" + tu + "'></label><label>Đến ngày<input type='date' class='form-control' data-den value='" + den + "'></label></div>" +
            "<div class='sbbm-nhanh'><button type='button' class='btn btn-light border btn-sm' data-th='0'>Tháng này</button><button type='button' class='btn btn-light border btn-sm' data-th='-1'>Tháng trước</button><span class='sbbm-tb'>Tối đa 31 ngày. Mẫu BM1 luôn xuất trọn tháng của «Từ ngày».</span></div>" +
            "<div class='sbbm-mau'>" + MAU.map(function (m) {
                var on = chon.indexOf(m.ma) >= 0;
                return "<label class='sbbm-m" + (on ? " on" : "") + "'><input type='checkbox' data-m='" + m.ma + "'" + (on ? " checked" : "") + "><span><b>" + m.ma + " · " + esc(m.ten) + "</b><small>Theo " + esc(m.goc) + "</small><code>BMChamCong_" + m.ma + "_…xlsx</code></span></label>";
            }).join("") + "</div>" +
            "<div class='sbbm-tuy'><label><input type='checkbox' data-kem> Kèm người chưa có công trong kỳ</label><label><input type='checkbox' data-gop> Gộp các tệp thành một tệp .zip</label></div>" +
            "</div><div class='sbbm-chan'><button type='button' class='btn btn-light border' data-x>Đóng</button><button type='button' class='btn btn-success' data-xuat><i class='fas fa-download mr-1' aria-hidden='true'></i><span>Xuất</span></button></div></div>";
        document.body.appendChild(nen);
        var $n = $(nen);
        function phim(e) {   // bắt Esc ở pha capture: chỉ đóng cửa sổ này, không lan sang popup bên dưới (Nhập nhanh…)
            if (e.key !== "Escape" || !document.body.contains(nen)) return;
            if ($(".k-animation-container:visible .k-calendar").length) return;
            e.preventDefault(); e.stopPropagation(); if (e.stopImmediatePropagation) e.stopImmediatePropagation(); dong();
        }
        function dong() { w.removeEventListener("keydown", phim, true); nen.remove(); }
        $n.on("click", "[data-x]", dong);
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        w.addEventListener("keydown", phim, true);
        $n.on("change", "[data-m]", function () { $(this).closest(".sbbm-m").toggleClass("on", this.checked); });
        function datKy(a, b) {
            [["[data-tu]", a], ["[data-den]", b]].forEach(function (p) {
                var el = $n.find(p[0]), k = el.data("kendoDatePicker"); el.val(p[1]); if (k) k.value(ngayTu(p[1])); el.trigger("change");
            });
        }
        $n.on("click", "[data-th]", function () { var g = ngayTu(($n.find("[data-tu]").val() || tu)), lui = +this.getAttribute("data-th"); var d0 = lui ? new Date(g.getFullYear(), g.getMonth() - 1, 1) : new Date(hn.getFullYear(), hn.getMonth(), 1); datKy(iso(d0), iso(new Date(d0.getFullYear(), d0.getMonth() + 1, 0))); });
        $n.on("click", "[data-xuat]", function () {
            var $b = $(this).prop("disabled", true), $c = $b.find("span").text("Đang xuất…");
            var ch = $n.find("[data-m]:checked").map(function () { return this.getAttribute("data-m"); }).get();
            xuat({ duAnId: o.duAnId, tuNgay: $n.find("[data-tu]").val(), denNgay: $n.find("[data-den]").val(), chon: ch, kemTrong: $n.find("[data-kem]").prop("checked"), gop: $n.find("[data-gop]").prop("checked") })
                .then(function (tep) { bao(true, "Đã xuất " + tep.length + " tệp: " + tep.map(function (t) { return t.ten; }).join(", ")); dong(); }, function (m) { bao(false, m); })
                .always(function () { $b.prop("disabled", false); $c.text("Xuất"); });
        });
        if (w.SBNgayVi) try { SBNgayVi.quet(nen); } catch (e) { }   // ô ngày tiếng Việt (bộ chung cũng tự quét phần tử mới)
        setTimeout(function () { var b = nen.querySelector("[data-xuat]"); if (b) b.focus(); }, 50);
    }
    w.SBBmChamCong = { mo: mo, xuat: xuat, mau: MAU };
})(window, jQuery);
