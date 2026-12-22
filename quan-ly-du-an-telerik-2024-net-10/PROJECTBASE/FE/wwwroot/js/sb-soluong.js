/* 01/12/2026 — SỔ LƯƠNG kiểu Excel (/KeToan/SoLuong): mỗi SHEET là bảng giống hệt sheet trong file lương công ty
   ("Lương HNV T8/T9/T10.2026": NS 3341 · BHXH · PC THEM GIO · CTV · tong NS theo phong · TONG CP · ThongKeGioCong · THONGKE OT · PHIEU-IN),
   số liệu là TRUY VẤN lương của tháng đang chọn (mọi tháng):
     /Luong/TncnApi/bl-tonghop  (sp_HR_BANGLUONG_TongHop — bảng lương gộp theo người)   · /Luong/TncnApi/bl-chiphi (chi phí theo phòng)
     /Luong/ThongKeSoGioCong_Read (giờ công) · /ThongKeViec/GetListSoGioCongOTCaNhan (OT) · /LuongKhoan/GetList (CTV khoán)
   Nút Kỳ / Lọc / In / Xuất Excel ở thanh ngoài; thanh sheet ở đáy như Excel (Ctrl+PageUp / PageDown). */
(function ($, w) {
    "use strict";
    var $r = $("#soLuong"); if (!$r.length) return;
    /* [01/12] ĐƠN VỊ: tên ở đầu các sheet = tên đơn vị đang chọn (DM_DONVI.TenGoi); lọc nhân sự theo THONGTINNHANSU.DonViId */
    var DV = { ds: [], ns: [], chon: "" };
    function cty() { var d = DV.ds.filter(function (x) { return String(x.Id).toLowerCase() === String(DV.chon).toLowerCase(); })[0]; return d ? String(d.TenGoi || "").toUpperCase() : DV.ds.length ? "TẤT CẢ ĐƠN VỊ" : ""; }
    function locDV(rows) {
        if (!DV.chon || !rows || !rows.length) return rows; var dv = String(DV.chon).toLowerCase(), id = {}, ma = {}, ten = {}, us = {};
        DV.ns.forEach(function (n) { if (String(n.DonViId || "").toLowerCase() !== dv) return; id[String(n.Id).toLowerCase()] = 1; if (n.TaiKhoanId) id[String(n.TaiKhoanId).toLowerCase()] = 1; if (n.MaNhanSu) ma[String(n.MaNhanSu).toLowerCase()] = 1; if (n.UserName) us[String(n.UserName).toLowerCase()] = 1; ten[bo(n.HoTen)] = 1; });
        return rows.filter(function (x) {
            var i = g(x, "NhanSuId"), m = g(x, "MaNhanSu"), u = g(x, "UserName"), t = g(x, "HoTen") || g(x, "HoTenNhanSu");
            if (!i && !m && !u && !t) return true;
            return (i && id[String(i).toLowerCase()]) || (u && us[String(u).toLowerCase()]) || (m && ma[String(m).toLowerCase()]) || (t && ten[bo(t)]);
        });
    }
    /* [01/12] ĐỢT LÀM VIỆC (nghỉ → làm lại → nghỉ, HR_NHANSU_DOTLAMVIEC, mỗi đợt gắn CÔNG TY): tại tháng đang xem người nào KHÔNG còn làm thì ẩn;
       lọc đơn vị xét công ty CỦA ĐỢT giao tháng (chuyển O2 ↔ HINOVA đúng theo thời điểm);
       người đã làm trong tháng nhưng nay đã nghỉ vẫn hiện, kèm nhãn «đã nghỉ». Người chưa có đợt (hồ sơ cũ) → giữ nguyên. */
    var DOT = null;
    function locLam(rows) {
        if (!rows || !rows.length) return rows; if (!(DV.ns || []).length) return locDV(rows);
        if (!DOT) { DOT = {}; DV.ns.forEach(function (n) { if (!n.Dot) return; var d = String(n.Dot).split(";").map(function (p) { var a = p.split("|"); return [a[0], a[1] || "9999-12-31", String(a[2] || n.DonViId || "").toLowerCase()]; });
            d.traHo = String(n.TraHo || "").split(";").filter(Boolean).map(function (p) { var a = p.split("|"); return [+a[0], a[1] ? +a[1] : 999999, String(a[2] || "").toLowerCase()]; }); d.cty = n.TenDonVi || "";
            [n.Id, n.TaiKhoanId, n.MaNhanSu, n.UserName].forEach(function (v) { if (v) DOT["#" + String(v).toLowerCase()] = d; }); DOT["@" + bo(n.HoTen)] = d; }); }
        var k = ky(), mm = ("0" + k.thang).slice(-2), dau = k.nam + "-" + mm + "-01", cuoi = k.nam + "-" + mm + "-" + ("0" + new Date(k.nam, k.thang, 0).getDate()).slice(-2);
        return rows.filter(function (x) {
            var keys = [g(x, "NhanSuId"), g(x, "MaNhanSu"), g(x, "UserName")].filter(Boolean).map(function (v) { return "#" + String(v).toLowerCase(); }), t = g(x, "HoTen") || g(x, "HoTenNhanSu");
            if (t) keys.push("@" + bo(t));
            var d = null; for (var i = 0; i < keys.length && !d; i++) d = DOT[keys[i]];
            if (!d) return !DV.chon || locDV([x]).length > 0;   // chưa có đợt → lọc công ty theo hồ sơ
            var dv = String(DV.chon || "").toLowerCase(), ym = k.nam * 100 + k.thang;
            x._traHo = null;
            if (!d.some(function (p) { return p[0] <= cuoi && p[1] >= dau; })) return false;   // không làm trong tháng
            // còn làm trong tháng VÀ (không lọc công ty, hoặc đợt giao tháng thuộc công ty đang lọc)
            if (d.some(function (p) { return p[0] <= cuoi && p[1] >= dau && (!dv || !p[2] || p[2] === dv); })) return true;   // đợt chưa rõ công ty → không loại
            // [01/12] đơn vị khác nhưng đơn vị đang lọc chi trả tháng này (HR_LUONG_DONVI_CHITRA) → vẫn hiện, gắn nhãn
            if ((d.traHo || []).some(function (t) { return t[0] <= ym && t[1] >= ym && t[2] === dv; })) { x._traHo = d.cty || "đơn vị khác"; return true; }
            return false;
        });
    }
    function bo(t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/\s+/g, " ").trim(); }
    var THEO_NGUOI = ["bl", "cp", "ctv", "gc", "ot", "xl", "qttl", "qt"];
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var so = function (v) { var n = Number(v); return isFinite(n) ? n : 0; };
    var n0 = function (v) { var n = so(v); return n ? Math.round(n).toLocaleString("vi-VN") : ""; };
    var n0b0 = function (v) { var n = Math.round(so(v)); return n ? n.toLocaleString("vi-VN") : "0"; };
    var n1 = function (v) { var n = so(v); return n ? (Math.round(n * 100) / 100).toLocaleString("vi-VN") : ""; };
    var pt = function (v) { return v ? (Math.round(so(v) * 1000) / 10).toLocaleString("vi-VN") + "%" : ""; };
    function cot(i) { var s = ""; i++; while (i > 0) { var m = (i - 1) % 26; s = String.fromCharCode(65 + m) + s; i = Math.floor((i - 1) / 26); } return s; }
    var KY_GHI = null;   // [02/12] kỳ tạm (tính tổng tháng trước để so sánh) — chỉ trong lúc nạp nền
    function ky() { if (KY_GHI) return { thang: KY_GHI.thang, nam: KY_GHI.nam }; return { thang: +$("#slThang").val(), nam: +$("#slNam").val() }; }
    function tncn(op) { var k = ky(); return $.ajax({ url: "/Luong/TncnApi/" + op, type: "POST", contentType: "application/json", dataType: "json", data: JSON.stringify({ Nam: k.nam, Thang: k.thang }), global: false }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu."); }); }
    function luoi(url, them) { var k = ky(); return $.ajax({ url: url, type: "POST", dataType: "json", global: false, data: $.extend({ page: 1, pageSize: 5000, Nam: k.nam, Thang: k.thang }, them || {}) }).then(function (r) { if (r && r.Errors) return $.Deferred().reject(typeof r.Errors === "string" ? r.Errors : "Lỗi đọc dữ liệu"); return (r && (r.Data || r.data)) || []; }); }

    // ---------- nguồn dùng chung theo kỳ (đọc 1 lần / kỳ) ----------
    var kho = {}, QT_CV = [], DUKIEN = {};
    /* [01/12] BẢNG LƯƠNG DỰ KIẾN (tháng chưa lưu bảng lương — hiện tại / tương lai): lấy roster sp_HR_BangLuong_GetListPaging (ngày công dự kiến = J5,
       Lương CB theo Quá trình thâm niên, cơm / xăng theo chế độ người) quy về định dạng sp_HR_BANGLUONG_TongHop — chỉ đọc, KHÔNG ghi. Nút «Lưu bảng lương tháng» mới phát sinh thật. */
    function duKienBL() {
        return $.when(luoi("/Luong/GetListPaging"), nguon("qt"), nguon("min")).then(function (ro, qt, mn) {
            var rows = Array.isArray(ro) ? ro : ((ro && (ro.Data || ro.data)) || []), k = ky(), cuoi = k.nam + "-" + ("0" + k.thang).slice(-2) + "-" + ("0" + new Date(k.nam, k.thang, 0).getDate()).slice(-2);
            var lmK = lminTai(mn), L = lmK ? so(g(lmK, "MucLuongCoSo")) : 0, gdM = {};
            (qt || []).forEach(function (z) { if (z.TuNgay <= cuoi && (!z.DenNgay || z.DenNgay >= cuoi)) { var id = String(z.NhanSuId).toLowerCase(); if (!gdM[id] || gdM[id].TuNgay < z.TuNgay) gdM[id] = z; } });
            return rows.filter(function (r) { return so(g(r, "ThanhTien")) || so(g(r, "ThucLinh")); }).map(function (r) {
                var id = String(g(r, "NhanSuId") || "").toLowerCase(), G = so(g(r, "SoNgayCongThucTe")) || so(g(r, "NgayLamViec")), J5 = so(g(r, "SoNgayCongChuan")) || 22, gd = gdM[id] || {};
                var pc = so(g(r, "PC")), x = Math.min(pc, Math.round(G * so(gd.TyLeXang) * L / (J5 || 22))), F = so(g(r, "TruBaoHiem")), H = so(g(r, "LuongTinhLuong"));
                return { NhanSuId: g(r, "NhanSuId"), HoTen: g(r, "HoTen"), MaNhanSu: g(r, "MaNhanSu"), ChucVu: g(r, "TenChucVu"), PhongBan: "", LuongCoBan: so(g(r, "ThanhTien")), SoCong: G, SoCongChuan: J5,
                         LcbThucLanh: H - F, PcAnTrua: so(g(r, "PCComTrua")), PcXangXe: x, TienOtBangLuong: 0, ThuongKhac: pc - x, TamUngDuAn: 0, TongCong: so(g(r, "TongThuNhap")),
                         Bhxh: F, Bhyt: 0, Bhtn: 0, ThueTncn: 0, TamUng: 0, KhauTruKhac: 0, ThucLanh: so(g(r, "ThucLinh")), DuyetLuong: 0, _duKien: 1 };
            });
        }, function () { return []; });
    }   // QT_CV: danh mục chức vụ hệ thống (DM_CHUCVU) cho ô «Chức vụ» sheet Quá trình thâm niên
    function nguon(ma) {
        var k = ky(), khoa = ma + ":" + k.nam + "-" + k.thang + (ma === "gc" ? ":" + DV.chon : "");
        if (kho[khoa]) return kho[khoa];
        var p = ma === "bl" ? tncn("bl-tonghop").then(function (d) { var ds = (d && d.Dong) || []; DUKIEN[k.nam + "-" + k.thang] = !ds.length; return ds.length ? ds : duKienBL(); })   // [01/12] chưa lưu → bảng lương DỰ KIẾN
            : ma === "cp" ? tncn("bl-chiphi").then(function (d) { return (d && d.Dong) || []; })
            // [01/12] lương khoán ĐÃ LƯU (một nguồn với bảng lương; có loại tại tháng) — không dùng danh sách màn Lương khoán (tính lại theo công)
            : ma === "bd" ? goi("bd-thang", {}).then(function (d) { return (d && d.Dong) || []; })
            : ma === "nsl" ? goi("ns-luong-ds", { HanhDong: "DS", Nam: k.nam, Thang: k.thang }).then(function (d) { NSL.loai = (d && d.Loai) || []; NSL.daChi = !!(d && d.DaChiTra); return (d && d.Dong) || []; })   // [02/12] sheet Nhân sự
            : ma === "tlbhgd" ? napTLBH(true).then(function () { return TLBH.gd || []; })   // [02/12] giai đoạn tỷ lệ BH
            : ma === "nk" ? goi("nk-luong", { Nam: k.nam, Thang: NK.caNam ? null : k.thang }).then(function (d) { NK.th = (d && d.TongHop) || []; NK.tong = (d && d.Tong) || 0; return (d && d.Dong) || []; })   // [02/12] nhật ký thay đổi chung   // [01/12] biến động nhân sự + sửa dữ liệu đầu vào trong kỳ
            : ma === "ctv" ? goi("lk-ds", {}).then(function (d) { return (d && d.Dong) || []; })
            : ma === "tv" ? goi("tv-ds", { HanhDong: "DS", CaNam: TVL.caNam ? 1 : 0 }).then(function (d) { TV = d || {}; var l = (d && d.Dong) || []; l._tv = TV; return l; })   // [02/12] chi trả thời vụ
            // [01/12] giờ công + làm thêm giờ = đúng hàm hệ thống sp_ThongKe_SoGioCongNhanVien (đầu–cuối tháng, @iDonViId đơn vị đang lọc), áp số đã sửa
            : ma === "gc" ? goi("gc-tk", DV.chon ? { DonViId: DV.chon } : {}).then(function (d) { return (d && d.Dong) || []; })
            // [01/12] lần đổi thang bảng lương + dấu các ô bảng lương tháng đã tự đổi theo thang (HR_TBL_LANDOI*)
            : ma === "tbl-gd" ? goi("tbl-gd", { HanhDong: "DS" }).then(function (d) { GD_DS = (d && d.GiaiDoan) || []; return d || {}; }, function () { return $.Deferred().resolve({}); })   // [01/12] giai đoạn thang
            : ma === "ls-tbl" ? goi("tbl-ls", {}).then(function (d) { return d || {}; }, function () { return $.Deferred().resolve({}); })
            : /^tbl/.test(ma) ? $.ajax({ url: "/Luong/GetSalaryScaleSheet", type: "POST", contentType: "application/json", dataType: "json", global: false,
                    data: JSON.stringify({ NgayApDung: k.nam + "-" + ("0" + k.thang).slice(-2) + "-01" }) })
                .then(function (r) { var d = g(r, "Data") || {}; return g(d, "Rows") || []; })
            : ma === "qt" ? goi("qt-thamnien", {}).then(function (d) { QT_CV = (d && d.ChucVu) || []; return (d && d.Dong) || []; })   // [01/12] bảng chung Quá trình thâm niên
            : ma === "xl" ? goi("xl-thangbac", {}).then(function (d) { return (d && d.Dong) || []; })
            : ma === "min" ? luoi("/MucLuongCoSo/GetListPaging")
            // [03/12] CẤU HÌNH LƯƠNG THÁNG (chuyển từ màn PayrollConfig): lương cơ sở, LTTV, ngày công chuẩn, tỷ lệ BH, hệ số OT — cả năm đang xem
            : ma === "chl" ? luoi("/PayrollConfig/GetListPaging", { Thang: "" })
            // [06/12] LƯƠNG → CHI PHÍ DỰ ÁN: số tính lại theo dự án + số đang ghi nhận (CT) và trạng thái 12 tháng (DS) — sp_HR_LUONG_ChiPhiDuAn
            : ma === "cpda" ? goi("cpda-ds", { HanhDong: "CT" }).then(function (d) { CPDA.ct = d || {}; return (d && d.DuAn) || []; })
            : ma === "cpdads" ? goi("cpda-ds", { HanhDong: "DS" }).then(function (d) { CPDA.ds = d || {}; return (d && d.Dong) || []; })
            : ma === "qttl" ? $.ajax({ url: "/Luong/GetReportQTTL", type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify({ PageIndex: 1, RowPerPage: 5000, Nam: k.nam, Thang: k.thang }) })
                .then(function (r) { if (g(r, "Error")) return $.Deferred().reject(g(r, "Message") || "Lỗi đọc quá trình lương"); return g(r, "Data") || []; })
            // [01/12] OT toàn công ty = nguồn trang «Chi tiết giờ làm thêm» (sp_ThongKe_DanhSachOT_ChiTiet); dòng OT đã sửa (có lịch sử) dùng số đã sửa
            : ma === "ot" ? luoi("/ThongKeCongViecOT/GetList", { TuNgay: k.nam + "-" + ("0" + k.thang).slice(-2) + "-01", DenNgay: k.nam + "-" + ("0" + k.thang).slice(-2) + "-" + new Date(k.nam, k.thang, 0).getDate() })
                .then(function (ds) {
                    var ids = ds.map(function (x) { return g(x, "Id"); }).filter(Boolean); if (!ids.length) return ds;
                    return goi("gc-dc-ct", { Ids: ids }).then(function (d) { var m = {}; ((d && d.Dong) || []).forEach(function (o) { m[String(o.ChiTietId).toLowerCase()] = o; });
                        ds.forEach(function (x) { var o = m[String(g(x, "Id")).toLowerCase()]; if (o) { x._gocOT = x.SoGioCong; x.SoGioCong = +o.GiaTriMoi; x._suaOT = o; } }); return ds; }, function () { return ds; });
                })
            : $.Deferred().resolve([]).promise();
        kho[khoa] = p; p.fail(function () { delete kho[khoa]; }); return p;
    }
    // đọc thuộc tính không phân biệt hoa/thường đầu (JSON có thể camelCase)
    function g(x, k) { if (!x) return undefined; if (x[k] !== undefined) return x[k]; var c = k.charAt(0).toLowerCase() + k.slice(1); return x[c]; }
    function ngayVN(v) { var d = v ? kendo.parseDate(v) : null; return d ? kendo.toString(d, "dd/MM/yyyy") : ""; }
    // Thang bảng lương: gộp dòng (VTVL × bậc) thành bảng VTVL × Bậc 1…n, mỗi VTVL 2 dòng: Hệ số / Mức lương
    function thangLuong(rows) {
        var m = {}, thu = [], maxBac = 0;
        (rows || []).forEach(function (r) {
            var id = g(r, "VTVLId") || g(r, "MaVTVL"); if (!m[id]) { m[id] = { STT: g(r, "STT"), MaVTVL: g(r, "MaVTVL"), TenVTVL: g(r, "TenVTVL"), ChucVu: g(r, "DanhSachChucVu"), Muc: g(r, "MucLuongCoSo"), NgayAD: g(r, "TuNgay"), B1: g(r, "Bac1"), Tang: g(r, "MucTangMoiBac"), SoBac: g(r, "SoBacLuong"), hs: [], ml: [] }; thu.push(id); }
            var b = so(g(r, "ThuTuBac")); if (b) { m[id].hs[b - 1] = g(r, "HeSoLuong"); m[id].ml[b - 1] = g(r, "MucLuong"); maxBac = Math.max(maxBac, b); }
        });
        thu.sort(function (a, b) { return so(m[a].STT) - so(m[b].STT); });
        var out = []; thu.forEach(function (id, i) { var x = m[id]; out.push({ kh: id + "|HS", VTVLId: id, B1: x.B1, Tang: x.Tang, SoBac: x.SoBac, stt: i + 1, ma: x.MaVTVL, ten: x.TenVTVL, cv: x.ChucVu, loai: "Hệ số", v: x.hs, muc: x.Muc, tang: x.Tang }, { kh: id + "|ML", VTVLId: id, stt: "", ma: "", ten: "", cv: "", loai: "Mức lương", v: x.ml, muc: x.Muc }); });
        out.maxBac = maxBac || 9; return out;
    }
    /* [01/12] Phần đầu sheet theo mẫu «THANG BẢNG LƯƠNG TỪ 1.1.26»: I. Mức lương tối thiểu (lấy từ sheet Mức lương cơ sở — HR_DM_MUCLUONG_COSO
       hiệu lực tại kỳ đang xem) · II. Chế độ trả lương · III. Hệ thống thang lương. Trả về các dòng [html, lớp]. */
    /* QUY ƯỚC TIÊU ĐỀ (01/12, thống nhất cho mọi tháng): dòng 1 = tên đơn vị; dòng 2 = «<TÊN BẢNG> THÁNG MM/YYYY» theo kỳ đang xem
       (tháng 2 chữ số); bảng thống kê theo ngày = «… TỪ NGÀY dd/MM/yyyy ĐẾN NGÀY dd/MM/yyyy». Tên sheet Excel = mã cố định (s.ma), không kèm tháng. */
    /* [01/12] nhân sự HIỆN ĐÃ NGHỈ: xem tháng cũ vẫn thấy họ, gắn nhãn «đã nghỉ dd/MM/yyyy» cạnh tên để dễ nhớ (nguồn ns-donvi: DaNghi, NgayNghi) */
    var NGHI = null;
    function nghiCua(x) {
        if (!NGHI) { NGHI = {}; (DV.ns || []).forEach(function (n) { if (!n.DaNghi) return; var o = { ngay: n.NgayNghi };
            [n.Id, n.MaNhanSu].forEach(function (v) { if (v) NGHI["#" + String(v).toLowerCase()] = o; }); NGHI["@" + bo(n.HoTen)] = o; }); }
        var ma = x.NhanSuId || x.MaNhanSu; return (ma && NGHI["#" + String(ma).toLowerCase()]) || (x.HoTen ? NGHI["@" + bo(x.HoTen)] : null) || null;
    }
    function nhanTraHo(x) { return x && x._traHo ? " <span class='sx-traho' title='Nhân sự thuộc " + E(x._traHo) + " — tháng này do đơn vị đang xem chi trả'>đơn vị khác · " + E(x._traHo) + "</span>" : ""; }
    function nhanNghi(x) { if (x && x.LoaiNS != null && [1, 2, 3, 4, 8, 9].indexOf(x.LoaiNS) < 0) return " <span class='sx-nghi sx-ngoai' title='Đối tượng không thuộc trả lương (ngoài bảng lương) — khoản chi là chuyển gộp / tạm ứng, không phải tiền lương'>ngoài bảng lương</span>"; var o = nghiCua(x); if (!o) return ""; var d = o.ngay ? ngayVN(o.ngay) : ""; return " <span class='sx-nghi' title='Nhân sự này hiện đã nghỉ việc" + (d ? " từ " + d : "") + "'>đã nghỉ" + (d ? " " + d : "") + "</span>"; }
    function tuDen(k) { var mm = ("0" + k.thang).slice(-2); return "TỪ NGÀY 01/" + mm + "/" + k.nam + " ĐẾN NGÀY " + new Date(k.nam, k.thang, 0).getDate() + "/" + mm + "/" + k.nam; }
    function lminTai(rows) {
        var k = ky(), cuoi = new Date(k.nam, k.thang, 0);
        return (rows || []).filter(function (m) { var tu = kendo.parseDate(g(m, "TuNgay")), den = g(m, "DenNgay") ? kendo.parseDate(g(m, "DenNgay")) : null; return tu && tu <= cuoi && (!den || den >= cuoi); })
            .sort(function (a, b) { return kendo.parseDate(g(b, "TuNgay")) - kendo.parseDate(g(a, "TuNgay")); })[0] || null;
    }
    function mauDauThang(dong, k) {
        var m = dong.lmin, tu = m ? kendo.parseDate(g(m, "TuNgay")) : null, den = m && g(m, "DenNgay") ? kendo.parseDate(g(m, "DenNgay")) : null;
        var muc = m ? (+g(m, "MucLuongCoSo")).toLocaleString("vi-VN") : "—", nam = tu ? tu.getFullYear() : k.nam;
        var thut = "<span class='sx-thut'></span>";
        return [
            ["I. MỨC LƯƠNG TỐI THIỂU:", "sx-muc"],
            [thut + "Mức lương tối thiểu được áp dụng theo mức lương tối thiểu vùng do Chính phủ quy định tại thời điểm trả lương. Trường hợp Chính phủ điều chỉnh mức lương tối thiểu vùng, Công ty được quyền điều chỉnh thang lương, bảng lương tương ứng"],
            [thut + "Mức lương theo thang lương, bảng lương là căn cứ để xác định mức lương trong hợp đồng lao động và làm cơ sở tham gia các chế độ bảo hiểm bắt buộc theo quy định của pháp luật"],
            [thut + "Mức lương tối thiểu tiếp tục áp dụng <b>từ ngày " + (tu ? kendo.toString(tu, "d/M/yyyy") : "—") + (m && g(m, "CanCuPhapLy") ? " Theo " + E(g(m, "CanCuPhapLy")) : "") + "</b>"],
            [thut + "- Mức lương tối thiểu hiện tại áp dụng năm " + nam + ": <span class='sx-lmin'>Từ ngày: <b class='do'>" + (tu ? kendo.toString(tu, "d/M/yy") : "—") + "</b> là <b class='do'>" + muc + "</b> VNĐ</span>"],
            [thut + "<span class='sx-lmin sx-lmin--den'>Đến ngày: <b>" + (den ? kendo.toString(den, "dd/MM/yy") : "31/12/" + String(nam).slice(-2)) + "</b> Có thể thay đổi theo quy định của Nhà nước ban hành mới</span>"],
            ["II. CHẾ ĐỘ TRẢ LƯƠNG:", "sx-muc"],
            [thut + "Mức lương 01 tháng = Hệ số lương x Mức lương tối thiểu"],
            [thut + "Nâng bậc lương: Người lao động được xem xét nâng 01 bậc lương định kỳ 24-36 tháng/lần hoặc trước thời hạn đối với trường hợp có thành tích xuất sắc. Việc nâng bậc lương căn cứ vào kết quả đánh giá KPI, năng lực chuyên môn, ý thức chấp hành nội quy lao động và tình hình hoạt động của Công ty"],
            [thut + "Bậc lương xét cho hệ Cao đẳng thấp hơn hệ Đại học 1 bậc, hệ trên Đại học tăng 1 bậc"],
            ["III. HỆ THỐNG THANG LƯƠNG CƠ BẢN NHƯ SAU:", "sx-muc"]
        ];
    }
    function sheetThang(k, ten, src, ngay) {
        return { k: k, ma: "THANG BANG LUONG", ten: ten, nhomTab: "Thang lương", nguon: [src, "min", "ls-tbl", "tbl-gd"], ghi: "tbl", dauTbl: dauTblThang, truoc: veGiaiDoan, tieuDe: function () { return "HỆ THỐNG THANG BẢNG LƯƠNG"; },
            dong: function (d) { TBLLS = d["ls-tbl"] || {}; var o = thangLuong(d[src]); o.lmin = lminTai(d.min); return o; },
            mauDau: mauDauThang,
            cauTruc: function (dong) {
                var n = dong.maxBac || 9, bac = []; for (var i = 1; i <= n; i++) bac.push(["Bậc " + i]);
                var laHs = function (x) { return x.loai === "Hệ số"; };
                var cot = [{ v: "stt", k: "stt" }, { v: "ma", k: "chu" }, { v: "ten", k: "chu" }, { v: "cv", k: "chu", truong: "ChucVu" }, { v: "loai", k: "chu" }, { v: function (x) { return x.loai === "Hệ số" ? x.tang : ""; }, k: "pt", truong: "Tang", nhap: laHs, tbl: "Tang" }];
                for (var j = 0; j < n; j++) (function (j) { cot.push({ v: function (x) { return x.v[j]; }, k: "hs", truong: j === 0 ? "B1" : null, nhap: j === 0 ? laHs : null, tbl: j === 0 ? "B1" : "bac" }); })(j);
                return { dau: [[["STT", 1, 2], ["Mã vị trí", 1, 2], ["Vị trí việc làm", 1, 2], ["Chức danh áp dụng", 1, 2], ["Chỉ tiêu", 1, 2], ["% tăng từ bậc 2", 1, 2], ["Bậc lương", n, 1]], bac], cot: cot };
            } };
    }
    /* [01/12] tách sheet như file lương: loại nhân viên TẠI THÁNG (sp_HR_BANGLUONG_TongHop.LoaiTaiKy) — 1,2,4 chính thức (NS 3341) · 3,8 CTV · 9 thời vụ */
    function nvChinhThuc(d) { var c = laCtv(d.ctv); return d.bl.filter(function (x) { return x.LoaiTaiKy != null ? [1, 2, 4].indexOf(+x.LoaiTaiKy) >= 0 : !c(x); }); }
    function loaiKhoan(d) {   // loại tại tháng cho dòng lương khoán: lấy từ bảng lương tháng (theo người), thiếu thì loại ghi trên dòng khoán
        var m = {}; (d.bl || []).forEach(function (x) { if (x.LoaiTaiKy == null) return; if (x.NhanSuId) m["#" + String(x.NhanSuId).toLowerCase()] = +x.LoaiTaiKy; m["@" + bo(x.HoTen)] = +x.LoaiTaiKy; });
        return function (x) { var id = g(x, "NhanSuId"); return (id && m["#" + String(id).toLowerCase()]) || m["@" + bo(g(x, "HoTen"))] || +g(x, "LoaiNhanVienId") || 3; };
    }
    /* [01/12] thứ tự như file lương = THONGTINNHANSU.ThuTu (danh sách nhân sự của công ty), rồi họ tên */
    function coThuTu(x) { return sapXep.tt ? sapXep.tt(x) < 1e9 : false; }
    function sapXep(rows) {
        var m = {}; (DV.ns || []).forEach(function (n) { if (n.ThuTu == null) return; m["#" + String(n.Id).toLowerCase()] = +n.ThuTu; if (n.MaNhanSu) m["%" + String(n.MaNhanSu).toLowerCase()] = +n.ThuTu; m["@" + bo(n.HoTen)] = +n.ThuTu; });
        var tt = function (x) { var id = g(x, "NhanSuId"), ma = g(x, "MaNhanSu"), v = (id && m["#" + String(id).toLowerCase()]); if (v == null && ma) v = m["%" + String(ma).toLowerCase()]; if (v == null) v = m["@" + bo(g(x, "HoTen"))]; return v == null ? 1e9 : v; };
        sapXep.tt = tt;
        return rows.slice().sort(function (a, b) { return tt(a) - tt(b) || String(g(a, "HoTen") || "").localeCompare(String(g(b, "HoTen") || ""), "vi"); });
    }
    function nhomCtv(x) { var p = String(g(x, "TenPhongBan") || ""); return /kỹ thuật/i.test(p) ? { o: 1, t: "CTV DEV:" } : /triển khai|chỉnh lý|số hóa/i.test(p) ? { o: 2, t: "CTV TK:" } : /hành chính|nhân sự|dự án/i.test(p) ? { o: 3, t: "CTV HC:" } : { o: 4, t: "CTV khác:" }; }
    function coTien(x) { return so(g(x, "ThanhTien")) || so(g(x, "NgayNghiTangThem")) || so(g(x, "TongThucLanh")); }
    // [01/12] danh sách người của 2 sheet lương trong tháng (Lương chính thức + Lương CTV) — lọc Thống kê giờ công / làm thêm giờ
    function dsHaiSheet(d) {   // thứ tự: Lương chính thức rồi Lương CTV (như file)
        var out = [], co = {}, them = function (x, la) { var k2 = bo(g(x, "HoTen")); if (!k2 || co[k2]) return; co[k2] = 1; out.push({ NhanSuId: g(x, "NhanSuId"), HoTen: g(x, "HoTen"), MaNhanSu: g(x, "MaNhanSu"), TenPhongBan: g(x, "TenPhongBan") || g(x, "PhongBan"), _sheet: la }); };
        sapXep(nvChinhThuc(d)).forEach(function (x) { them(x, "NV"); });
        try { SHEET_K.ctv.dong(d).forEach(function (x) { them(x, "CTV"); }); } catch (e) { }
        return out;
    }
    function nguoiHaiSheet(d) {
        var m = {}, them = function (x) { var id = g(x, "NhanSuId"); if (id) m["#" + String(id).toLowerCase()] = 1; if (g(x, "HoTen")) m["@" + bo(g(x, "HoTen"))] = 1; };
        nvChinhThuc(d).forEach(them);
        try { SHEET_K.ctv.dong(d).forEach(them); } catch (e) { }
        return function (x) { var id = g(x, "NhanSuId"); return !!((id && m["#" + String(id).toLowerCase()]) || m["@" + bo(g(x, "HoTen"))]); };
    }
    function laCtv(ctv) { var m = {}; (ctv || []).forEach(function (x) { m[String(x.HoTen || "").trim().toLowerCase()] = 1; }); return function (x) { return !!m[String(x.HoTen || "").trim().toLowerCase()]; }; }

    /* ---------- định nghĩa SHEET: tiêu đề + đầu cột nhiều tầng (gộp ô như file) + cột dữ liệu ----------
       dau: mảng hàng; mỗi ô [chữ, gộpCột, gộpHàng] · cot: [{t: tiêu đề(để xuất), v: hàm(dòng,i), k: "so"|"chu"|"pt", tong: true}] */
    var SHEET = [
        { k: "ns3341", ma: "NS 3341", ten: "Lương chính thức (NS 3341)", tieuDe: function (t) { return "BẢNG THANH TOÁN TIỀN LƯƠNG VÀ PHỤ CẤP THÁNG " + t; }, nguon: ["bl", "ctv", "ls-tbl", "gc", "qt"],
          dong: function (d) { TBLLS = d["ls-tbl"] || {}; napGio(d.gc); napQT(d.qt); napJ5(d.bl); return sapXep(nvChinhThuc(d)); }, dauTbl: dauTblBL, locNhanh: nsHien, truoc: veNSLoc,
          dau: [[["STT", 1, 2], ["Nhân sự", 3, 1], ["Lương cơ bản", 4, 1], ["Phụ cấp", 4, 1], ["Tổng lương và phụ cấp thực lĩnh", 1, 2], ["Tạm ứng dự án", 1, 2], ["Thực nhận", 1, 2], ["Tạm ứng lương", 1, 2], ["Thanh toán", 1, 2], ["Ghi chú", 1, 2]],
                [["Họ và tên"], ["Mã nhân sự"], ["Vị trí việc làm"], ["Mức lương"], ["Trừ bảo hiểm NLĐ (10,5%)"], ["Ngày công"], ["Lương thực lĩnh"], ["Cơm trưa"], ["Xăng xe"], ["Thêm giờ / Mừng sinh nhật"], ["Tổng phụ cấp"]]],
          // [01/12] CÔNG THỨC SỐNG như file (NS 3341_T7): sửa ô nhập (E, G, K, N, P) → các ô công thức và các sheet liên kết tự tính lại; dòng đã duyệt giữ số đã lưu
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: "HoTen", k: "chu" }, { v: "MaNhanSu", k: "chu" }, { v: "ChucVu", k: "chu", chonCV: 1 },
                // [02/12] E LIÊN KẾT Quá trình thâm niên (Lương CB giai đoạn) ↔ Thang bảng lương (chức vụ / VTVL · bậc × Lmin) — KHÔNG sửa tay: đổi qua ô «Vị trí việc làm» / sheet Quá trình thâm niên;
                //         tháng đã chi trả / dòng đã duyệt: giữ số thực chi, khác liên kết thì đánh dấu
                { v: "LuongCoBan", tong: 1, tbl: "E", ma: "E", boQuaDc: 1, suaQT: 1, ct: "E = «Lương CB (E)» Quá trình thâm niên (giai đoạn hiệu lực cuối tháng) ↔ Thang bảng lương — sửa ô E = ghi dòng Quá trình thâm niên từ đầu tháng (lịch sử, phục hồi); tháng đã chi không sửa",
                  f: function (x) { return khoaLuu(x) || daChiKhoa() ? so(x.LuongCoBan) : eTuQT(x); }, goc: function (x) { return so(x.LuongCoBan); } },
                // [02/12] F LIÊN KẾT sheet «Trích nộp bảo hiểm» (cột Cộng — Người lao động 10,5%), KHÔNG cho sửa; tháng đã chi trả / dòng đã duyệt: giữ số thực chi, sai thì đánh dấu
                { v: function (x) { return so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn); }, ma: "F", tong: 1, khongSua: 1, ct: "F = 'Trích nộp bảo hiểm'!Cộng NLĐ = D × 10,5% (D = E; nghỉ không lương ≥ 14 ngày → 0)", tbl: "F",
                  f: function (x) { return khoaLuu(x) || daChiKhoa() ? so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn) : Math.round(oGT("bhxh", x, "NLD")); }, goc: function (x) { return so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn); } },
                { v: "SoCong", k: "n1", ma: "G" },
                { v: "LcbThucLanh", ma: "H", tong: 1, khongSua: 1, ct: "H = E ÷ J5 × G − F", tbl: "H", f: function (x) { if (khoaLuu(x)) return so(x.LcbThucLanh); var j5 = so(x.SoCongChuan); return Math.round(j5 > 0 ? ns(x, "E") / j5 * ns(x, "G") : ns(x, "E")) - ns(x, "F"); }, goc: function (x) { return so(x.LcbThucLanh); } },
                { v: "PcAnTrua", ma: "I", tong: 1, ct: "I = G × mức cơm / ngày", f: function (x) { return theoCong(x, so(x.PcAnTrua)); }, goc: function (x) { return so(x.PcAnTrua); } },
                { v: "PcXangXe", ma: "J", tong: 1, ct: "J = G × mức xăng / ngày (% chế độ × LTTV ÷ J5)", f: function (x) { return theoCong(x, so(x.PcXangXe)); }, goc: function (x) { return so(x.PcXangXe); } },
                { v: function (x) { return so(x.TienOtBangLuong) + so(x.ThuongKhac); }, ma: "K", tong: 1, sua: 1, ctSua: "K = khoản khác (thưởng, mừng SN…) + tiền làm thêm giờ ('PC THEM GIO'!TỔNG)", f: function (x) { return kSong(x); }, goc: function (x) { return so(x.TienOtBangLuong) + so(x.ThuongKhac); } },
                { v: function (x) { return so(x.PcAnTrua) + so(x.PcXangXe) + so(x.TienOtBangLuong) + so(x.ThuongKhac); }, ma: "L", tong: 1, khongSua: 1, ct: "L = I + J + K", f: function (x) { return ns(x, "I") + ns(x, "J") + ns(x, "K"); } },
                { v: function (x) { return so(x.LcbThucLanh) + so(x.PcAnTrua) + so(x.PcXangXe) + so(x.TienOtBangLuong) + so(x.ThuongKhac); }, ma: "M", tong: 1, khongSua: 1, ct: "M = H + L", tbl: "M", f: function (x) { return ns(x, "H") + ns(x, "L"); } },
                // [02/12] N = tạm ứng dự án (TỔNG mọi dự án, số đã chi trên bảng lương — không tách theo dự án). Tháng chưa chi: mặc định = 3 tháng đã chi gần nhất
                //         nếu bằng nhau; khác / thiếu → trống (gợi ý tháng gần nhất) để người làm lương tự nhập (sửa ô = lưu vết, phục hồi theo lần)
                { v: "TamUngDuAn", ma: "N", tong: 1, ct: "N = tạm ứng dự án (tổng mọi dự án). Tháng chưa chi: mặc định theo 3 tháng đã chi gần nhất nếu bằng nhau; khác → trống, gợi ý tháng gần nhất, nhập tay",
                  f: function (x) { return khoaLuu(x) || daChiKhoa() ? so(x.TamUngDuAn) : nTU(x); }, goc: function (x) { return so(x.TamUngDuAn); } },
                { v: function (x) { return so(x.LcbThucLanh) + so(x.PcAnTrua) + so(x.PcXangXe) + so(x.TienOtBangLuong) + so(x.ThuongKhac) + so(x.TamUngDuAn); }, ma: "O", tong: 1, khongSua: 1, ct: "O = M + N", tbl: "M", f: function (x) { return ns(x, "M") + ns(x, "N"); } },
                { v: "TamUng", ma: "P", tong: 1 },
                { v: "ThucLanh", ma: "Q", tong: 1, khongSua: 1, ct: "Q = O − P (− thuế TNCN − khấu trừ khác nếu có)", tbl: "Q", f: function (x) { return khoaLuu(x) ? so(x.ThucLanh) : ns(x, "O") - ns(x, "P") - so(x.ThueTncn) - so(x.KhauTruKhac); }, goc: function (x) { return so(x.ThucLanh); } },
                { v: function (x) { return x.GhiChu || ""; }, k: "chu", btCot: 1 }] },
        // [02/12] danh sách + lương đóng BH = đúng sheet «Lương chính thức» (người có F > 0): đổi Mức lương (E) bên đó → bảng trích tự tính lại → F (liên kết ngược) theo
        { k: "bhxh", ma: "BHXH", ten: "Trích nộp bảo hiểm", tieuDe: function (t) { return "BẢNG KÊ TRÍCH NỘP CÁC KHOẢN THEO LƯƠNG THÁNG " + t; }, nguon: ["bl", "ctv", "ls-tbl", "gc", "qt"],
          dong: function (d) { return SHEET_K.ns3341.dong(d).filter(function (x) { return !x._nhom && (daChiKhoa() || khoaLuu(x) ? so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn) > 0 : (!khongDongBH(x) || giuBH(x)) && ns(x, "E") > 0); }); },
          dau: [[["STT", 1, 3], ["Họ và tên", 1, 3], ["Mã nhân sự", 1, 3], ["Lương đóng bảo hiểm", 1, 3], ["BHXH (25,5%)", 2, 1], ["BHYT (4,5%)", 2, 1], ["BHTN (2%)", 2, 1], ["Cộng", 2, 1], ["Tổng nộp", 1, 2], ["Ghi chú", 1, 3]],
                [["Người lao động"], ["Đơn vị đóng"], ["Người lao động"], ["Đơn vị đóng"], ["Người lao động"], ["Đơn vị đóng"], ["Người lao động"], ["Đơn vị đóng"]],
                [["tỷ lệ NLĐ"], ["tỷ lệ ĐV"], ["tỷ lệ NLĐ"], ["tỷ lệ ĐV"], ["tỷ lệ NLĐ"], ["tỷ lệ ĐV"], ["NLĐ"], ["ĐV"], ["tổng"]]],
          khoaHet: "Bảng trích nộp tính từ lương đóng bảo hiểm (E sheet lương chính thức) × tỷ lệ — sửa E ở sheet lương chính thức",
          // [01/12] như file: D = 'NS 3341'!E; các cột = D × tỷ lệ
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: "HoTen", k: "chu" }, { v: "MaNhanSu", k: "chu" }, { v: "LuongCoBan", ma: "D", tong: 1, ct: "D = 'Lương chính thức'!E (nghỉ không lương ≥ 14 ngày → 0; tháng đã chi = số thực chi)", f: function (x) { return daChiKhoa() || khoaLuu(x) ? (so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn) > 0 ? so(x.LuongCoBan) : 0) : khongDongBH(x) && !giuBH(x) ? 0 : ns(x, "E"); } },
                { v: function (x) { return oGT("bhxh", x, "D") * tl().xN; }, tong: 1, ct: "D × tỷ lệ BHXH NLĐ (giai đoạn)" }, { v: function (x) { return oGT("bhxh", x, "D") * tl().xD; }, tong: 1, ct: "D × tỷ lệ BHXH đơn vị" },
                { v: function (x) { return oGT("bhxh", x, "D") * tl().yN; }, tong: 1, ct: "D × tỷ lệ BHYT NLĐ" }, { v: function (x) { return oGT("bhxh", x, "D") * tl().yD; }, tong: 1, ct: "D × tỷ lệ BHYT đơn vị" },
                { v: function (x) { return oGT("bhxh", x, "D") * tl().tN; }, tong: 1, ct: "D × tỷ lệ BHTN NLĐ" }, { v: function (x) { return oGT("bhxh", x, "D") * tl().tD; }, tong: 1, ct: "D × tỷ lệ BHTN đơn vị" },
                { v: function (x) { return daChiKhoa() || khoaLuu(x) ? so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn) : Math.round(oGT("bhxh", x, "D") * tl().nld); }, ma: "NLD", tong: 1, ct: "D × tổng tỷ lệ NLĐ → 'Lương chính thức'!F" }, { v: function (x) { return oGT("bhxh", x, "D") * tl().dv; }, tong: 1, ct: "D × tổng tỷ lệ đơn vị" },
                { v: function (x) { return oGT("bhxh", x, "D") * tl().tong; }, tong: 1, soThang: 1, ct: "D × tổng tỷ lệ" }, { v: function () { return ""; }, k: "chu" }] },
        /* [01/12] Phụ cấp thêm giờ = sheet «PC THEM GIO» của file lương: số giờ lấy từ Thống kê giờ công (OT ngày thường → hệ số 1,5;
           OT cuối tuần → hệ số 2), lương giờ = lương CB (CTV: min(mức khoán, mức lương tối thiểu)) ÷ 22 ngày ÷ 8 giờ (chuẩn cố định như file, kể cả tháng 21 ngày công).
           Dòng: nhân viên chính thức + CTV có giờ làm thêm. Cột «Bảng lương (K)» để đối chiếu với khoản thêm giờ đang trả. */
        { k: "themgio", ma: "PC THEM GIO", ten: "Phụ cấp thêm giờ", tieuDe: function (t) { return "BẢNG THANH TOÁN TIỀN PHỤ CẤP LÀM THÊM GIỜ THÁNG " + t; }, nguon: ["bl", "ctv", "gc", "min"],
          dong: function (d) {
              var gio = {}; (d.gc || []).forEach(function (x) { gio[bo(x.HoTen)] = { t: so(x.SoGioOT), c: so(x.SoGioCongOTWeekend) }; });
              var out = [], co = {}, lm = lminTai(d.min), L = lm ? so(g(lm, "MucLuongCoSo")) : 0;
              napGio(d.gc); napJ5(d.bl);
              var them = function (ten, ma, luong, k, la, goc) { var h = gio[bo(ten)] || { t: 0, c: 0 }, lg = luong / 22 / 8;
                  co[bo(ten)] = 1; out.push({ HoTen: ten, MaNhanSu: ma, LuongCoBan: luong, LuongGio: lg, G15: h.t, G2: h.c, T15: h.t * lg * 1.5, T2: h.c * lg * 2, Tong: h.t * lg * 1.5 + h.c * lg * 2, K: k, LaCtv: la, _bl: la ? null : goc, _ctv: la ? goc : null }); };
              var c = (function (nv) { var m = {}; nv.forEach(function (x) { m[bo(x.HoTen)] = 1; }); return function (x) { return !m[bo(x.HoTen)]; }; })(nvChinhThuc(d));   // CTV = không thuộc chính thức tại tháng
              d.bl.forEach(function (x) { if (!c(x) && so(x.LuongCoBan) > 0 && !co[bo(x.HoTen)]) them(x.HoTen, x.MaNhanSu, so(x.LuongCoBan), so(x.TienOtBangLuong) + so(x.ThuongKhac), 0, x); });
              (d.ctv || []).forEach(function (x) { var h = gio[bo(g(x, "HoTen"))]; if (h && (h.t || h.c) && !co[bo(g(x, "HoTen"))]) them(g(x, "HoTen"), g(x, "MaNhanSu"), L ? Math.min(so(g(x, "MucTienCongKhoan")), L) : so(g(x, "MucTienCongKhoan")), null, 1, x); });   // CTV: lương làm thêm tính trên min(mức khoán, mức lương tối thiểu)
              return out;
          },
          dau: [[["STT", 1, 2], ["Họ và tên", 1, 2], ["Lương CB / tháng", 1, 2], ["Mức lương giờ", 1, 2], ["Số giờ", 3, 1], ["Thành tiền", 3, 1], ["TỔNG", 1, 2], ["Bảng lương (K)", 1, 2], ["Ghi chú", 1, 2]],
                [["Hệ số 1,5"], ["Hệ số 2"], ["Hệ số 3"], ["HS 1,5"], ["HS 2"], ["HS 3"]]],
          // [01/12] như file: C = 'NS 3341'!E · D = C ÷ 22 ÷ 8 · thành tiền = giờ × D × hệ số · TỔNG → 'NS 3341'!K và CTV (tăng thêm)
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: "HoTen", k: "chu" }, { v: "LuongCoBan", ma: "C", tong: 1, ct: "C = 'Lương chính thức'!E (CTV: min(mức khoán, mức lương tối thiểu))", f: function (x) { return x._bl ? ns(x._bl, "E") : so(x.LuongCoBan); } },
                { v: "LuongGio", ma: "D", ct: "D = C ÷ 22 ÷ 8 (như file / thực chi)", f: function (x) { return oGT("themgio", x, "C") / 22 / 8; } },
                { v: "G15", k: "n1", tong: 1, ma: "G15" }, { v: "G2", k: "n1", tong: 1, ma: "G2" }, { v: function () { return 0; }, k: "n1" },
                { v: "T15", tong: 1, ct: "Thành tiền HS 1,5 = giờ × D × 1,5", f: function (x) { return oGT("themgio", x, "G15") * oGT("themgio", x, "D") * 1.5; } },
                { v: "T2", tong: 1, ct: "Thành tiền HS 2 = giờ × D × 2", f: function (x) { return oGT("themgio", x, "G2") * oGT("themgio", x, "D") * 2; } },
                { v: function () { return 0; }, tong: 1 }, { v: "Tong", ma: "T", tong: 1, soThang: 1, ct: "TỔNG = HS 1,5 + HS 2 + HS 3", f: function (x) { return Math.round((oGT("themgio", x, "G15") * 1.5 + oGT("themgio", x, "G2") * 2) * oGT("themgio", x, "D")); } },
                { v: function (x) { return x._bl ? ns(x._bl, "K") : ""; }, tong: 1, ct: "= 'Lương chính thức'!K (khoản khác + TỔNG thêm giờ)" },
                { v: function (x) { if (x.LaCtv) return "CTV (lương giờ = min(mức khoán, lương tối thiểu)) · cộng vào «tăng thêm» sheet Lương CTV"; var kh = x._bl ? ns(x._bl, "K") - oGT("themgio", x, "T") : 0; return Math.abs(kh) > 1 ? "K gồm khoản khác " + n0(kh) + " (thưởng / mừng SN…)" : ""; }, k: "chu" }] },
        /* [01/12] Lương CTV = sheet «CTV» của file lương: loại tại tháng 3, 8 (CTV, khoán tháng), có tiền trong tháng; nhóm theo phòng như «CTV DEV / CTV TK» */
        { k: "ctv", ma: "CTV", ten: "Lương CTV", tieuDe: function (t) { return "BẢNG THANH TOÁN TIỀN CÔNG CỘNG TÁC VIÊN THÁNG " + t; }, nguon: ["ctv", "bl", "gc", "min"],
          // như sheet CTV của file: mọi CTV có dòng lương khoán trong tháng (kể cả 0 đ), thứ tự theo danh sách nhân sự (ThuTu)
          // như sheet CTV của file: CTV (loại tại tháng 3, 8) có tiền trong tháng; người không làm trong tháng đã bị ẩn (đợt làm việc); thứ tự theo danh sách nhân sự (ThuTu).
          // Ai dư so với file là đối tượng khoán / thời vụ tại tháng đó → chỉnh diễn biến loại (HR_NHANSU_DIENBIEN_LOAI) cho đúng thời điểm
          dong: function (d) { napGio(d.gc); napJ5(d.bl); var lmK = lminTai(d.min); LMIN_KY.v = lmK ? so(g(lmK, "MucLuongCoSo")) : 0; var lo = loaiKhoan(d), bl = {}; (d.bl || []).forEach(function (x) { if (x.NhanSuId) bl["#" + String(x.NhanSuId).toLowerCase()] = 1; bl["@" + bo(x.HoTen)] = 1; });
              var coBL = function (x) { var id = g(x, "NhanSuId"); return (id && bl["#" + String(id).toLowerCase()]) || bl["@" + bo(g(x, "HoTen"))]; };
              var ds = sapXep(d.ctv.filter(function (x) { return [3, 8].indexOf(lo(x)) >= 0 && coTien(x); }));   // như file: chỉ CTV có tiền trong tháng
              // trong nhóm: CTV trước; người có hồ sơ là nhân viên chính thức nhưng tháng đó nhận ở sheet CTV xếp sau (như file)
              var laNV = {}, tt = {}; (DV.ns || []).forEach(function (n) { var kk = "@" + bo(n.HoTen); if ([1, 2, 4].indexOf(+n.LoaiNhanVienId) >= 0) laNV[kk] = 1; if (n.ThuTu != null) tt[kk] = +n.ThuTu; });
              var khoa = function (x) { var kk = "@" + bo(g(x, "HoTen")); return tt[kk] == null ? 1e9 : (laNV[kk] ? 100 : 0) + tt[kk]; };   // nhân viên chính thức nhận ở sheet CTV: sau CTV, trước người chưa có thứ tự
              return ds.map(function (x, i) { return [nhomCtv(x).o, khoa(x), i, x]; }).sort(function (a, b) { return a[0] - b[0] || a[1] - b[1] || a[2] - b[2]; }).map(function (z) { return z[3]; }); },
          nhom: function (x) { return nhomCtv(x).t; },   // CTV DEV / CTV TK / CTV HC như file
          lopDong: function (x) { var z = !x._nhom && lkCua(x); return z && z.DangSua ? "sx-lkghi' title='" + E("✎ Lương khoán đã sửa trên sheet và ghi vào dữ liệu (" + z.SoLan + " lần, " + (z.Nguoi || "") + " " + (z.Ngay || "") + ") — bấm ↺ cạnh tên để xem lịch sử / phục hồi") : ""; },
          dau: [[["STT"], ["Họ và tên"], ["Mã NS"], ["Mức khoán việc"], ["Ngày nghỉ / + tăng thêm"], ["Tổng cộng"], ["Tạm ứng / nghỉ"], ["Tổng thực lãnh"], ["Ghi chú"]]],
          // [01/12] như file: F = D + E · H = F − G · E (tăng thêm) cộng chênh lệch tiền làm thêm giờ ('PC THEM GIO') khi giờ / mức khoán đổi
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: "HoTen", k: "chu" }, { v: "MaNhanSu", k: "chu" },
                { v: function (x) { return so(g(x, "MucTienCongKhoan")) || so(g(x, "ThanhTien")); }, ma: "D", tong: 1, sua: 1 },
                { v: "NgayNghiTangThem", ma: "E", tong: 1, f: function (x) { return so(g(x, "NgayNghiTangThem")) + otCtvChenh(x); }, goc: function (x) { return so(g(x, "NgayNghiTangThem")); } },
                { v: function (x) { return so(g(x, "ThanhTien")) + so(g(x, "NgayNghiTangThem")); }, ma: "F", tong: 1, khongSua: 1, ct: "F = mức khoán theo ngày công (D) + E", f: function (x) { var d0 = so(g(x, "MucTienCongKhoan")) || so(g(x, "ThanhTien")), tt = so(g(x, "ThanhTien")); return Math.round(d0 ? tt * oGT("ctv", x, "D") / d0 : tt) + oGT("ctv", x, "E"); } },
                { v: function (x) { return so(g(x, "ThanhTien")) + so(g(x, "NgayNghiTangThem")) - so(g(x, "TongThucLanh")); }, ma: "G", tong: 1, sua: 1 },
                { v: "TongThucLanh", ma: "H", tong: 1, khongSua: 1, ct: "H = F − G", f: function (x) { return oGT("ctv", x, "F") - oGT("ctv", x, "G"); }, goc: function (x) { return so(g(x, "TongThucLanh")); } }, { v: "GhiChu", k: "chu" }] },
        // Thời vụ / khoán (loại 9): tiền công theo đợt việc hoặc bảng lương dự án theo dự án (giờ/khối lượng × đơn giá), trả chuyển khoản
        // [02/12] THỜI VỤ = bảng chi trả chi tiết (HR_THOIVU_CHITRA: người · dự án · tháng) gắn CHI PHÍ DỰ ÁN; nhập trực tiếp / import / kế thừa — luong_thoivu_chitra_02-12.sql
        { k: "thoivu", ma: "THOI VU", ten: "Thời vụ", ghi: "tv", tieuDe: function (t, k) { return TVL.caNam ? "BẢNG THANH TOÁN TIỀN CÔNG THỜI VỤ NĂM " + (k ? k.nam : ky().nam) : "BẢNG THANH TOÁN TIỀN CÔNG THỜI VỤ THÁNG " + t; }, nguon: ["tv"],
          dong: tvDongNhom, truoc: veTVTruoc, lopDong: function (x) { var thu = !!NHOM_THU["thoivu\u0001" + x._tvk]; return x._nhom ? "sx-nhomh sx-tvnhom tvk-" + x._tvi + (thu ? " is-thu" : "") : "tvk-" + x._tvi + (thu ? " sx-an-nhom" : ""); },
          dau: [[["STT"], ["Họ và tên"], ["Dự án"], ["Nội dung / đợt việc"], ["ĐVT"], ["Số lượng"], ["Đơn giá"], ["Thành tiền"], ["Đã tạm ứng"], ["Thuế TNCN"], ["Thực nhận"], ["CCCD"], ["Số tài khoản"], ["Ngân hàng"], ["Ghi chú"], ["Minh chứng"]]],
          cot: [{ v: function (x, i) { return x._nhom ? (NHOM_THU["thoivu\u0001" + x._tvk] ? "▸" : "▾") : (TVL.caNam && x.Thang ? "T" + x.Thang + " · " : "") + (x._stt || i + 1); }, k: "stt" }, { v: "HoTen", k: "chu", tv: "HoTen" }, { v: "MaDuAn", k: "chu", tv: "DuAnId" }, { v: "NoiDung", k: "chu", tv: "NoiDung" }, { v: "DonVi", k: "chu", tv: "DonVi" },
                { v: "SoLuong", k: "n1", tv: "SoLuong" }, { v: "DonGia", tv: "DonGia" }, { v: "ThanhTien", tong: 2, tv: "ThanhTien" }, { v: "DaTamUng", tong: 2, tv: "DaTamUng" }, { v: "ThueTncn", tong: 2, tv: "ThueTncn" },
                { v: "ThucNhan", tong: 2, khongSua: 1, ct: "Thực nhận = Thành tiền − Đã tạm ứng − Thuế TNCN" }, { v: "CCCD", k: "chu", tv: "CCCD" }, { v: "SoTaiKhoan", k: "chu", tv: "SoTaiKhoan" }, { v: "NganHang", k: "chu", tv: "NganHang" }, { v: "GhiChu", k: "chu", tv: "GhiChu" }, { v: "TenTep", k: "chu", tep: 1, khongSua: 1, ct: "Tệp chứng từ minh chứng (bảng lương / lô chuyển khoản) — dữ liệu quản lý theo dòng, tệp chỉ đính kèm đối chứng" }] },
        /* [01/12] Chi phí theo phòng = sheet «tong NS theo phong»: gom theo NHÓM chi phí (HR_CHIPHI_NHOM: trưởng nhóm + % chi thưởng),
           chi lương & PC & TUDA = O (trước tạm ứng lương) của nhân viên; chi CTV = tổng cộng tiền công CTV; thời vụ (loại 9) cột riêng.
           Dòng in đậm = tổng nhóm (đặt ở dòng trưởng nhóm như file); % chi phí = tổng chi nhóm / tổng chi; % chênh lệch = % chi thưởng − % chi phí. */
        { k: "phong", tinhGoc: 1, ma: "tong NS theo phong", ten: "Chi phí theo phòng", khoaHet: "Chi phí tổng hợp từ bảng lương / lương khoán — sửa ở sheet lương tương ứng", tieuDe: function (t) { return "BẢNG TỔNG HỢP CHI PHÍ NHÂN SỰ THEO PHÒNG THÁNG " + t; }, nguon: ["cp", "bl", "ctv", "gc", "min"],
          dong: function (d) {
              // [01/12] như file: chi lương = 'NS 3341'!O, chi CTV = 'CTV'!F — số sống (đã gồm ô sửa tay / công thức), chênh so với số lưu cộng vào
              napLienKet(d); var cl = {}, cc = {}, idOf = function (x) { var m = g(x, "MaNhanSu"); return m ? "%" + String(m).toLowerCase() : "@" + bo(g(x, "HoTen")); };   // bl-chiphi không trả NhanSuId → ghép theo mã NS / họ tên
              nvChinhThuc(d).forEach(function (x) { cl[idOf(x)] = (cl[idOf(x)] || 0) + chenhNS(x, "O"); });
              (d.ctv || []).forEach(function (x) { cc[idOf(x)] = (cc[idOf(x)] || 0) + chenhCtv(x, "F"); });
              var suaCp = function (x, cot, v) { if (BO_DC) return v; var o = dc["phong\u0001" + khoaDong(x, -1) + "\u0001" + cot]; return o && o.GiaTriMoi !== "" && o.GiaTriMoi != null ? so(o.GiaTriMoi) : v; };
              // [02/12] tháng chưa lưu (bảng lương DỰ KIẾN) / người chưa có trong chi phí đã lưu: thêm dòng theo số sống của sheet Lương chính thức (O) và Lương CTV (F)
              var coCp = {}, nhomPb = {}; (d.cp || []).forEach(function (x) { coCp[idOf(x)] = 1; var pb = bo(g(x, "TenPhongBan") || x.PhongBan || ""); if (pb && x.Nhom && !nhomPb[pb]) nhomPb[pb] = { Nhom: x.Nhom, NhomThuTu: x.NhomThuTu, TyLeThuong: x.TyLeThuong }; });
              var themCp = []; var moiCp = function (x, laCtv, v) { var id = idOf(x); if (coCp[id] || !v) return; coCp[id] = 1; var pb = g(x, "TenPhongBan") || x.PhongBan || "", nh = nhomPb[bo(pb)] || {};
                  themCp.push($.extend({ HoTen: g(x, "HoTen"), MaNhanSu: g(x, "MaNhanSu"), TenPhongBan: pb, PhongBan: pb, LaCtv: laCtv, ChiLuong: laCtv ? 0 : v, ChiCtv: laCtv ? v : 0, ChiThoiVu: 0, _duKien: 1 }, nh)); };
              nvChinhThuc(d).forEach(function (x) { moiCp(x, false, Math.round(ns(x, "O"))); });
              try { SHEET_K.ctv.dong(d).forEach(function (x) { if (!x._nhom) moiCp(x, true, Math.round(oGT("ctv", x, "F"))); }); } catch (e) { }
              var rows = (d.cp || []).concat(themCp.map(function (x) { var y = $.extend({}, x); y.ChiLuong -= (cl[idOf(x)] || 0); y.ChiCtv -= (cc[idOf(x)] || 0); return y; })).map(function (x) { var id = idOf(x), y = $.extend({}, x, { ChiLuong: so(x.ChiLuong) + (BO_DC ? 0 : cl[id] || 0), ChiCtv: so(x.ChiCtv) + (BO_DC ? 0 : (x.LaCtv || so(x.ChiCtv) ? (cc[id] || 0) : 0)) });
                  y.ChiLuong = suaCp(x, "ChiLuong", y.ChiLuong); y.ChiCtv = suaCp(x, "ChiCtv", y.ChiCtv); y.ChiThoiVu = suaCp(x, "ChiThoiVu", so(y.ChiThoiVu)); return y; }), nhom = {}, thu = [], tong = 0;
              rows.forEach(function (x) { var n = x.Nhom || "Chưa phân nhóm"; if (!nhom[n]) { nhom[n] = { ten: n, thu: x.NhomThuTu, tl: x.TyLeThuong, ds: [], cl: 0, ctv: 0, tv: 0 }; thu.push(n); }
                  var g = nhom[n]; g.ds.push(x); g.cl += so(x.ChiLuong); g.ctv += so(x.ChiCtv); g.tv += so(x.ChiThoiVu); tong += so(x.ChiLuong) + so(x.ChiCtv) + so(x.ChiThoiVu); });
              thu.sort(function (a, b) { return so(nhom[a].thu) - so(nhom[b].thu); });
              var out = [], stt = 0;
              thu.forEach(function (n) { var g = nhom[n], tc = g.cl + g.ctv + g.tv, pt = tong ? tc / tong : 0;
                  out.push({ _nhom: 1, kh: "N|" + n, HoTen: "Nhóm " + n + (g.ds.filter(function (x) { return x.LaTruongNhom; })[0] ? " — " + g.ds.filter(function (x) { return x.LaTruongNhom; })[0].HoTen : ""), PhongBan: "", ChucVu: "",
                             ChiLuong: g.cl, ChiCtv: g.ctv, ChiThoiVu: g.tv, TongChi: tc, PtChiPhi: pt, PtThuong: g.tl, PtChenh: g.tl != null ? so(g.tl) - pt : null });
                  g.ds.forEach(function (x) { stt++; out.push($.extend({ _stt: stt }, x, { TongChi: so(x.ChiLuong) + so(x.ChiCtv) + so(x.ChiThoiVu) })); }); });
              return out;
          },
          dau: [[["STT"], ["Họ và tên / nhóm"], ["Mã NS"], ["Phòng ban"], ["Chức vụ"], ["Chi lương & PC & TUDA"], ["Chi CTV"], ["Chi thời vụ"], ["Tổng chi"], ["% Chi phí"], ["% Chi thưởng"], ["% Chênh lệch"], ["Điểm tích lũy"]]],
          cot: [{ v: function (x) { return x._nhom ? "" : x._stt; }, k: "stt" }, { v: function (x) { return x._nhom ? "▸ " + x.HoTen : (x.LaCtv ? "   CTV · " : "   ") + x.HoTen; }, k: "chu" }, { v: "MaNhanSu", k: "chu" }, { v: "PhongBan", k: "chu" }, { v: "ChucVu", k: "chu" },
                { v: "ChiLuong", tong: 2 }, { v: "ChiCtv", tong: 2 }, { v: "ChiThoiVu", tong: 2 }, { v: "TongChi", tong: 2, soThang: 1 },
                { v: function (x) { return x._nhom ? x.PtChiPhi : ""; }, k: "pt" }, { v: function (x) { return x._nhom && x.PtThuong != null ? x.PtThuong : ""; }, k: "pt" }, { v: function (x) { return x._nhom && x.PtChenh != null ? x.PtChenh : ""; }, k: "pt" },
                { v: function (x) { return x._nhom ? "" : x.DiemTichLuy; }, k: "n1" }],
          lopDong: function (x) { return x._nhom ? "sx-nhomh" : ""; } },
        { k: "tongcp", tinhGoc: 1, ma: "TONG CP", ten: "Tổng hợp chi phí", khoaHet: "Tổng hợp chi phí và hạch toán tính từ các sheet lương — sửa ở sheet nguồn", tieuDe: function (t) { return "BẢNG TỔNG HỢP CHI PHÍ LƯƠNG VÀ HẠCH TOÁN THÁNG " + t; }, nguon: ["bl", "ctv", "gc", "min"],
          dong: function (d) {
              // [01/12] như file TONG CP: lấy số sống của sheet Lương chính thức (E, F, M) và Lương CTV (H)
              napLienKet(d); var nsd = nvChinhThuc(d), t = function (l, f) { return l.reduce(function (a, x) { return a + (typeof f === "function" ? f(x) : so(x[f])); }, 0); };
              var lcb = t(nsd, function (x) { return ns(x, "E"); }), quy = t(nsd, function (x) { return ns(x, "M") + ns(x, "F"); });
              var ctv = t(d.ctv, function (x) { return oGT("ctv", x, "H"); });
              return [
                  { nd: "Chi phí tiền lương, phụ cấp nhân viên", no: "642", co: "334", st: quy },
                  { nd: "Chi phí tiền công cộng tác viên", no: "642", co: "334", st: ctv },
                  { nd: "BHXH đơn vị đóng (" + ptTL(tl().xD) + ")", no: "642", co: "3383", st: lcb * tl().xD }, { nd: "BHYT đơn vị đóng (" + ptTL(tl().yD) + ")", no: "642", co: "3384", st: lcb * tl().yD },
                  { nd: "BHTN đơn vị đóng (" + ptTL(tl().tD) + ")", no: "642", co: "3386", st: lcb * tl().tD }, { nd: "KPCĐ (" + ptTL(tl().k || .02) + ")", no: "642", co: "3382", st: lcb * (tl().k || .02) },   // [02/12] tỷ lệ theo giai đoạn (sheet Tỷ lệ trích nộp BH); KPCĐ chưa cấu hình → 2%
                  { nd: "BHXH, BHYT, BHTN trừ lương người lao động (" + ptTL(tl().nld) + ")", no: "334", co: "338", st: t(nsd, function (x) { return ns(x, "F"); }) },
                  { nd: "Thuế TNCN khấu trừ", no: "334", co: "3335", st: t(d.bl, "ThueTncn") },
                  { nd: "Tạm ứng lương trừ vào lương", no: "334", co: "141", st: t(d.bl, "TamUng") },
                  { nd: "Thực chi lương nhân viên + CTV", no: "334", co: "112", st: t(nsd, function (x) { return ns(x, "Q"); }) + ctv }];
          },
          dau: [[["STT"], ["Nội dung"], ["Tài khoản Nợ"], ["Tài khoản Có"], ["Số tiền"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: "nd", k: "chu" }, { v: "no", k: "chu" }, { v: "co", k: "chu" }, { v: "st", soThang: 1 }] },   // không cộng dồn: các dòng là bút toán Nợ/Có khác nhau
        { k: "giocong", ma: "ThongKeGioCong", ten: "Thống kê giờ công", tieuDe: function (t, k) { return "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN " + tuDen(k); }, nguon: ["gc", "bl", "ctv", "min"],
          // [01/12] chỉ người có trong sheet «Lương chính thức (NS 3341)» hoặc «Lương CTV» của tháng
          dong: function (d) {   // đủ người của 2 sheet lương; ai không có giờ công → dòng 0 + ghi chú
              var gc = {}; d.gc.forEach(function (x) { gc[bo(x.HoTen)] = x; });
              return dsHaiSheet(d).map(function (n) { var x = gc[bo(n.HoTen)]; return x ? $.extend({ kh: x.UserName, _sheet: n._sheet }, x) : { kh: "@" + bo(n.HoTen), HoTen: n.HoTen, TenPhongBan: n.TenPhongBan, NhanSuId: n.NhanSuId, _khongGC: 1, _sheet: n._sheet }; });
          },
          dau: [[["STT", 1, 2], ["Họ và tên", 1, 2], ["Tên phòng ban", 1, 2], ["Công SmartBee", 4, 1], ["Số ngày chấm công trên máy", 1, 2], ["Lệch ngày so với máy chấm công", 1, 2], ["Bảng công tháng (chấm công tại công ty)", 2, 1], ["Nghỉ phép hưởng lương (ngày)", 1, 2], ["Nghỉ phép không hưởng lương (ngày)", 1, 2], ["Ghi chú", 1, 2]],
                [["Tổng số ngày làm"], ["Tổng giờ công"], ["OT ngày thường"], ["OT cuối tuần"], ["Ngày công"], ["Trạng thái"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: "HoTen", k: "chu" }, { v: "TenPhongBan", k: "chu" }, { v: "TongSoNgayLamViec", k: "n1", tong: 1 },
                { v: "SoGioCong", k: "n1", tong: 1 }, { v: "SoGioOT", k: "n1", tong: 1 }, { v: "SoGioCongOTWeekend", k: "n1", tong: 1 },
                { v: "SoNgayChamCong", k: "n1", tong: 1 }, { v: "LechNgaySoVoiMayChamCong", k: "n1" },
                { v: "BcNgayCong", k: "n1", tong: 1 }, { v: bcTrangThai, k: "chu" },   // 10/12 Đợt 6: đối chiếu bảng công tháng — chỉ xem, không đổi số lương
                { v: "TongNgayHuongLuong", k: "n1", tong: 1 }, { v: "TongNgayKhongHuongLuong", k: "n1", tong: 1 },
                { v: function (x) { if (x._khongGC) return "Không có dữ liệu giờ công (không chấm công / chưa có tài khoản) — có trong sheet " + (x._sheet === "CTV" ? "Lương CTV" : "Lương chính thức"); var dn = otDonGhi(x); if (dn) return dn + (x.SoSua > 1 ? " · đã sửa " + (x.SoSua - 1) + " số" : ""); return x.SoSua ? "Đã sửa " + x.SoSua + " số (gốc: " + [n1(x.GocGio) + " giờ", "OT " + (n1(x.GocOT) || 0) + "/" + (n1(x.GocOTCT) || 0), n1(x.GocNgayCC) + " ngày CC"].join(" · ") + ")" : ""; }, k: "chu" }] },
        /* Thống kê làm thêm giờ: cùng hàm sp_ThongKe_SoGioCongNhanVien — người có giờ OT trong tháng (giờ này là căn cứ sheet Phụ cấp thêm giờ) */
        { k: "ot", ma: "THONGKE OT", ten: "Thống kê làm thêm giờ", tieuDe: function (t, k) { return "THỐNG KÊ SỐ GIỜ LÀM THÊM (OT) " + tuDen(k); }, nguon: ["gc", "bl", "ctv", "min"],
          dong: function (d) { var co = nguoiHaiSheet(d); return d.gc.filter(function (x) { return co(x) && (so(x.SoGioOT) || so(x.SoGioCongOTWeekend) || so(x.OtDonRa) || so(x.OtCtDonRa)); }).map(function (x) { return $.extend({ kh: x.UserName }, x); }); },
          dau: [[["STT", 1, 2], ["Họ và tên", 1, 2], ["Tên phòng ban", 1, 2], ["Giờ làm thêm", 3, 1], ["Hệ số áp dụng", 1, 2], ["Ghi chú", 1, 2]], [["OT ngày thường"], ["OT cuối tuần"], ["Tổng OT"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: "HoTen", k: "chu" }, { v: "TenPhongBan", k: "chu" },
                { v: "SoGioOT", k: "n1", tong: 1 }, { v: "SoGioCongOTWeekend", k: "n1", tong: 1 }, { v: function (x) { return so(x.SoGioOT) + so(x.SoGioCongOTWeekend); }, k: "n1", tong: 1 },
                { v: function () { return "1,5 ngày thường · 2 cuối tuần"; }, k: "chu" },
                { v: function (x) { var dn = otDonGhi(x); if (dn) return dn; return x.SoSua && (so(x.GocOT) !== so(x.SoGioOT) || so(x.GocOTCT) !== so(x.SoGioCongOTWeekend)) ? "Đã sửa (gốc " + (n1(x.GocOT) || 0) + " / " + (n1(x.GocOTCT) || 0) + " giờ)" : ""; }, k: "chu" }] },
        // ===== File "Thang luong Ap dung 01.01.2026": 5 sheet đang hiện =====
        sheetThang("thang", "Thang bảng lương", "tbl"),
        /* [01/12] BẢNG CHUNG «QUÁ TRÌNH THÂM NIÊN» — gộp 3 sheet «Xếp lương theo thang bậc» · «Quá trình lương & thâm niên» · «Áp thâm niên»
           theo bố cục sheet ÁP THÂM NIÊN 2026 (nguồn chức vụ & bậc mới nhất → công thức lương). Chỉ dòng dữ liệu, không khối tiêu đề.
           Nút «Nhập ÁP THÂM NIÊN» đọc tệp Excel → xem trước → ghi HR_QUATRINH_BACLUONG (sp_HR_QuaTrinhThamNien_Nhap). */
        { k: "quatrinh", ma: "AP THAM NIEN", ten: "Quá trình thâm niên", nhomTab: "Thang lương", khongTieuDe: true, nhapQT: true, ghi: "qt", tieuDe: function (t) { return "QUÁ TRÌNH THÂM NIÊN ĐẾN THÁNG " + t; }, nguon: ["qt"],
          dong: function (d) { return d.qt.map(function (x) { return $.extend({ kh: x.NhanSuId + "|" + x.TuNgay }, x); }); },
          dau: [[["STT", 1, 2], ["Họ và tên", 1, 2], ["Quá trình tham gia", 2, 1], ["Chức vụ / vị trí", 1, 2], ["Mức đóng", 2, 1], ["Xét tăng thâm niên", 4, 1], ["Thâm niên (tháng)", 1, 2], ["Cơm / ngày", 1, 2], ["% xăng", 1, 2], ["Lương CB (E)", 1, 2], ["Thang bảng lương (theo chức vụ / VTVL)", 2, 1]],
                [["Từ tháng"], ["Đến tháng"], ["Bậc đóng × Lmin"], ["Mức đóng"], ["Bậc 2"], ["Bậc 3"], ["Bậc 4"], ["Bậc 5"], ["VTVL · bậc · hệ số"], ["Mức theo thang"]]],
          lopDong: function (x) { var t = QT_THEM.qt[String(x.Id || "").toLowerCase()]; if (!t) return x.HienHanh ? "sx-qthh" : "";   // [02/12] dòng đang áp dụng (hiện hành) tô nhạt   // [02/12] dòng thêm trên sheet: viền xanh; ảnh hưởng tháng đã chi → đánh dấu (số thực chi giữ nguyên)
              return (x.HienHanh ? "sx-qthh " : "") + "sx-qtthem" + (t.ThangDaChi ? " sx-qtdachi" : "") + "' title='" + E("＋ Thêm trên sheet " + (t.Ngay || "") + " bởi " + (t.Nguoi || "") + (t.LyDo ? " — " + t.LyDo : "") +
                  (t.ThangDaChi ? "\n🔒 Có hiệu lực vào tháng ĐÃ CHI TRẢ (" + t.ThangDaChi + "): số thực chi giữ nguyên, không truy lĩnh — chỉ đánh dấu." : "") + "\nPhục hồi: nút «＋ Thêm dòng» → Lịch sử thêm dòng."); },
          cot: [{ v: function (x) { return x.DongDau ? x.STT : ""; }, k: "stt" }, { v: function (x) { return x.DongDau ? x.HoTen : ""; }, k: "chu", qtThem: 1 },
                { v: function (x) { return ngayVN(x.TuNgay); }, k: "chu" }, { v: function (x) { return x.DenNgay ? ngayVN(x.DenNgay) : x.TuongLai ? "" : "nay"; }, k: "chu" },
                { v: function (x) { return (x.ChucVu || (x.ChucVuSheet ? "⚠ " + x.ChucVuSheet + " — chưa gắn danh mục" : "")) + (x.HienHanh ? " ◀ hiện hành" : x.TuongLai ? " (sắp áp dụng)" : ""); }, k: "chu", truong: "ChucVuId" },   // gắn DM_CHUCVU — nhấp đúp / Enter để chọn
                { kiemHs: 1, v: function (x) { return x.HeSo ? (x.Bac ? x.Bac + "/" + (x.TongBac || 9) + " × " : "") + (+x.HeSo).toLocaleString("vi-VN", { maximumFractionDigits: 4 }) + " × " + (+x.Lmin || 0).toLocaleString("vi-VN") : ""; }, k: "chu" },
                { v: "MucDong" },
                { v: function (x) { return x.DongDau ? ngayVN(x.Bac2) : ""; }, k: "chu" }, { v: function (x) { return x.DongDau ? ngayVN(x.Bac3) : ""; }, k: "chu" },
                { v: function (x) { return x.DongDau ? ngayVN(x.Bac4) : ""; }, k: "chu" }, { v: function (x) { return x.DongDau ? ngayVN(x.Bac5) : ""; }, k: "chu" },
                { v: function (x) { return x.DongDau ? x.ThamNienThang : ""; } }, { v: function (x) { return x.DongDau ? x.ComNgay : ""; } },
                { v: function (x) { return x.DongDau && x.TyLeXang != null ? x.TyLeXang : ""; }, k: "pt" }, { v: "LuongCB", truong: "LuongCB" },
                { v: function (x) { return x.MaVTVL ? (x.TenVTVL || x.MaVTVL) + " · bậc " + (x.BacThang || 1) + " · " + (+x.HeSoThang).toLocaleString("vi-VN", { maximumFractionDigits: 4 }) : "⚠ chức vụ chưa gắn thang"; }, k: "chu" },
                { v: "LuongThang", truong: "LuongThang" }] },
        { k: "min", ma: "MUC LUONG CO SO", ten: "Mức lương cơ sở", nhomTab: "Thang lương", ghi: "mlcs", khongTieuDe: true, tieuDe: function () { return "Mức lương cơ sở"; }, nguon: ["min"],
          dong: function (d) { return d.min.slice().sort(function (a, b) { return (kendo.parseDate(g(a, "TuNgay")) || 0) - (kendo.parseDate(g(b, "TuNgay")) || 0); }); },
          truong: [null, "TuNgay", "DenNgay", "MucLuongCoSo", "CanCuPhapLy", "GhiChu"],
          lopDong: function (x) { var k = ky(), dau = new Date(k.nam, k.thang - 1, 1), cuoi = new Date(k.nam, k.thang, 0), tu = kendo.parseDate(g(x, "TuNgay")), den = kendo.parseDate(g(x, "DenNgay"));   // [02/12] mức đang áp dụng tại tháng đang xem: tô nhạt
              return g(x, "Id") && tu && tu <= cuoi && (!den || den >= dau) ? "sx-qthh' title='Đang áp dụng tại tháng " + k.thang + "/" + k.nam : ""; },
          dau: [[["STT"], ["Áp dụng từ ngày"], ["Đến ngày"], ["Mức lương cơ sở"], ["Căn cứ pháp lý"], ["Ghi chú"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: function (x) { return ngayVN(g(x, "TuNgay")); }, k: "chu" }, { v: function (x) { return g(x, "Id") ? (ngayVN(g(x, "DenNgay")) || "nay") : ngayVN(g(x, "DenNgay")); }, k: "chu" },
                { v: function (x) { return g(x, "MucLuongCoSo"); } }, { v: function (x) { return g(x, "CanCuPhapLy"); }, k: "chu" }, { v: function (x) { return g(x, "GhiChu"); }, k: "chu" }] },
        /* [01/12] Phiếu lương: bảng gọn như Excel (mỗi người một dòng) — bấm tên / nhấp đúp / Enter để mở phiếu chi tiết theo mẫu sheet PHIEU-IN */
        /* [01/12] BIẾN ĐỘNG NHÂN SỰ trong kỳ: mọi thay đổi có hiệu lực trong tháng (vào/nghỉ/chuyển công ty, loại, bậc/chức vụ, chế độ lương, đơn vị chi trả,
           mức lương cơ sở, hồ sơ) + mọi lần sửa dữ liệu đầu vào ghi trong tháng (nhật ký: ai sửa, lúc nào) — truy vết theo ngày sự kiện */
        { k: "biendong", ma: "BIEN DONG NHAN SU", ten: "Biến động nhân sự", khoaHet: "Biến động lấy từ hồ sơ / chế độ / nhật ký — sửa tại nguồn (hồ sơ, ô ⓘ chế độ)", tieuDe: function (t) { return "BẢNG BIẾN ĐỘNG NHÂN SỰ VÀ THAM SỐ TÍNH LƯƠNG THÁNG " + t; }, nguon: ["bd"],
          // người đã nghỉ trước tháng đang xem → ẩn (nghỉ trong tháng vẫn hiện); lọc công ty theo đợt làm việc; sự kiện toàn công ty luôn hiện
          dong: function (d) { var co = locLam(d.bd.filter(function (x) { return x.NhanSuId; })); var m = {}; co.forEach(function (x) { m[x.NhanSuId + "|" + x.Nhom + "|" + x.NoiDung + "|" + x.Ngay] = 1; });
              var tat = d.bd.filter(function (x) { return !x.NhanSuId || m[x.NhanSuId + "|" + x.Nhom + "|" + x.NoiDung + "|" + x.Ngay]; }).sort(function (a, b) { return (a.LoaiSuKien === "SUA") - (b.LoaiSuKien === "SUA"); });
              BDL.tat = tat; var l = tat.filter(function (x) { return bdHien(x, true); });
              if (BDL.gom !== "khoi") l = l.map(function (x, i) { return [x, i]; }).sort(function (a, b) { var ka = bdNhom(a[0]), kb = bdNhom(b[0]); return ka < kb ? -1 : ka > kb ? 1 : a[1] - b[1]; }).map(function (q) { return q[0]; });
              return l; }, truoc: veBDLoc,
          nhom: function (x) { return bdNhom(x); },
          dau: [[["STT"], ["Ngày"], ["Họ và tên"], ["Mã NS"], ["Nhóm"], ["Nội dung"], ["Nguồn"], ["Người ghi"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: function (x) { return ngayVN(x.Ngay); }, k: "chu" }, { v: "HoTen", k: "chu" }, { v: "MaNhanSu", k: "chu" },
                { v: "Nhom", k: "chu" }, { v: "NoiDung", k: "chu" }, { v: "Nguon", k: "chu" }, { v: "Nguoi", k: "chu" }] },
        /* [02/12] TỶ LỆ TRÍCH NỘP BẢO HIỂM theo giai đoạn — bố cục như đầu sheet Trích nộp bảo hiểm; sửa / thêm giai đoạn, lịch sử, phục hồi; rà soát số thực tế từng tháng */
        { k: "tlbh", ma: "TY LE BH", ten: "Tỷ lệ trích nộp BH", nhomTab: "Thang lương", khoaHet: "Nhấp đúp một giai đoạn để sửa (lịch sử, phục hồi) — hoặc nút «Giai đoạn mới»", tieuDe: function () { return "QUẢN LÝ TỶ LỆ TRÍCH NỘP BẢO HIỂM THEO THỜI GIAN"; },
          nguon: ["tlbhgd"], truoc: veTLBHTren,
          dong: function (d) { return d.tlbhgd.map(function (x) { return $.extend({ kh: x.Id }, x); }); },
          lopDong: function (x) { var k = ky(), c = k.nam + "-" + ("0" + k.thang).slice(-2) + "-28"; return x.TuNgay <= c && (!x.DenNgay || x.DenNgay >= c) ? "sx-tlhh" : ""; },
          dau: [[["STT", 1, 2], ["Từ ngày", 1, 2], ["Đến ngày", 1, 2], ["BHXH", 2, 1], ["BHYT", 2, 1], ["BHTN", 2, 1], ["Cộng", 2, 1], ["Tổng", 1, 2], ["KPCĐ (ĐV)", 1, 2], ["Ghi chú / căn cứ", 1, 2], ["Sửa", 1, 2]],
                [["Người lao động"], ["Đơn vị đóng"], ["Người lao động"], ["Đơn vị đóng"], ["Người lao động"], ["Đơn vị đóng"], ["Người lao động"], ["Đơn vị đóng"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: function (x) { return ngayVN(x.TuNgay); }, k: "chu", tlbh: 1 }, { v: function (x) { return x.DenNgay ? ngayVN(x.DenNgay) : "nay"; }, k: "chu" },
                { v: function (x) { return ptTL(x.BhxhNld / 100); }, k: "chu" }, { v: function (x) { return ptTL(x.BhxhDv / 100); }, k: "chu" }, { v: function (x) { return ptTL(x.BhytNld / 100); }, k: "chu" },
                { v: function (x) { return ptTL(x.BhytDv / 100); }, k: "chu" }, { v: function (x) { return ptTL(x.BhtnNld / 100); }, k: "chu" }, { v: function (x) { return ptTL(x.BhtnDv / 100); }, k: "chu" },
                { v: function (x) { return ptTL((x.BhxhNld + x.BhytNld + x.BhtnNld) / 100); }, k: "chu" }, { v: function (x) { return ptTL((x.BhxhDv + x.BhytDv + x.BhtnDv) / 100); }, k: "chu" },
                { v: function (x) { return ptTL((x.BhxhNld + x.BhytNld + x.BhtnNld + x.BhxhDv + x.BhytDv + x.BhtnDv) / 100); }, k: "chu" },
                { v: function (x) { return x.KpcdDv == null ? "chưa cấu hình (2%)" : ptTL(x.KpcdDv / 100); }, k: "chu" }, { v: "GhiChu", k: "chu" },
                { v: function (x) { return (x.Nguoi || "") + " " + (x.Ngay || "") + (x.SoLanSua ? " · ↺ " + x.SoLanSua : ""); }, k: "chu" }] },
        /* [03/12] CẤU HÌNH LƯƠNG THEO THÁNG — chuyển từ màn «Cấu hình lương» (PayrollConfig, không dùng riêng nữa). Một nguồn với tính lương (HR_CAUHINH_LUONG).
           Nhấp đúp một dòng để sửa (hộp thoại cũ, ghi /PayrollConfig/SaveConfig); nút «Thêm cấu hình». */
        { k: "chl", ma: "CAU HINH LUONG", ten: "Cấu hình lương tháng", nhomTab: "Thang lương", khoaHet: "Nhấp đúp một dòng để sửa — hoặc nút «Thêm cấu hình»",
          tieuDe: function () { return "CẤU HÌNH LƯƠNG THEO THÁNG — NĂM " + ky().nam; }, nguon: ["chl"], truoc: veCHLTren,   /* tỷ lệ lưu dạng thập phân (0,08 = 8%) */
          dong: function (d) { return (d.chl || []).slice().sort(function (a, b) { return (+g(a, "Thang") || 0) - (+g(b, "Thang") || 0); }); },
          lopDong: function (x) { var t = +g(x, "Thang") || 0; return t && t === ky().thang ? "sx-tlhh' title='Tháng đang xem" : ""; },
          dau: [[["STT", 1, 2], ["Tháng", 1, 2], ["Lương cơ sở", 1, 2], ["Lương tối thiểu vùng", 1, 2], ["Ngày công chuẩn", 1, 2], ["Người lao động", 3, 1], ["Đơn vị đóng", 4, 1], ["Hệ số OT", 3, 1], ["Trạng thái", 1, 2], ["Ghi chú", 1, 2]],
                [["BHXH"], ["BHYT"], ["BHTN"], ["BHXH"], ["BHYT"], ["BHTN"], ["KPCĐ"], ["Ngày thường"], ["Ngày nghỉ"], ["Ngày lễ"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: function (x) { var t = +g(x, "Thang") || 0; return t ? "Tháng " + t + "/" + g(x, "Nam") : "Cả năm " + g(x, "Nam"); }, k: "chu" },
                { v: function (x) { return g(x, "LuongCoSo"); } }, { v: function (x) { return g(x, "LuongToiThieuVung"); } }, { v: function (x) { return g(x, "SoNgayCongChuan"); }, k: "chu" },
                { v: function (x) { return ptTL(g(x, "TyLeBhxhNld")); }, k: "chu" }, { v: function (x) { return ptTL(g(x, "TyLeBhytNld")); }, k: "chu" }, { v: function (x) { return ptTL(g(x, "TyLeBhtnNld")); }, k: "chu" },
                { v: function (x) { return ptTL(g(x, "TyLeBhxhDv")); }, k: "chu" }, { v: function (x) { return ptTL(g(x, "TyLeBhytDv")); }, k: "chu" }, { v: function (x) { return ptTL(g(x, "TyLeBhtnDv")); }, k: "chu" },
                { v: function (x) { return g(x, "TyLeKpcdDv") == null ? "" : ptTL(g(x, "TyLeKpcdDv")); }, k: "chu" },
                { v: function (x) { return g(x, "HeSoOtNgayThuong"); }, k: "chu" }, { v: function (x) { return g(x, "HeSoOtNgayNghi"); }, k: "chu" }, { v: function (x) { return g(x, "HeSoOtNgayLe"); }, k: "chu" },
                { v: function (x) { return g(x, "IsKhoa") ? "🔒 Đã khoá" : "Đang dùng"; }, k: "chu" }, { v: function (x) { return g(x, "GhiChu"); }, k: "chu" }] },
        /* [02/12] NHÂN SỰ (chỉ nội dung liên quan lương): đưa vào Lương chính thức / CTV / Thời vụ / ngoài bảng lương từ ngày, nghỉ việc, làm lại, bổ sung —
           thao tác trực tiếp, cập nhật ThongTinNhanSu + diễn biến loại + đợt làm việc, lịch sử + phục hồi; tháng đã chi: bảng lương giữ nguyên (cảnh báo) */
        { k: "nhansu", ma: "NHAN SU LUONG", ten: "Nhân sự", khoaHet: "Sửa bằng nút trong ô «Nhóm lương» / «Trạng thái» (ghi lịch sử, phục hồi được)", tieuDe: function (t) { return "NHÂN SỰ TÍNH LƯƠNG THÁNG " + t; }, nguon: ["nsl"],
          truoc: veNhanSuLoc,
          dong: function (d) { NSL.tat = d.nsl; var ds = d.nsl.filter(nslHien); NSL.an = Math.max(0, ds.length - 400);   // [02/12] > 400 dòng: hiện 400, gõ ô lọc nhanh để thu hẹp (dễ thao tác khi > 1000 nhân viên)
              return ds.slice(0, 400).map(function (x) { return $.extend({ kh: x.NhanSuId }, x); }); },
          nhom: function (x) { var n = nslNhom(x); return (x.CoLam || /^Thời vụ/.test(n) ? "" : "Không làm trong tháng · ") + n; },
          lopDong: function (x) { return ((x.DoiChieu || []).length ? "sx-nslech " : "") + "sx-nsg" + NSL_MAU[nslNhom(x)] + (!x.CoLam ? " sx-nsnghi" : "") + (x.SoLanSua ? " sx-nssua" : ""); },
          dau: [[["STT"], ["Họ và tên"], ["Mã NS"], ["Thuộc bảng lương · ghi chú"], ["Đơn vị / phòng"], ["Chức vụ"], ["Nhóm theo loại hồ sơ"], ["Loại · từ ngày"], ["Chấm công"], ["Ngày vào"], ["Trạng thái"], ["Lương CB (E)"], ["Trong kỳ"], ["Lịch sử"], ["Đối chiếu hồ sơ ThongTinNhanSu"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: "HoTen", k: "chu" }, { v: "MaNhanSu", k: "chu" }, { v: function (x) { return nslGhiChu(x); }, k: "chu", nslChip: 1 },
                { v: function (x) { return [x.TenDonVi, x.PhongBan].filter(Boolean).join(" · "); }, k: "chu" },
                { v: "ChucVu", k: "chu" }, { v: "NhomLuong", k: "chu", nsl: "nhom" }, { v: function (x) { return (x.TenLoai || "—") + (x.LoaiTu ? " · từ " + ngayVN(x.LoaiTu) : ""); }, k: "chu" },
                { v: function (x) { return x.IsChamCong ? "có" : "không (đủ công)"; }, k: "chu" }, { v: function (x) { return ngayVN(x.NgayVao); }, k: "chu" },
                { v: function (x) { return x.NgayNghi ? (x.DaNghi ? "Đã nghỉ " : "Nghỉ từ ") + ngayVN(x.NgayNghi) + (x.LyDoNghi ? " (" + x.LyDoNghi + ")" : "") : (x.CoLam ? "Đang làm" : "Không làm trong tháng") + (x.HetHD ? " · HĐ đến " + ngayVN(x.HetHD) : ""); }, k: "chu", nsl: "tt" },
                { v: "LuongCB" }, { v: function (x) { return [x.CoBangLuong ? "bảng lương" : "", x.CoKhoan ? "lương khoán" : ""].filter(Boolean).join(" · ") || "—"; }, k: "chu" },
                { v: function (x) { return x.SoLanSua ? "↺ " + x.SoLanSua + " lần" : ""; }, k: "chu", nsl: "ls" },
                { v: function (x) { return (x.DoiChieu || []).map(function (z) { return z.ThongBao; }).join(" · "); }, k: "chu", nslDc: 1 }] },
        /* [02/12] NHẬT KÝ THAY ĐỔI LƯƠNG CHUNG (nguyên tắc: linh hoạt nhưng kiểm soát toàn bộ) — gom mọi lịch sử (sửa ô, khoán, quá trình, thang, hồ sơ,
           đồng bộ, kỳ chi trả, điều chỉnh) + sửa NGOÀI nhật ký (job / tính lương — không bản gốc, tô đỏ); lọc theo nguồn / cả năm; chỉ đọc (phục hồi ở chức năng nguồn) */
        { k: "nhatky", ma: "NHAT KY THAY DOI", ten: "Nhật ký thay đổi", khoaHet: "Nhật ký chỉ đọc — phục hồi tại chức năng nguồn (cột «Phục hồi ở»)", tieuDe: function (t) { return "NHẬT KÝ THAY ĐỔI DỮ LIỆU LƯƠNG " + (NK.caNam ? "NĂM " + ky().nam : "THÁNG " + t); }, nguon: ["nk"],
          truoc: veNhatKyLoc,
          dong: function (d) { return d.nk.filter(function (x) { return !NK.loc || x.Nguon === NK.loc; }).map(function (x) { return $.extend({ kh: [x.Ngay, x.Nguon, x.HoTen, x.Truong, x.Moi].join("|") }, x); }); },
          nhom: function (x) { return NK_TEN[x.Nguon] || x.Nguon; },
          lopDong: function (x) { return x.Nguon === "NGOAI" ? "sx-nkngoai" : x.DaPhucHoi ? "sx-nkph" : ""; },
          dau: [[["STT"], ["Ngày sửa"], ["Người"], ["Kỳ"], ["Nhân sự"], ["Đối tượng"], ["Trường"], ["Cũ / bản gốc"], ["Mới"], ["Lý do / nguồn"], ["Trạng thái"], ["Phục hồi ở"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: "Ngay", k: "chu" }, { v: "Nguoi", k: "chu" }, { v: function (x) { return x.KyThang ? x.KyThang + "/" + x.KyNam : ""; }, k: "chu" },
                { v: "HoTen", k: "chu" }, { v: "DoiTuong", k: "chu" }, { v: "Truong", k: "chu" }, { v: "Cu", k: "chu" }, { v: "Moi", k: "chu" }, { v: "LyDo", k: "chu" },
                { v: function (x) { return x.Nguon === "NGOAI" ? "⚠ không có bản gốc" : x.DaPhucHoi ? "↺ đã phục hồi" : "hiệu lực"; }, k: "chu" }, { v: "PhucHoiO", k: "chu" }] },
        /* [06/12] LƯƠNG → CHI PHÍ DỰ ÁN: lương nhân viên + CTV (theo bảng lương tháng, 06/12 tối) tham gia dự án phân bổ theo giờ công (sp_DUAN_PhanBoChiPhiNhanSu_Tinh) và GHI NHẬN vào
           DUAN_PHANBO_CHIPHINHANSU (P&L / Chi phí dự án / Điều hành đọc chung). Tháng đã qua chưa có bảng lương → ƯỚC TÍNH (giờ × đơn giá giờ tháng gần nhất),
           có bảng lương chưa chi → TẠM TÍNH, đã chi → số thật + KHOÁ. Mỗi lần đổi số có lịch sử, phục hồi theo lần — DOCUMENTS/DuAn/luong_duan_ghinhan_noisuy_06-12.sql */
        { k: "cpda", ma: "LUONG CHI PHI DU AN", ten: "Lương → chi phí dự án", khoaHet: "Chỉ đọc — số tính từ bảng lương + giờ công; ghi bằng nút «Ghi nhận tháng»", tieuDe: function (t) { return "LƯƠNG NHÂN VIÊN + CTV THAM GIA DỰ ÁN → CHI PHÍ DỰ ÁN THÁNG " + t; },
          nguon: ["cpda", "cpdads"], truoc: veCPDATren,
          dong: function (d) { return d.cpda.map(function (x) { return $.extend({ kh: x.DuAnId || "_bench", nd: (x.MaDuAn || "") + " " + (x.TenDuAn || "") }, x); }); },
          lopDong: function (x) { return Math.abs(so(x.Chenh)) >= 1 && x.DangGhi != null ? "sx-nslech' title='Số tính lại khác số đang ghi nhận — bấm «Ghi nhận tháng» để cập nhật (tháng chưa khoá)" : ""; },
          dau: [[["STT"], ["Mã dự án"], ["Tên dự án"], ["Số người"], ["Giờ công"], ["Tính lại (bảng lương / ước tính)"], ["Đang ghi nhận"], ["Chênh"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: function (x) { return x.MaDuAn || "—"; }, k: "chu" }, { v: "TenDuAn", k: "chu" },
                { v: "SoNguoi", k: "chu" }, { v: "SoGio", k: "n1", tong: 1 }, { v: "TinhLai", tong: 1 }, { v: "DangGhi", tong: 1 }, { v: "Chenh", tong: 1 }] },
        { k: "phieu", tinhGoc: 1, ma: "PHIEU-IN", ten: "Phiếu lương", ghi: "phieu", tieuDe: function (t) { return "DANH SÁCH PHIẾU LƯƠNG THÁNG " + t; }, nguon: ["bl", "ctv", "min", "gc", "qttl"],
          dong: function (d) {
              var lm = lminTai(d.min), L = lm ? so(g(lm, "MucLuongCoSo")) : 0, lo = loaiKhoan(d);
              var gio = {}; (d.gc || []).forEach(function (z) { gio[bo(z.HoTen)] = { t: so(z.SoGioOT), c: so(z.SoGioCongOTWeekend) }; });
              /* bậc + hệ số thật: quá trình bậc lương hiệu lực ngày cuối tháng */
              var kk = ky(), cuoiT = new Date(kk.nam, kk.thang, 0), bac = {};
              (d.qttl || []).forEach(function (q) { if (!q.QuaTrinhBacLuongId || !q.TuNgay) return; var tu = new Date(q.TuNgay), den = q.DenNgay ? new Date(q.DenNgay) : null;
                  if (tu <= cuoiT && (!den || den >= new Date(kk.nam, kk.thang - 1, 1))) { var id = String(q.NhanSuId).toLowerCase(); if (!bac[id] || new Date(bac[id].TuNgay) < tu) bac[id] = q; } });
              var dem = {}, maPh = function (p) { p = String(p || ""); var m = /dự án/i.test(p) ? "DA" : /kỹ thuật/i.test(p) ? "KT" : /triển khai|chỉnh lý|số hóa/i.test(p) ? "TK" : /hành chính|nhân sự/i.test(p) ? "HC" : /giám đốc|lãnh đạo/i.test(p) ? "GD" : "NV"; dem[m] = (dem[m] || 0) + 1; return m + dem[m]; };
              napLienKet(d);
              var song = function (x) { return { LuongCoBan: ns(x, "E"), SoCong: ns(x, "G"), Bhxh: ns(x, "F"), Bhyt: 0, Bhtn: 0, LcbThucLanh: ns(x, "H"), PcAnTrua: ns(x, "I"), PcXangXe: ns(x, "J"), TienOtBangLuong: 0, ThuongKhac: ns(x, "K"), TamUngDuAn: ns(x, "N"), TamUng: ns(x, "P"), ThucLanh: ns(x, "Q") }; };
              var nv = sapXep(nvChinhThuc(d)).map(function (x) { return $.extend({ _loai: "NV", _lmin: L, _gio: gio[bo(x.HoTen)] || { t: 0, c: 0 }, _bac: bac[String(g(x, "NhanSuId") || "").toLowerCase()], _ma: maPh((g(x, "TenPhongBan") || x.PhongBan || "") + (/giám đốc/i.test(x.ChucVu || "") ? " giám đốc" : "")) }, x, song(x)); });
              var ct = (d.ctv || []).filter(function (x) { return [1, 2, 4].indexOf(lo(x)) < 0 && coTien(x); }).map(function (x) { return { _loai: lo(x) === 9 ? "Thời vụ" : "CTV", _lmin: L, _ctv: x, NhanSuId: g(x, "NhanSuId"), HoTen: g(x, "HoTen"), MaNhanSu: g(x, "MaNhanSu"), ChucVu: g(x, "ViecKhoan") || g(x, "ChucVu"),
                  SoCong: g(x, "SoNgayCong") != null ? g(x, "SoNgayCong") : g(x, "NgayLamViec"), SoCongChuan: g(x, "SoNgayLamViecQuyDinh"),
                  // [02/12] CTV: số SỐNG của sheet Lương CTV (D mức khoán, E tăng thêm, F tổng cộng, H thực lãnh) — sửa / phục hồi bên đó → phiếu tự theo
                  LuongCoBan: lo(x) === 9 ? g(x, "MucTienCongKhoan") : oGT("ctv", x, "D"), TongCong: lo(x) === 9 ? so(g(x, "ThanhTien")) + so(g(x, "NgayNghiTangThem")) : oGT("ctv", x, "F"),
                  ThucLanh: lo(x) === 9 ? g(x, "TongThucLanh") : oGT("ctv", x, "H"), _tangThem: lo(x) === 9 ? so(g(x, "NgayNghiTangThem")) : oGT("ctv", x, "E") }; });
              return nv.concat(ct);
          },
          dau: [[["STT"], ["Họ và tên"], ["Mã NS"], ["Loại"], ["Vị trí việc làm"], ["Số NLV"], ["Lương cơ bản"], ["Tổng phụ cấp"], ["Tạm ứng DA"], ["Tổng cộng"], ["Trừ BH + thuế"], ["Tạm ứng lương"], ["Thực lĩnh"], ["Tài khoản nhận"]]],
          cot: [{ v: function (x, i) { return i + 1; }, k: "stt" }, { v: function (x) { return x.HoTen; }, k: "chu", phieu: 1 }, { v: "MaNhanSu", k: "chu" }, { v: "_loai", k: "chu" }, { v: "ChucVu", k: "chu" },
                { v: "SoCong", k: "n1" }, { v: "LuongCoBan", tong: 1 }, { v: function (x) { return x._ctv ? (x._tangThem != null ? so(x._tangThem) : so(x._ctv.NgayNghiTangThem)) : so(x.PcAnTrua) + so(x.PcXangXe) + so(x.TienOtBangLuong) + so(x.ThuongKhac); }, tong: 1 },
                { v: function (x) { return x._ctv ? 0 : so(x.TamUngDuAn); }, tong: 1 },
                { v: function (x) { return x._ctv ? x.TongCong : so(x.LcbThucLanh) + so(x.PcAnTrua) + so(x.PcXangXe) + so(x.TienOtBangLuong) + so(x.ThuongKhac) + so(x.TamUngDuAn) + so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn); }, tong: 1 },
                { v: function (x) { return x._ctv ? 0 : so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn) + so(x.ThueTncn); }, tong: 1 },
                { v: function (x) { return x._ctv ? so(x.TongCong) - so(x.ThucLanh) : so(x.TamUng); }, tong: 1 }, { v: "ThucLanh", tong: 1, soThang: 1 },
                { v: function (x) { return tkChu(x); }, k: "chu", tk: 1 }] }
    ];

    /* [01/12] ghi chú LIÊN KẾT (như công thức file lương) — thêm cuối chân các sheet có ô tham chiếu sheet khác */
    var LIEN_KET = {
        ns3341: "Công thức thống nhất: F = 'Trích nộp bảo hiểm'!Cộng NLĐ = E × 10,5% (liên kết tự động, không sửa; tháng đã chi giữ số thực chi, sai thì đánh dấu) (nghỉ không lương ≥ 14 ngày → 0) · lương giờ làm thêm = E ÷ 22 ÷ 8 (như thực chi) · dưới mức sàn = thực lĩnh (M) < lương cơ bản (mức Thang bảng lương VTVL · bậc × Lmin, theo ngày công) — ô M nền vàng = dưới mức sàn, góc tím = không đúng công thức, cam = khác số đang lưu; ô chọn tháng ⚠ = tháng chưa đúng (nút «Rà soát cả năm»). Liên kết: E ← theo «Nguồn E» trên thanh công cụ: «Lương CB (E)» sheet 'Quá trình thâm niên' (mặc định) hoặc mức 'Thang bảng lương' theo chức vụ / vị trí việc làm · bậc × Lmin (giai đoạn hiệu lực cuối tháng; góc xanh = hai nguồn khác nhau, rê chuột xem; sửa E → chọn ghi vào quá trình hoặc chỉ tháng này) · K ← khoản khác + 'Phụ cấp thêm giờ'!TỔNG (giờ OT × E ÷ 22 ÷ 8 × 1,5 / 2) · E → 'Trích nộp bảo hiểm'!D, 'Phụ cấp thêm giờ'!C · O → 'Chi phí theo phòng' · E, F, M, Q → 'Tổng hợp chi phí', 'Phiếu lương'. Sửa ô nhập (E, G, K, N, P) → các ô công thức và sheet liên kết tự tính lại; ô cam = số tính khác số đang lưu.",
        bhxh: "Liên kết: D = 'Lương chính thức'!E (gồm số đã sửa) × tỷ lệ từng khoản.",
        themgio: "Liên kết: C = 'Lương chính thức'!E · sửa số giờ ở đây → TỔNG → 'Lương chính thức'!K (nhân viên) / 'Lương CTV'!E tăng thêm (CTV) tự tính lại.",
        ctv: "Liên kết: E (tăng thêm) + chênh tiền làm thêm giờ từ 'Phụ cấp thêm giờ' · F = D + E · H = F − G → 'Chi phí theo phòng', 'Tổng hợp chi phí', 'Phiếu lương'.",
        phong: "Liên kết: Chi lương = 'Lương chính thức'!O · Chi CTV = 'Lương CTV'!F (số sống, gồm ô đã sửa).",
        tongcp: "Liên kết: E, F, M, Q của 'Lương chính thức' và H của 'Lương CTV' (số sống).",
        giocong: "Danh sách = những người có trong sheet «Lương chính thức (NS 3341)» hoặc «Lương CTV» của tháng (người không nhận lương tháng này không hiện).",
        ot: "Danh sách = những người có trong sheet «Lương chính thức (NS 3341)» hoặc «Lương CTV» của tháng và có giờ làm thêm.",
        quatrinh: "Thang bảng lương: «Mức theo thang» = hệ số bậc (thang của chức vụ / vị trí việc làm, phiên bản hiệu lực) × Lmin; nhấp đúp để áp làm Lương CB. Liên kết: mỗi dòng là một GIAI ĐOẠN (mốc quá trình bậc + mốc đổi Lương CB). «Lương CB (E)» của giai đoạn hiệu lực cuối tháng = Mức lương (E) sheet 'Lương chính thức'. Nhấp đúp ô Lương CB để sửa (ghi tham số từ đầu giai đoạn, lưu vết + phục hồi; chuột phải: lịch sử). Mức đóng = hệ số × Lmin (căn cứ bảo hiểm), không phải số trả.",
        phieu: "Liên kết: số trên phiếu = số sống của 'Lương chính thức' (E, F, G, H, I, J, K, N, P, Q) và 'Phụ cấp thêm giờ' (giờ làm thêm)."
    };
    var SHEET_K = {};
    SHEET.forEach(function (s) { SHEET_K[s.k] = s; s._ma = {}; (s.cot || []).forEach(function (c, j) { if (c.ma) s._ma[c.ma] = j; }); });
    /* [01/12] CHÚ THÍCH CHÂN SHEET: công thức của sheet + dữ liệu bất thường trong kỳ (dòng «⚠»), hiện dưới bảng và khi xuất Excel */
    /* [05/12] SỐ BẤT THƯỜNG — chỉ tính khi bấm nút «⚠ Bất thường» (#slKiemBT → bt-ds, máy chủ quét 1 kỳ, trả CHỈ dòng bất thường);
       mở sheet không tính gì thêm. BTKQ[kỳ] = { "<nhansuid>": {BangLuongId, HoTen, ThucLinh, MucThuong, CanhBao:[{Ma, MoTa}], XacNhan} } */
    var BTKQ = {};
    var btMuc = function (x) { if (!x || x._nhom || !x.NhanSuId) return null; var k = ky(), m = BTKQ[k.nam + "-" + k.thang]; return m ? m[String(x.NhanSuId).toLowerCase()] || null : null; };
    var btCua = function (x) { var m = btMuc(x); return (m && m.CanhBao) || []; };
    var xnCua = function (x) { var m = btMuc(x); return m ? m.XacNhan || null : null; };
    var nghiN = function (dong) { return dong.filter(function (x) { return x.HoTen && nghiCua(x); }).length; };
    var CHU_THICH = {
        ns3341: function (dong) { var am = dong.filter(function (x) { return so(x.ThucLanh) < 0; }), e0 = dong.filter(function (x) { return !so(x.LuongCoBan); }), cv = dong.filter(function (x) { return so(x.SoCongChuan) && so(x.SoCong) > so(x.SoCongChuan); });
            return [["Công thức: E = lương CB theo chế độ hiệu lực tại tháng · F = E × 10,5% (BHXH 8% + BHYT 1,5% + BHTN 1%) · H = E ÷ J5 × G − F (J5 = ngày làm việc tháng, G = ngày công) · L = I + J + K · M = H + L · O = M + N (tạm ứng dự án) · Q = O − P (tạm ứng lương). Danh sách: loại nhân viên tại tháng là chính thức / thử việc / tập sự."]]
                .concat(am.length ? [["⚠ Thanh toán âm: " + am.map(function (x) { return x.HoTen; }).join(", "), "canh"]] : [], e0.length ? [["⚠ Chưa có lương CB (E = 0): " + e0.map(function (x) { return x.HoTen; }).join(", "), "canh"]] : [],
                        cv.length ? [["⚠ Ngày công vượt ngày làm việc tháng: " + cv.map(function (x) { return x.HoTen; }).join(", "), "canh"]] : [],
                        // [05/12] TỰ ĐỘNG ĐÁNH DẤU BẤT THƯỜNG (máy chủ: fn_HR_LUONG_BatThuong) — chưa xác nhận: cảnh báo; đã xác nhận số thực tế: ghi nhận. Không sửa số.
                        (function () { var a = dong.filter(function (x) { return btCua(x).length && !xnCua(x); }), b = dong.filter(function (x) { return btCua(x).length && xnCua(x); });
                            return (a.length ? [["⚠ Tự phát hiện số bất thường (chưa xác nhận — bấm «⚠» ở cột Ghi chú để xem / xác nhận số thực tế): " + a.map(function (x) { return x.HoTen + " (" + btCua(x).map(function (z) { return z.MoTa; }).join("; ") + ")"; }).join(" · "), "canh"]] : [])
                                .concat(b.length ? [["✓ Đã xác nhận số thực tế (không sửa số): " + b.map(function (x) { return x.HoTen + " — " + xnCua(x).LyDo + " (" + xnCua(x).Nguoi + ", " + xnCua(x).Ngay + ")"; }).join(" · ")]] : []); })()); },
        bhxh: function () { return [["Công thức: lương đóng bảo hiểm = E (cột E sheet lương chính thức) · người lao động 10,5% (8% + 1,5% + 1%) · đơn vị 21,5% (17,5% + 3% + 1%) · tổng nộp 32%."]]; },
        themgio: function (dong) { var l = dong.filter(function (x) { return x.K != null && Math.abs(so(x.K) - x.Tong) > 1; });
            return [["Công thức: lương giờ = lương CB ÷ 22 ngày ÷ 8 giờ (CTV: min(mức khoán, mức lương tối thiểu)) · thành tiền = giờ OT ngày thường × lương giờ × 1,5 + giờ OT cuối tuần × lương giờ × 2 · số giờ lấy từ Thống kê giờ công (sp_ThongKe_SoGioCongNhanVien)."]]
                .concat(l.length ? [["⚠ Khoản thêm giờ trên bảng lương (K) khác số tính theo giờ: " + l.map(function (x) { return x.HoTen + " (" + n0(so(x.K) - x.Tong) + ")"; }).join(", "), "canh"]] : []); },
        ctv: function (dong) { var am = dong.filter(function (x) { return so(g(x, "TongThucLanh")) < 0; }), k0 = dong.filter(function (x) { return !so(g(x, "MucTienCongKhoan")); });
            return [["Công thức: tổng cộng = mức khoán (theo ngày công nếu chấm công) + ngày nghỉ / tăng thêm · tổng thực lãnh = tổng cộng − tạm ứng / nghỉ. Danh sách: loại tại tháng là CTV / khoán tháng, có tiền trong tháng (lương khoán đã lưu)."]]
                .concat(am.length ? [["⚠ Thực lãnh âm (tạm ứng lớn hơn tổng cộng): " + am.map(function (x) { return g(x, "HoTen"); }).join(", "), "canh"]] : [], k0.length ? [["⚠ Chưa có mức khoán: " + k0.map(function (x) { return g(x, "HoTen"); }).join(", "), "canh"]] : []); },
        tongcp: function () { return [["Công thức: hạch toán lương 642/334 · bảo hiểm 3383 (BHXH 25,5%: NLĐ 8% + DN 17,5%), 3384 (BHYT 4,5%: 1,5% + 3%), 3386 (BHTN 2%: 1% + 1%) · tổng chi = lương chính thức (O) + tiền công CTV / thời vụ · thuế TNCN 3335."]]; },
        thoivu: function () { return [["Thời vụ / khoán theo đợt việc hoặc bảng lương dự án theo dự án (giờ / khối lượng × đơn giá) · thực nhận = tiền công + tăng thêm (±) · trả chuyển khoản."]]; },
        phong: function (dong) { var cp = dong.filter(function (x) { return x._nhom && /Chưa phân nhóm/.test(x.HoTen) && x.TongChi; });
            return [["Công thức: chi lương & PC & TUDA = O (trước tạm ứng lương) của nhân viên chính thức · chi CTV = tổng cộng tiền công CTV · % chi phí = tổng chi nhóm ÷ tổng chi · % chênh lệch = % chi thưởng − % chi phí. Nhóm = phòng ban gán vào nhóm chi phí (cùng công ty với trưởng nhóm)."]]
                .concat(cp.length ? [["⚠ Có chi phí chưa phân nhóm (phòng chưa gán nhóm / công ty khác): " + n0(cp[0].TongChi), "canh"]] : []); },
        giocong: function (dong) { var l = dong.filter(function (x) { return so(x.LechNgaySoVoiMayChamCong); }), sua = dong.filter(function (x) { return x.SoSua; }), bc = dong.filter(bcLech);
            return [["Nguồn: sp_ThongKe_SoGioCongNhanVien (đầu – cuối tháng, đơn vị đang lọc) · ngày làm = giờ công ÷ 8 · lệch = ngày làm − ngày chấm công máy · số đã sửa có lịch sử, giữ số gốc."]]
                .concat(l.length ? [["⚠ Lệch so với máy chấm công: " + l.length + " người", "canh"]] : [],
                        bc.length ? [["⚠ Ngày làm khác bảng công tháng (chấm công tại công ty): " + bc.map(function (x) { return x.HoTen + " " + so(x.TongSoNgayLamViec) + " / " + so(x.BcNgayCong); }).join(", ") + " — kiểm tra trước khi chốt lương (số lương không tự đổi).", "canh"]] : [],
                        [["Bảng công tháng: Nhân sự › Chấm công › Bảng công tháng (trưởng phòng / kế toán duyệt, ceo chốt). Trống = chưa tổng hợp tháng này."]], sua.length ? [["✎ Đã sửa số: " + sua.map(function (x) { return x.HoTen; }).join(", "), "canh"]] : []); },
        ot: function () { return [["Nguồn: sp_ThongKe_SoGioCongNhanVien · OT ngày thường tính hệ số 1,5, OT cuối tuần hệ số 2 (sheet Phụ cấp thêm giờ)."]]; },
        phieu: function (dong) { var am = dong.filter(function (x) { return so(x.ThucLanh) < 0; }); return [["Bấm tên để mở phiếu lương theo mẫu PHIEU-IN · thực lĩnh = tổng cộng − bảo hiểm, thuế − tạm ứng."]].concat(am.length ? [["⚠ Thực lĩnh âm: " + am.map(function (x) { return x.HoTen; }).join(", "), "canh"]] : []); },
        thang: function () { return [["Công thức: hệ số bậc n = hệ số bậc 1 × (1 + % tăng từ bậc 2)^(n − 1) · mức lương = hệ số × mức lương tối thiểu tại tháng · nâng bậc định kỳ 24–36 tháng (xem mục II)."], ["Ô nhập (nền vàng, viền xanh, ✎): «Bậc 1» và «% tăng từ bậc 2» của dòng Hệ số — sửa 1 trong 2 ô này, các ô còn lại tự tính: hệ số bậc n = Bậc 1 × (1 + % tăng từ bậc 2)^(n−1); mức lương = hệ số × mức lương tối thiểu tại kỳ. Trước khi lưu luôn hiện bảng xem trước (thang cũ → mới, người, quá trình bậc, tham số, bảng lương các tháng bị ảnh hưởng) để xác nhận."], ["Ô chữ đỏ = đã đổi theo một lần sửa thang (rê chuột xem cũ → mới, chuột phải xem lịch sử lần đổi). Sheet «Lương chính thức (NS 3341)» tô đỏ các ô E, F, H, M, O, Q tự tính lại theo thang."]]; },
        quatrinh: function (dong) { var cv = dong.filter(function (x) { return !x.ChucVuId; }); return [["Mức đóng = hệ số × mức lương cơ sở hiệu lực tại «từ tháng» · thâm niên cộng dồn các đợt làm việc · nhập / thêm dòng mới bằng «＋» (cạnh tên) hoặc dòng «＋ Thêm dòng quá trình» cuối sheet, hoặc nút «Nhập ÁP THÂM NIÊN»."]]
                .concat(cv.length ? [["⚠ Chức vụ chưa gắn danh mục: " + cv.length + " dòng — nhấp đúp ô Chức vụ để chọn", "canh"]] : []); },
        biendong: function (dong) { return [["Mọi tham số tính lương đều lưu theo NGÀY HIỆU LỰC (không ghi đè) và mọi lần sửa được ghi nhật ký (trước → sau, người, lúc) → bảng lương bất kỳ tháng nào tính lại đúng như lúc đó. Xem chế độ của 1 người tại ngày bất kỳ: hồ sơ → tab «Lương hằng tháng» → «Chế độ tại ngày»."]]; },
        min: function () { return [["Mức lương cơ sở (tối thiểu vùng I) theo thời kỳ — thêm / sửa trực tiếp như Excel; mức mới tự khép «đến ngày» của mức trước."]]; }
    };
    SHEET.forEach(function (s) { var f = CHU_THICH[s.k]; if (f) s.chuThich = function (dong) { var a = f(dong) || [], n = nghiN(dong); if (n) a.push(["ⓘ " + n + " người đã nghỉ việc (nhãn «đã nghỉ») — vẫn hiện vì có làm trong tháng này."]);
    SHEET.forEach(function (s) { var t = LIEN_KET[s.k]; if (!t) return; var f0 = s.chuThich; s.chuThich = function (dong, k) { var a = f0 ? f0(dong, k) || [] : []; a = a.concat([["🔗 " + t]]);
        if (s.k === "ns3341") { var ds = dsSaiCT(dong); if (ds.length) a.push(["⚠ " + ds.length + " ô không đúng công thức (góc tím, rê chuột xem chú thích): " + ds.slice(0, 10).map(function (z) { return z.x.HoTen + " " + z.ma + (z.k.mong != null ? " (đúng ra " + n0(z.k.mong) + ", đang " + n0(z.k.co) + ")" : "") + " — " + z.k.ly; }).join("; ") + (ds.length > 10 ? "; …" : "")]); }
        return a; }; });
                var th = dong.filter(function (x) { return x && x._traHo; }); if (th.length) a.push(["ⓘ " + th.length + " người thuộc đơn vị khác được đơn vị này chi trả tháng này: " + th.map(function (x) { return (x.HoTen || g(x, "HoTen")) + " (" + x._traHo + ")"; }).join(", "), "canh"]); var dc = Object.keys(dc0()).filter(function (k) { return k.indexOf(s.k + "\u0001") === 0; }).length; if (dc) a.push(["✎ " + dc + " ô đã sửa trên sheet (tô vàng, góc đỏ = comment; chuột phải xem lịch sử)", "canh"]); return a; }; });
    (function () { var i = SHEET.findIndex(function (x) { return x.k === "ctv"; }), p = SHEET.splice(i, 1)[0]; SHEET.splice(SHEET.findIndex(function (x) { return x.k === "ns3341"; }) + 1, 0, p); })();   // [01/12] Lương CTV ngay sau Lương chính thức
    // PHIEU-IN thuộc nhóm "Lương tháng" → đặt trước nhóm Thang lương
    (function () { var i = SHEET.findIndex(function (x) { return x.k === "phieu"; }), p = SHEET.splice(i, 1)[0], j = SHEET.findIndex(function (x) { return x.nhomTab; }); SHEET.splice(j < 0 ? SHEET.length : j, 0, p); })();
    var dang = null, loc = "", du = {};
    /* ---------- SỬA Ô CÓ ĐÁNH DẤU (HR_SOLUONG_DIEUCHINH): số gốc vẫn tính theo nguyên tắc; ô sửa tô vàng + góc đỏ, phục hồi được ---------- */
    var dc = {}, dcKy = null, ve = null; function dc0() { return dc; }
    /* [02/12] HOÀN TÁC (↶ / Ctrl+Z): mọi lần ghi ô (sl-dc-luu / sl-dc-phuchoi) và ghi dòng bảng lương (sl-ghibl GHI) đi qua goi() → nhớ trạng thái TRƯỚC
       để quay lại đúng bước đó (lần hoàn tác cũng lưu vết như một lần sửa / phục hồi). Ngăn xếp theo tháng, trong phiên làm việc. */
    var HT = [], HT_DANG = false;
    function htGhiTruoc(op, p) {
        if (HT_DANG) return;
        var k = ky(), ky0 = (p.Nam || k.nam) + "-" + (p.Thang || k.thang);
        if ((op === "sl-dc-luu" || op === "sl-dc-phuchoi") && p.Sheet && p.KhoaDong && p.Cot) {
            var o = dc[p.Sheet + "\u0001" + p.KhoaDong + "\u0001" + p.Cot];
            HT.push({ ky: ky0, loai: "o", khoa: { Sheet: p.Sheet, KhoaDong: p.KhoaDong, Cot: p.Cot }, truoc: o ? { GiaTriGoc: o.GiaTriGoc, GiaTriMoi: o.GiaTriMoi, TenCot: o.TenCot, LyDo: o.LyDo } : null, ten: (o && o.TenCot) || p.TenCot || p.Cot, luc: new Date() });
        } else if (op === "tv" && p.HanhDong === "DIDOI" && p.Dong) {   // [02/12] di dời: nhớ dự án cũ từng dòng
            var cu = p.Dong.map(function (q) { var xt2 = ((TV && TV.Dong) || []).filter(function (z) { return String(z.Id).toLowerCase() === String(q.Id).toLowerCase(); })[0]; return { Id: q.Id, DuAnId: xt2 ? xt2.DuAnId || null : null }; });
            HT.push({ ky: ky0, loai: "tvdd", cu: cu, ten: "di dời " + cu.length + " dòng thời vụ", luc: new Date() });
        } else if (op === "tv" && (p.HanhDong === "LUU" || p.HanhDong === "PHUCHOI_O") && p.Id) {   // [02/12] thời vụ: nhớ giá trị trước để ↶ hoàn tác
            var xt = ((TV && TV.Dong) || []).filter(function (z) { return String(z.Id).toLowerCase() === String(p.Id).toLowerCase(); })[0]; if (!xt) return;
            var ks = p.HanhDong === "PHUCHOI_O" ? [p.Truong] : Object.keys(p).filter(function (q) { return !/^(HanhDong|Id|Nam|Thang|LyDo|Nguon)$/.test(q); }), vals = {};
            ks.forEach(function (q) { vals[q] = xt[q] == null ? null : xt[q]; }); if (!ks.length) return;
            HT.push({ ky: ky0, loai: "tv", Id: p.Id, vals: vals, ten: (xt.HoTen || "dòng thời vụ") + " — " + ks.map(function (q) { return TV_TEN[q] || q; }).join(", "), luc: new Date() });
        } else if (op === "sl-ghibl" && p.HanhDong === "GHI" && p.NhanSuId) {
            var x = ((ve && ve.dong) || []).filter(function (z) { return String(g(z, "NhanSuId") || "").toLowerCase() === String(p.NhanSuId).toLowerCase(); })[0];
            HT.push({ ky: ky0, loai: "bl", ns: String(p.NhanSuId), ten: (x && x.HoTen) || "dòng bảng lương", luc: new Date() });
        } else return;
        if (HT.length > 200) HT.shift(); setTimeout(nutHT, 0);
    }
    function htCuaKy() { var k = ky(), kk = k.nam + "-" + k.thang; return HT.filter(function (h) { return h.ky === kk; }); }
    function nutHT() { var ds = htCuaKy(), h = ds[ds.length - 1]; $("#slHoanTac").prop("disabled", !h).attr("title", h ? "↶ Hoàn tác (Ctrl+Z): " + (h.loai === "bl" ? "lần ghi bảng lương — " : "ô ") + h.ten + " · " + h.luc.toLocaleTimeString("vi-VN") + " (" + ds.length + " bước)" : "Chưa có thao tác để hoàn tác"); }
    function hoanTac() {
        var hc = htCuaKy(); if (daChiKhoa() && !(hc.length && hc[hc.length - 1].loai === "tvdd")) return showErrorNotify(MSG_KHOA);   // di dời dự án (không đổi tiền) hoàn tác được cả tháng đã chi
        var ds = htCuaKy(), h = ds[ds.length - 1]; if (!h) return; HT.splice(HT.lastIndexOf(h), 1); HT_DANG = true;
        var xong = function (d) { HT_DANG = false; if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (d && d.Dong) napDc(d); else dcKy = null; kho = {}; taiDc().then(function () { mo(dang); }); nutHT(); if (w.showSuccessNotify) w.showSuccessNotify("Đã hoàn tác: " + h.ten + "."); };
        var loi = function (m) { HT_DANG = false; HT.push(h); nutHT(); showErrorNotify(m); };
        if (h.loai === "tvdd") return goi("tv", { HanhDong: "DIDOI", Dong: h.cu, LyDo: "Hoàn tác di dời (↶)" }).then(function (d) { HT_DANG = false; if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); kho = {}; mo(dang); nutHT(); if (w.showSuccessNotify) w.showSuccessNotify("Đã hoàn tác: " + h.ten + "."); }, loi);
        if (h.loai === "tv") return goi("tv", $.extend({ HanhDong: "LUU", Id: h.Id, LyDo: "Hoàn tác (↶)" }, h.vals)).then(function (d) { HT_DANG = false; if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); kho = {}; mo(dang); nutHT(); if (w.showSuccessNotify) w.showSuccessNotify("Đã hoàn tác: " + h.ten + "."); }, loi);
        if (h.loai === "o") {
            var p = h.truoc ? $.extend({ GiaTriGoc: h.truoc.GiaTriGoc, GiaTriMoi: h.truoc.GiaTriMoi, TenCot: h.truoc.TenCot, LyDo: "Hoàn tác — trả về: " + (h.truoc.LyDo || soDep(h.truoc.GiaTriMoi)) }, h.khoa) : $.extend({ LyDo: "Hoàn tác — trả về số theo công thức" }, h.khoa);
            return goi(h.truoc ? "sl-dc-luu" : "sl-dc-phuchoi", p).then(xong, loi);
        }
        goi("sl-ghibl", { HanhDong: "DS" }).then(function (d) {
            var l = ((d && d.LichSu) || (d && d.Dong) || []).filter(function (z) { return !z.DaPhucHoi && String(z.NhanSuId || "").toLowerCase() === h.ns.toLowerCase(); })[0];   // danh sách đã sắp mới nhất trước (Id là GUID — không sắp theo số)
            if (!l) return loi("Không thấy lần ghi để hoàn tác (có thể đã phục hồi).");
            return goi("sl-ghibl", { HanhDong: "PHUCHOI", Id: l.Id }).then(xong, loi);
        }, loi);
    }
    /* [02/12] ↺ MẶC ĐỊNH: CHỈ ô đang chọn trở về số theo công thức / mặc định (phục hồi từng dữ liệu, không phục hồi cả loạt) — lưu vết, hoàn tác được */
    function macDinhDong() {
        if (!ve || !chon) return showErrorNotify("Chọn ô cần trả về mặc định.");
        if (daChiKhoa()) return showErrorNotify(MSG_KHOA);
        var x = ve.dong[chon.r], c = ve.s.cot[chon.j]; if (!x || x._nhom || !c) return;
        if (ve.s.k === "thoivu") { if (!c.tv || !x.Id) return; if (TV.Khoa) return showErrorNotify(MSG_KHOA); var gT = tvGoc(x, c.tv); if (!x.Goc || !gT.khac) return w.showSuccessNotify ? w.showSuccessNotify("Ô đang theo giá trị gốc.") : null;
            if (!w.confirm("Trả ô «" + (TV_TEN[c.tv] || c.tv) + "» của " + x.HoTen + " về GỐC: " + (gT.hien || "(trống)") + "?\nLưu vết — hoàn tác được (↶).")) return; return tvGhi({ HanhDong: "PHUCHOI_O", Id: x.Id, Truong: c.tv, Lay: "goc" }, "Đã trả về gốc."); }
        var o = oDc(ve.s, c, chon.j, x, chon.r), ten = [x.HoTen || "", tenCot(ve.s, chon.j)].filter(Boolean).join(" — ");
        if (!o) return w.showSuccessNotify ? w.showSuccessNotify(ten + ": đang theo mặc định (chưa sửa tay).") : null;
        if (!w.confirm("Trả ô «" + ten + "» về MẶC ĐỊNH (số theo công thức)?\nĐang dùng: " + soDep(o.GiaTriMoi) + " → mặc định: " + soDep(giaTriGocO(ve.s, c, chon.j, x, chon.r, ve.dong)) + "\nLưu vết — hoàn tác được (↶).")) return;
        phucHoi({ Sheet: ve.s.k, KhoaDong: khoaDong(x, chon.r), Cot: khoaCot(c, chon.j), LyDo: "Trả ô về mặc định" });
    }
    $(document).on("click", "#slHoanTac", hoanTac).on("click", "#slMacDinh", macDinhDong)
        .on("keydown", function (e) { if ((e.ctrlKey || e.metaKey) && !e.shiftKey && (e.key === "z" || e.key === "Z") && !$(e.target).is("input, textarea, select, [contenteditable]") && $("#slThan").length) { e.preventDefault(); hoanTac(); } });
    function goi(op, them) { htGhiTruoc(op, them || {}); var k = ky(); return $.ajax({ url: "/Luong/TncnApi/" + op, type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify($.extend({ Nam: k.nam, Thang: k.thang }, them || {})) }).then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được."); }); }
    function napDc(d) { dc = {}; ((d && d.Dong) || []).forEach(function (o) { dc[o.Sheet + "\u0001" + o.KhoaDong + "\u0001" + o.Cot] = o; }); dcKy = ky().nam + "-" + ky().thang; demSua(); }
    function taiDc() { var k = ky().nam + "-" + ky().thang; if (dcKy === k) return $.Deferred().resolve().promise(); return goi("sl-dc-ds").then(napDc, function () { dc = {}; dcKy = k; demSua(); return $.Deferred().resolve(); }); }
    function khoaDong(x, i) { var v = x.Id || x.kh || x.MaNhanSu || x.NhanSuId || x.HoTen || x.nd || x.TuNgay; return String(v == null || v === "" ? "#" + i : v); }
    function khoaCot(c, j) { return typeof c.v === "string" ? c.v : "c" + j; }
    function oDc(s, c, j, x, i) { if (c && (c.khongSua || c.boQuaDc)) return null; return dc[s.k + "\u0001" + khoaDong(x, i) + "\u0001" + khoaCot(c, j)]; }
    var BO_DC = false;   // true = tính như chưa có ô sửa tay nào (số gốc) — để tô đỏ ô liên quan đã tự tính lại
    function giaTriGocO(s, c, j, x, i, tat) { var cu = BO_DC; BO_DC = true; try { return x && x._base ? giaTri(c, x._base, i, tat) : giaTri(c, x, i, tat); } finally { BO_DC = cu; } }
    function giaTriDc(s, c, j, x, i, tat) { var o = BO_DC ? null : oDc(s, c, j, x, i); if (!o) return giaTri(c, x, i, tat); return c.k === "chu" ? o.GiaTriMoi : (o.GiaTriMoi === "" || o.GiaTriMoi == null ? "" : Number(o.GiaTriMoi)); }
    // tên cột = tiêu đề lá (dựng lưới đầu cột có gộp ô), ghép với tiêu đề nhóm: "Phụ cấp › Xăng xe"
    function tenCot(s, j) {
        var luoi = [], d = s.dau || [];
        d.forEach(function (hang, r) { luoi[r] = luoi[r] || []; var cc = 0; hang.forEach(function (o) { while (luoi[r][cc]) cc++; for (var a = 0; a < (o[2] || 1); a++) for (var b = 0; b < (o[1] || 1); b++) { luoi[r + a] = luoi[r + a] || []; luoi[r + a][cc + b] = o[0]; } cc += o[1] || 1; }); });
        var ten = []; luoi.forEach(function (h) { var v = h && h[j]; if (v && ten[ten.length - 1] !== v) ten.push(v); });
        return ten.join(" › ") || cot(j);
    }
    function demSua() { var n = Object.keys(dc).length; $("#slSoSua").text(n || ""); $("#slSua").toggleClass("co-sua", n > 0); if (!$("#slDsSua").prop("hidden")) veDsSua(); }
    function soDep(v) { if (v == null || v === "") return "trống"; var n = Number(v); return isFinite(n) && /^-?[\d.]+$/.test(String(v)) ? n.toLocaleString("vi-VN", { maximumFractionDigits: 4 }) : String(v); }
    function veDsSua() {
        var ds = Object.keys(dc).map(function (k) { return dc[k]; });
        $("#slDsSuaThan").html(ds.length ? ds.map(function (o) {
            var sh = SHEET.filter(function (x) { return x.k === o.Sheet; })[0];
            return "<div class='sl-dssua__dong'><div><span class='gt'>" + E((sh ? sh.ten : o.Sheet) + " · " + (o.TenCot || o.Cot)) + ": <s>" + E(soDep(o.GiaTriGoc)) + "</s> → <b>" + E(soDep(o.GiaTriMoi)) + "</b> · " + (o.SoLan || 1) + " lần</span><small>💬 " + E(o.LyDo || "(chưa ghi chú)") + " · " + E(o.NguoiSua || "") + " · " + E(o.NgaySua || "") + "</small></div>" +
                "<button type='button' data-lsO='" + E(JSON.stringify({ Sheet: o.Sheet, KhoaDong: o.KhoaDong, Cot: o.Cot })) + "'><i class='fas fa-history' aria-hidden='true'></i> Lịch sử</button>" +
                "<button type='button' data-phuchoi='" + E(JSON.stringify({ Sheet: o.Sheet, KhoaDong: o.KhoaDong, Cot: o.Cot })) + "'><i class='fas fa-undo' aria-hidden='true'></i> Phục hồi</button></div>";
        }).join("") : "<div class='sl-dssua__trong'>Chưa có ô nào được sửa trong tháng " + ky().thang + "/" + ky().nam + ".</div>");

    }
    function giuCuon(f) { var $c = $("#slThan .sx-cuon"), t = $c.scrollTop(), l = $c.scrollLeft(); f(); $("#slThan .sx-cuon").scrollTop(t).scrollLeft(l); }
    /* [11/12 hình 44 «Mô tả smartbee»] sheet Lương chính thức: hàng thẻ số tổng (cộng đúng cột đã tính của bảng — khớp dòng Tổng cộng) + ghi chú chân bảng */
    function veThe44() {
        var $t = $("#slThan"); $t.children(".sl-the44, .sl-chu44").remove();
        if (!ve || !ve.s || ve.s.k !== "ns3341" || dang !== "ns3341") return;
        var s = ve.s, dong = (ve.dong || []).filter(function (x) { return !x._nhom; }), t = tongCot(s, dong), j = {};
        s.cot.forEach(function (c, i) { if (c.ma) j[c.ma] = i; });
        var v = function (m) { return n0(j[m] == null ? 0 : t[j[m]]) || "0"; };
        var the = [["fa-users", "Tổng nhân sự", dong.length.toLocaleString("vi-VN"), "người"], ["fa-coins", "Quỹ lương cơ bản", v("E"), "cột E"], ["fa-shield-alt", "Trích BH (NLĐ đóng)", v("F"), "cột F"],
                   ["fa-gift", "Tổng phụ cấp", v("L"), "cột L"], ["fa-layer-group", "Tổng lương CB & phụ cấp", v("M"), "cột M"], ["fa-hand-holding-usd", "Tạm ứng", v("P"), "cột P"], ["fa-wallet", "Thực chi", v("Q"), "cột Q"]];
        $t.prepend("<div class='sl-the44' role='list' aria-label='Tổng bảng lương tháng'>" + the.map(function (x, i) {
            return "<div class='sl-the44__o" + (i === 6 ? " is-chinh" : "") + "' role='listitem' title='" + E(x[1] + " — " + x[3]) + "'><i class='fas " + x[0] + "' aria-hidden='true'></i><div><small>" + E(x[1]) + "</small><b>" + E(x[2]) + "</b></div></div>"; }).join("") + "</div>");
        $t.append("<div class='sl-chu44'><b>Ghi chú:</b> trừ bảo hiểm NLĐ 10,5% = BHXH 8% + BHYT 1,5% + BHTN 1% · phụ cấp gồm cơm trưa, xăng xe, thêm giờ, mừng sinh nhật và các khoản phụ cấp khoán (nếu có) · thẻ số cộng theo bộ lọc đang chọn.</div>");
    }
    function veLai() { if (!ve || ve.s.k !== dang) return mo(dang); giuCuon(function () { $("#slThan").toggleClass("co-truoc-khung", !!ve.s.truoc).html((ve.s.truoc ? truocBoc(ve.s.truoc(ve.dong)) : "") + "<div class='sx-cuon" + (ve.s.truoc ? " co-truoc" : "") + "'>" + veBang(ve.s, ve.dong) + "</div>"); /* [02/12] giữ khối phía trên (lọc nhanh…) khi vẽ lại */ $("#slThan td.sx-c").each(function () { if (!this.title && this.scrollWidth > this.clientWidth) this.title = this.textContent; }); tomTatLoc(); datLaiChon(); capNhatNutKiemTra(); nutNguonDoi(); veThe44(); }); }
    /* ===== [01/12] KIỂM TRA LIÊN KẾT + GỢI Ý + KHẮC PHỤC (sheet «Lương chính thức (NS 3341)») =====
       Mỗi dòng: (1) số SỐNG (theo công thức / liên kết, gồm ô sửa tay) khác số ĐANG LƯU trong bảng lương → liệt kê;
       (2) kiểm chuỗi công thức F, H, L, M, O, Q trên số sống. Gợi ý: ô công thức sửa tay lệch công thức → «Về số theo công thức» (phục hồi ô);
       chuỗi khớp + có lệch số lưu + dòng chưa duyệt → «Khắc phục: ghi vào bảng lương» (sl-ghibl, lưu bản gốc, phục hồi được). */
    var COT_LUU = [["E", "Lương CB", function (x) { return so(x.LuongCoBan); }], ["F", "Trừ BH NLĐ", function (x) { return so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn); }], ["G", "Ngày công", function (x) { return so(x.SoCong); }],
        ["H", "Lương thực lĩnh", function (x) { return so(x.LcbThucLanh); }], ["I", "Cơm trưa", function (x) { return so(x.PcAnTrua); }], ["J", "Xăng xe", function (x) { return so(x.PcXangXe); }],
        ["K", "Thêm giờ / khác", function (x) { return so(x.TienOtBangLuong) + so(x.ThuongKhac); }], ["N", "Tạm ứng dự án", function (x) { return so(x.TamUngDuAn); }],
        ["P", "Tạm ứng lương", function (x) { return so(x.TamUng); }], ["Q", "Thực nhận", function (x) { return so(x.ThucLanh); }]];
    function oSuaNS(x, ma) { var s = SHEET_K.ns3341, j = s._ma[ma]; return dc["ns3341\u0001" + khoaDong(x, -1) + "\u0001" + khoaCot(s.cot[j], j)]; }
    function kiemTraDong(x) {
        var v = {}; "EFGHIJKLMNOPQ".split("").forEach(function (m) { v[m] = ns(x, m); });
        var j5 = so(x.SoCongChuan), tk = so(x.ThueTncn) + so(x.KhauTruKhac);
        var ct = [["F", "E × " + ptTL(tl().nld) + " (nghỉ ≥ 14 ngày → 0)", khongDongBH(x) ? 0 : Math.round(v.E * tl().nld)], ["H", "E ÷ J5 × G − F", Math.round(j5 > 0 ? v.E / j5 * v.G : v.E) - v.F], ["L", "I + J + K", v.I + v.J + v.K],
                  ["M", "H + L", v.H + v.L], ["O", "M + N", v.M + v.N], ["Q", "O − P − thuế − khấu trừ khác", v.O - v.P - tk]]
            .map(function (z) { return { ma: z[0], ct: z[1], mong: z[2], co: v[z[0]], ok: Math.abs(v[z[0]] - z[2]) <= 1, sua: oSuaNS(x, z[0]) }; });
        var kE = kiemNS(x, "E"); if (kE) ct.unshift({ ma: "E", ct: "Lương CB theo Quá trình thâm niên" + (kE.mong == null ? " (chưa có giai đoạn)" : ""), mong: kE.mong == null ? v.E : kE.mong, co: v.E, ok: kE.mong == null, sua: oSuaNS(x, "E"), canh: kE.mong == null ? kE.ly : null });
        var lech = COT_LUU.map(function (c) { return { ma: c[0], ten: c[1], luu: c[2](x), song: v[c[0]] }; }).filter(function (z) { return Math.abs(z.luu - z.song) > 1; });
        return { x: x, v: v, ct: ct, lech: lech, khop: ct.every(function (z) { return z.ok; }), khoa: khoaLuu(x), saiCT: dsSaiCT([x]).length };
    }
    /* [01/12] Ô KHÔNG ĐÚNG CÔNG THỨC: so số đang hiện với công thức tính từ chính các ô nguồn của dòng → đánh dấu góc tím + chú thích (đúng ra, lý do) */
    var CT_NS = { E: "E = «Lương CB (E)» Quá trình thâm niên (giai đoạn hiệu lực cuối tháng)", F: "F = 'Trích nộp bảo hiểm'!Cộng NLĐ = E × 10,5% (nghỉ không lương ≥ 14 ngày → 0)", H: "H = E ÷ J5 × G − F", L: "L = I + J + K", M: "M = H + L", O: "O = M + N", Q: "Q = O − P − thuế TNCN − khấu trừ khác" };
    function kiemNS(x, ma) {
        if (!x || x._nhom || !CT_NS[ma]) return null; var v = function (m) { return ns(x, m); }, mong, j5 = so(x.SoCongChuan);
        if (ma === "E") { var gd = gdTai(x), ctE = NGUON_E === "thang" ? "E = mức Thang bảng lương (chức vụ / VTVL · bậc × Lmin)" : CT_NS.E; mong = eNguon(gd);
            if (mong == null) return QTM.ky ? { sai: true, ct: ctE, mong: null, ly: gd ? "chức vụ chưa gắn thang bảng lương — đang dùng số đã lưu" : "chưa có giai đoạn Lương CB trong Quá trình thâm niên — đang dùng số đã lưu" } : null;
            var coE = ns(x, "E"); if (Math.abs(coE - mong) <= 1) return null;
            return { sai: true, ct: ctE, mong: mong, co: coE, ly: daChiKhoa() ? "tháng ĐÃ CHI TRẢ — giữ số thực chi, không thay đổi (chỉ đánh dấu khác liên kết)" : khoaLuu(x) ? "dòng bảng lương đã duyệt / chốt — giữ số đã lưu" : "khác nguồn liên kết" }; }
        else mong = ma === "F" ? (daChiKhoa() || khoaLuu(x) ? (khongDongBH(x) ? 0 : Math.round(v("E") * tl().nld)) : Math.round(oGT("bhxh", x, "NLD"))) : ma === "H" ? Math.round(j5 > 0 ? v("E") / j5 * v("G") : v("E")) - v("F") : ma === "L" ? v("I") + v("J") + v("K")
            : ma === "M" ? v("H") + v("L") : ma === "O" ? v("M") + v("N") : v("O") - v("P") - so(x.ThueTncn) - so(x.KhauTruKhac);
        var co = v(ma); if (Math.abs(co - mong) <= 1) return null;
        var o = oSuaNS(x, ma);
        if (ma === "F" && giuBH(x) && !daChiKhoa()) return null;
        if (daChiKhoa() || khoaLuu(x)) return { sai: true, ct: CT_NS[ma], mong: mong, co: co, ly: "tháng ĐÃ CHI TRẢ / dòng đã chốt — giữ giá trị thực tế đã chi, không thay đổi" + (ma === "F" && giuBH(x) ? " (đã quyết định giữ đóng BH dù nghỉ ≥ 14 ngày)" : "") };
        return { sai: true, ct: CT_NS[ma], mong: mong, co: co, ly: o ? "số sửa tay — " + (o.LyDo || "chưa ghi chú") + " (" + (o.NguoiSua || "") + " " + (o.NgaySua || "") + ")" : khoaLuu(x) ? "dòng bảng lương đã duyệt / chốt — giữ số đã lưu" : "số đã lưu trong bảng lương khác công thức" };
    }
    // [01/12] ghi nhận lương dưới mức sàn (HR_LUONG_GHINHAN_DUOISAN qua ns-donvi): giai đoạn phủ ngày cuối tháng đang xem
    function ghiNhanSan(x) {
        var id = String(g(x, "NhanSuId") || "").toLowerCase(); if (!id) return null; var n = (DV.ns || []).filter(function (z) { return String(z.Id).toLowerCase() === id; })[0]; if (!n || !n.GhiNhanSan) return null;
        var ds = typeof n.GhiNhanSan === "string" ? JSON.parse(n.GhiNhanSan) : n.GhiNhanSan, k = ky(), cuoi = k.nam + "-" + ("0" + k.thang).slice(-2) + "-" + ("0" + new Date(k.nam, k.thang, 0).getDate()).slice(-2);
        return (ds || []).filter(function (z) { return String(z.TuNgay).slice(0, 10) <= cuoi && (!z.DenNgay || String(z.DenNgay).slice(0, 10) >= cuoi); })[0] || null;
    }
    function laLinhHoat(x) { var id = String(g(x, "NhanSuId") || "").toLowerCase(); return !!id && (DV.ns || []).some(function (n) { return n.LinhHoat && String(n.Id).toLowerCase() === id; }); }
    /* [01/12] DƯỚI MỨC SÀN (định nghĩa thống nhất của người dùng): MỨC LƯƠNG THỰC LĨNH < MỨC LƯƠNG CƠ BẢN
       • thực lĩnh = «Tổng lương và phụ cấp thực lĩnh» (M = H + I + J + K)
       • lương cơ bản = mức Thang bảng lương (VTVL · bậc × Lmin của giai đoạn), không thấp hơn Lmin — theo ngày công (× G ÷ J5) */
    function kiemSan(x) {
        if (!x || x._nhom) return null; var gd = gdTai(x); if (!gd) return null; var e = ns(x, "E"), m = ns(x, "M");
        if (laLinhHoat(x)) return { info: true, ly: "Lương linh hoạt (theo quyết định) — không áp mức sàn" };
        if (e === 0 && so(gd.LuongCB) === 0) return { info: true, ly: "Không hưởng lương — Lương CB (E) = 0 theo Quá trình thâm niên (ghi nhận, không cảnh báo)" };
        var th = gd.LuongThang != null ? so(gd.LuongThang) : 0, lm = so(gd.LminThang), cb = Math.max(th, lm), j5 = j5Cua(x), g0 = ns(x, "G");
        var san = Math.round(cb * (j5 > 0 && g0 < j5 ? g0 / j5 : 1));
        if (san && m < san - 1) {
            var gn = ghiNhanSan(x); if (gn) return { info: true, ly: "Đã GHI NHẬN chênh lệch (không đổi): thực lĩnh " + n0(m) + " < lương cơ bản " + n0(san) + " — " + (gn.LyDo || "") + " · " + (gn.NguoiTao || "") + " " + (gn.NgayTao || "") };
            return { canh: true, san: san, th: th, lm: lm, ly: "thực lĩnh (M) " + n0(m) + " < lương cơ bản " + n0(san) + " (" + (gd.TenVTVL || gd.MaVTVL || "thang") + " · bậc " + (gd.BacThang || 1) + " × " + n0(lm) + (g0 < j5 ? " × " + g0 + "/" + j5 + " ngày công" : "") + ")" };
        }
        if (e < cb - 1) return { info: true, ly: "Mức lương E " + n0(e) + " thấp hơn mức thang " + n0(cb) + " nhưng thực lĩnh " + n0(m) + " ≥ lương cơ bản — không tính dưới mức sàn" };
        var luat = so(gd.LminLuat); if (luat && lm && lm < luat - 1 && e < luat - 1) return { info: true, ly: "Diễn biến lương giai đoạn " + ngayVN(gd.TuNgay) + " còn áp Lmin " + n0(lm) + "; Lmin theo luật " + n0(luat) + " — chưa áp, không truy lĩnh" };
        return null;
    }
    function moTaSan(k) { return k.info ? "ℹ " + k.ly : "⚠ DƯỚI MỨC SÀN — " + k.ly + "\nĐề xuất: (a) điều chỉnh thang (Bậc 1 / % tăng từ bậc 2) cho đúng thực tế, hoặc (b) xếp lại bậc / nâng Lương CB ở Quá trình thâm niên."; }
    function moTaSaiCT(k) { return "⚠ KHÔNG ĐÚNG CÔNG THỨC — " + k.ct + (k.mong != null ? "\nĐúng ra: " + n0(k.mong) + " · đang: " + n0(k.co) + " (chênh " + n0(k.co - k.mong) + ")" : "") + "\nLý do: " + k.ly + "\nChuột phải: kiểm tra & khắc phục."; }
    function dsSaiCT(dong) { var out = []; if (!SHEET_K.ns3341) return out; (dong || []).forEach(function (x) { Object.keys(CT_NS).forEach(function (m) { var k = kiemNS(x, m); if (k) out.push({ x: x, ma: m, k: k }); }); }); return out; }
    function dongCanXem() { return ve && ve.s.k === "ns3341" ? ve.dong.map(kiemTraDong).filter(function (k) { return k.lech.length || !k.khop || k.saiCT || (kiemSan(k.x) || {}).canh; }) : []; }
    // [01/12] tóm tắt rà soát tháng đang xem (sheet Lương chính thức) → lưu để đánh dấu ⚠ ở ô chọn tháng
    function tomTatThang(dong) {
        var t = { sai: 0, san: 0, lech: 0, nguoi: 0, ds: [] };
        (dong || []).forEach(function (x) { if (x._nhom) return; var k = kiemTraDong(x), ks = kiemSan(x), sct = dsSaiCT([x]).length, co = false;
            if (sct) { t.sai += sct; co = true; } if (ks && ks.canh) { t.san++; co = true; } if (k.lech.length) { t.lech += k.lech.length; co = true; }
            if (co) { t.nguoi++; t.ds.push(x.HoTen + (sct ? " · " + sct + " ô sai công thức" : "") + (ks && ks.canh ? " · dưới mức sàn" : "") + (k.lech.length ? " · lệch số lưu " + k.lech.map(function (z) { return z.ma; }).join("") : "")); } });
        return t;
    }
    /* ===== [01/12] KỲ LƯƠNG ĐÃ CHI TRẢ: khoá số liệu thực tế (vẫn hiện cảnh báo) · tháng chưa chi: «Xác nhận chi trả» · chỉ ceo: «Mở khoá sửa» / «Khoá lại» ===== */
    var KY_CT = { nam: null, ky: {}, laCeo: false };
    function napKyChiTra(lai) {
        var nam = ky().nam; if (!lai && KY_CT.nam === nam) { veNutChiTra(); return $.Deferred().resolve().promise(); }
        return goi("sl-chitra-ds", { HanhDong: "DS", Nam: nam, Thang: null }).then(function (d) {
            KY_CT = { nam: nam, ky: {}, laCeo: !!(d && d.LaCeo) }; ((d && d.Ky) || []).forEach(function (z) { KY_CT.ky[+z.Thang] = z; }); veNutChiTra(); danhDauThang(); $("[data-gd='saochep']").prop("hidden", !KY_CT.laCeo);   // [02/12] chỉ ceo thấy «Sao chép sang giai đoạn mới»
        }, function () { KY_CT = { nam: nam, ky: {}, laCeo: false }; veNutChiTra(); });
    }
    function kyHienTai() { return KY_CT.nam === ky().nam ? KY_CT.ky[ky().thang] || null : null; }
    function daChiKhoa() { var z = kyHienTai(); return !!(z && +z.TrangThai === 1); }
    var MSG_KHOA = "Tháng đã chi trả — số liệu thực tế đã khoá (không sửa / phục hồi / khắc phục; cảnh báo vẫn hiện). Chỉ ceo mới mở khoá sửa được.";
    /* ===== [02/12] QUY TRÌNH DUYỆT LƯƠNG + MỞ KHOÁ (ld / ld-ds — luong_trinhduyet_02-12.sql) =====
       Người lập: Trình duyệt → người duyệt (ceo + ủy quyền) nhận nhắc việc + thư có nút mở thẳng Sổ lương → Phê duyệt / Trả lại (lý do) → người trình nhận thông báo.
       Mở khoá tháng đã duyệt / đã chi = đề nghị cùng quy trình. ceo: thao tác thực hiện ngay. Mỗi nút ghi rõ thẩm quyền tiếp theo. */
    var LD = { key: null, d: null, moSau: /[?&]duyet=1/.test(location.search) };
    function napDuyet(lai) {
        var k = ky(), key = k.nam + "-" + k.thang; if (!lai && LD.key === key && LD.d) return $.Deferred().resolve(LD.d).promise();
        return goi("ld-ds", { HanhDong: "DS" }).then(function (d) { LD = { key: key, d: d, moSau: LD.moSau }; veNutChiTra(); if (LD.moSau) { LD.moSau = false; moDuyet(); } return d; }, function () { LD = { key: key, d: null, moSau: false }; });
    }
    function tenND(d) { return ((d && d.NguoiDuyet) || []).filter(function (x) { return x.IsActive; }).map(function (x) { return x.UserName + (x.HoTen ? " (" + x.HoTen + ")" : ""); }).join(", "); }
    function luotCho(d, loai) { return ((d && d.Luot) || []).filter(function (x) { return x.TrangThai === "CHO" && (!loai || x.Loai === loai); })[0]; }
    function veDuyet() {
        var d = LD.d, k = ky(); if (!d || LD.key !== k.nam + "-" + k.thang) { napDuyet(); return ""; }
        var nd = tenND(d), cho = luotCho(d), cuoi = (d.Luot || [])[0], h = "", nut = function (hd, chu, lop, tt, icon) { var chiIcon = hd === "MOKHOA"; return "<button type='button' class='sl-nut " + (lop || "") + "' data-ld='" + hd + "' title='" + E((chiIcon ? chu + " — " : "") + tt) + "' aria-label='" + E(chu) + "'><i class='fas fa-" + icon + "' aria-hidden='true'></i><span" + (chiIcon ? " class='sl-an'" : "") + ">" + chu + "</span></button>"; };   // [02/12] mở khoá: chỉ icon
        if (cho) {
            var mk = cho.Loai === "MOKHOA";
            h += "<span class='sl-ctnhan is-cho' title='" + E((mk ? "Đề nghị mở khoá" : "Trình duyệt") + " bởi " + cho.NguoiTrinh + " lúc " + cho.NgayTrinh + (cho.GhiChu ? "\nGhi chú: " + cho.GhiChu : "") + "\nThẩm quyền tiếp theo: người duyệt — " + nd) + "'>⏳ " + (mk ? "Chờ duyệt mở khoá" : "Chờ duyệt") + " · " + E(cho.NguoiTrinh) + "</span>";
            if (d.LaNguoiDuyet) h += nut("DUYET", mk ? "Duyệt mở khoá" : "Phê duyệt", "is-xanhd", "Bạn là người duyệt. Phê duyệt → " + (mk ? "tháng mở sửa, người lập sửa rồi trình lại." : "bảng lương chốt (khoá sửa), thông báo người trình; tiếp theo kế toán chi lương → Xác nhận chi trả."), "check") +
                                     nut("TRALAI", mk ? "Từ chối" : "Trả lại", "is-cam", "Bạn là người duyệt. Trả lại kèm lý do → người trình (" + cho.NguoiTrinh + ") nhận thông báo, kiểm tra khắc phục rồi trình lại.", "undo");
            if (cho.NguoiTrinh === d.Toi || d.LaNguoiDuyet) h += nut("HUY", "Huỷ", "", "Huỷ lượt " + (mk ? "đề nghị" : "trình") + " đang chờ.", "times");
        } else if (d.DaChi) {
            if (!d.LaCeo) h += nut("MOKHOA", "Đề nghị mở khoá", "is-cam", "Tháng đã chi trả (khoá). Gửi đề nghị mở khoá (ghi lý do) → người duyệt: " + nd + " — duyệt xong mới sửa được.", "lock-open");
        } else if (d.DaDuyet) {
            h += "<span class='sl-ctnhan is-duyet' title='" + E("Phê duyệt: " + (cuoi && cuoi.NguoiXuLy || "") + " " + (cuoi && cuoi.NgayXuLy || "") + (cuoi && cuoi.LyDo ? "\n" + cuoi.LyDo : "") + "\nThẩm quyền tiếp theo: kế toán chi lương theo bảng đã duyệt → «Xác nhận chi trả».") + "'>✅ Đã duyệt · " + E(cuoi && cuoi.NguoiXuLy || "") + "</span>";
            h += nut("MOKHOA", d.LaCeo ? "Mở khoá (ceo)" : "Đề nghị mở khoá", "", d.LaCeo ? "ceo: mở lại để sửa ngay (không qua quy trình, lưu vết)." : "Bảng lương đã duyệt (khoá sửa). Gửi đề nghị mở khoá (lý do) → người duyệt: " + nd + ".", "lock-open");
        } else if (DUKIEN[k.nam + "-" + k.thang]) {
            h += "";   // [02/12] tháng dự kiến: gộp vào cụm «🧮 Dự kiến → Lưu bảng lương» (veNutChiTra), không nhãn riêng
        } else {
            if (cuoi && cuoi.TrangThai === "TRALAI") h += "<span class='sl-ctnhan is-tralai' title='" + E("Trả lại bởi " + cuoi.NguoiXuLy + " lúc " + cuoi.NgayXuLy + "\nLý do: " + (cuoi.LyDo || "") + "\nThẩm quyền tiếp theo: người lập kiểm tra khắc phục → Trình duyệt lại.") + "'>↩ Bị trả lại: " + E((cuoi.LyDo || "").slice(0, 40)) + "</span>";
            h += nut("TRINH", d.LaCeo ? "Duyệt ngay (ceo)" : (cuoi && cuoi.TrangThai === "TRALAI" ? "Trình duyệt lại" : "Trình duyệt"), "is-xanhd",
                     d.LaCeo ? "ceo: duyệt bảng lương tháng ngay, không qua quy trình (lưu vết)." : "Rà soát xong số liệu tháng → trình người duyệt: " + nd + ". Người duyệt nhận nhắc việc + thư (có nút mở thẳng Sổ lương) để Phê duyệt / Trả lại.", "paper-plane");
        }
        return h + "<button type='button' class='sl-nut' data-ld='XEM' title='Duyệt lương — quy trình duyệt tháng: các lượt trình / duyệt, thư đã gửi, người duyệt (quản lý, lịch sử, phục hồi).' aria-label='Duyệt lương'><i class='fas fa-user-check' aria-hidden='true'></i><span class='sl-an'>Duyệt lương</span></button>";
    }
    function ldGhi(p, xong) {
        return goi("ld", p).then(function (d) {
            if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi / không gửi thông báo, thư thật.");
            var truoc = !!(LD.d && LD.d.DaDuyet); LD.d = d; LD.key = ky().nam + "-" + ky().thang; if (w.showSuccessNotify) w.showSuccessNotify(xong);
            if (d && d.DaDuyet && !truoc) PL_TU = true;   // [02/12] vừa được duyệt → tự gửi phiếu lương từng người
            napKyChiTra(true).then(function () { kho = {}; if (PL_TU) { PL_CHO = true; return mo("phieu"); } mo(dang); });
        }, function (m) { showErrorNotify(m); });
    }
    function ldLam(hd) {
        var d = LD.d || {}, k = ky(), cho = luotCho(d), t = k.thang + "/" + k.nam, gc = null;
        if (hd === "XEM") return moDuyet();
        if (hd === "TRINH") {
            if (d.LaCeo) { if (!w.confirm("ceo duyệt NGAY bảng lương tháng " + t + " (không qua quy trình)?\nSau khi duyệt: bảng lương chốt, khoá sửa; kế toán chi lương rồi Xác nhận chi trả.")) return; }
            else { gc = w.prompt("Trình duyệt bảng lương tháng " + t + " → người duyệt: " + tenND(d) + ".\nGhi chú cho người duyệt (tuỳ chọn):", "Đã rà soát số liệu tháng " + t); if (gc === null) return; }
            return ldGhi({ HanhDong: "TRINH", GhiChu: gc }, d.LaCeo ? "Đã duyệt bảng lương tháng " + t + "." : "Đã trình — người duyệt đã nhận thông báo và thư.");
        }
        if (hd === "MOKHOA") {
            gc = w.prompt((d.LaCeo ? "ceo mở khoá NGAY" : "Đề nghị mở khoá") + " lương tháng " + t + ".\nLý do (bắt buộc — lưu vết):", ""); if (gc === null) return; if (!$.trim(gc)) return showErrorNotify("Cần ghi lý do.");
            return ldGhi({ HanhDong: "MOKHOA", GhiChu: $.trim(gc) }, d.LaCeo ? "Đã mở khoá tháng " + t + "." : "Đã gửi đề nghị mở khoá — chờ người duyệt.");
        }
        if (!cho) return;
        if (hd === "DUYET") { gc = w.prompt((cho.Loai === "MOKHOA" ? "Duyệt MỞ KHOÁ" : "PHÊ DUYỆT bảng lương") + " tháng " + t + " (" + cho.NguoiTrinh + " trình).\nGhi chú (tuỳ chọn):", ""); if (gc === null) return; return ldGhi({ HanhDong: "DUYET", Id: cho.Id, GhiChu: gc }, "Đã phê duyệt — người trình đã nhận thông báo."); }
        if (hd === "TRALAI") { gc = w.prompt("Trả lại cho " + cho.NguoiTrinh + " — lý do (bắt buộc, người lập dựa vào đây để khắc phục):", ""); if (gc === null) return; if (!$.trim(gc)) return showErrorNotify("Cần ghi lý do trả lại."); return ldGhi({ HanhDong: "TRALAI", Id: cho.Id, GhiChu: $.trim(gc) }, "Đã trả lại — người trình đã nhận thông báo."); }
        if (hd === "HUY") { if (!w.confirm("Huỷ lượt đang chờ duyệt?")) return; return ldGhi({ HanhDong: "HUY", Id: cho.Id }, "Đã huỷ lượt chờ duyệt."); }
    }
    $(document).on("click", "#slChiTra [data-ld], .ld-khung [data-ld]", function () { var hd = this.getAttribute("data-ld"); $(".ld-khung").closest(".k-window-content").each(function () { var kw = $(this).data("kendoWindow"); if (kw && hd !== "XEM") kw.close(); }); ldLam(hd); });
    var TEN_TT = { CHO: "⏳ chờ duyệt", DADUYET: "✅ đã duyệt", TRALAI: "↩ trả lại", HUY: "✕ huỷ" };
    function moDuyet() {
        napDuyet(true).then(function (d) {
            if (!d) return; var k = ky(), cho = luotCho(d);
            var tom = function (j) { try { var o = JSON.parse(j || "{}"); return "NV " + (o.SoNV || 0) + " người · " + n0(o.TongNV) + " · CTV " + (o.SoCTV || 0) + " · " + n0(o.TongCTV); } catch (e) { return ""; } };
            var h = "<div class='tbl-ad ld-khung'><p>Bảng lương tháng <b>" + k.thang + "/" + k.nam + "</b>: " + (d.DaChi ? "🔒 đã chi trả" : d.DaDuyet ? "✅ đã duyệt" : cho ? "⏳ đang chờ duyệt" : "📝 chưa duyệt") +
                ". Người duyệt: <b>" + E(tenND(d)) + "</b>" + (d.LaNguoiDuyet ? " — <i>bạn có quyền duyệt</i>" : "") + ". Thư không có email riêng / hồ sơ gửi về <b>" + E(d.EmailMacDinh || "") + "</b>.</p>" +
                "<div class='tbl-ad__goiy'>" + veDuyet().replace(/<button type='button' class='sl-nut' data-ld='XEM'[\s\S]*?<\/button>/, "") + "</div>" +
                ((d.ChoToi || []).length && d.LaNguoiDuyet ? "<h6>Đang chờ bạn duyệt (mọi tháng)</h6><ul>" + d.ChoToi.map(function (x) { return "<li><a href='?sbph=" + encodeURIComponent($r.attr("data-sbph") || "ketoan") + "&sheet=ns3341&nam=" + x.Nam + "&thang=" + x.Thang + "&duyet=1'>" + (x.Loai === "MOKHOA" ? "Mở khoá" : "Duyệt") + " tháng " + x.Thang + "/" + x.Nam + "</a>" + (x.TenDonVi ? " · <b>" + E(x.TenDonVi) + "</b>" : "") + " — " + E(x.NguoiTrinh) + " · " + E(x.NgayTrinh) + (x.GhiChu ? " · " + E(x.GhiChu) : "") + "</li>"; }).join("") + "</ul>" : "") +
                "<h6>Các lượt trình / duyệt tháng này</h6>" + ((d.Luot || []).length ? "<table class='tbl-ad__b'><thead><tr><th>Loại</th><th>Trạng thái</th><th>Người trình · lúc</th><th>Tóm tắt</th><th>Người xử lý · lúc</th><th>Ghi chú / lý do</th></tr></thead><tbody>" +
                d.Luot.map(function (x) { return "<tr><td>" + (x.Loai === "MOKHOA" ? "Mở khoá" : "Duyệt lương") + "</td><td>" + (TEN_TT[x.TrangThai] || x.TrangThai) + (x.TuDong ? " (ceo trực tiếp)" : "") + "</td><td>" + E(x.NguoiTrinh || "") + " · " + E(x.NgayTrinh || "") + "</td><td>" + E(tom(x.TomTat)) + "</td><td>" + E(x.NguoiXuLy || "") + " · " + E(x.NgayXuLy || "") + "</td><td>" + E([x.GhiChu, x.LyDo].filter(Boolean).join(" → ")) + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Chưa có lượt nào.</p>") +
                ((d.ThuGanDay || []).length ? "<h6>Thư đã gửi</h6><table class='tbl-ad__b'><thead><tr><th>Người nhận</th><th>Email</th><th>Tiêu đề</th><th>Kết quả</th><th>Lúc</th></tr></thead><tbody>" + d.ThuGanDay.map(function (x) { return "<tr><td>" + E(x.NguoiNhan || "") + "</td><td>" + E(x.Den) + "</td><td>" + E(x.TieuDe) + "</td><td>" + (x.TrangThai === "DAGUI" ? "✓ đã gửi" : x.TrangThai === "LOI" ? "<span class='do' title='" + E(x.Loi || "") + "'>✗ lỗi</span>" : "chờ") + "</td><td>" + E(x.NgayTao) + "</td></tr>"; }).join("") + "</tbody></table>" : "") + "</div>";
            hopThoai("Duyệt lương tháng " + k.thang + "/" + k.nam, h, [["Người duyệt…", function () { moNguoiDuyet(); return false; }], ["Đóng"]]);
        });
    }
    /* quản lý người duyệt (cũng mở từ Quản lý nhân sự): thêm / sửa / ngừng / xoá, email riêng, email mặc định, lịch sử + phục hồi theo lần */
    function moNguoiDuyet() { if (w.sbNguoiDuyetLuong) w.sbNguoiDuyetLuong.mo(); }
    /* ===== [02/12] «LƯU CẬP NHẬT»: rà soát MỌI thay đổi chờ lưu của tháng (mọi sheet đều quy về bảng lương + quá trình) rồi lưu một lần.
       Gồm: (1) đồng bộ Quá trình thâm niên ↔ khoán ↔ hồ sơ (qt-dongbo); (2) dòng bảng lương chính thức có số liên kết / công thức khác số đang lưu
       (gồm tạm ứng dự án mặc định, BH, Lương CB…) — ghi qua sl-ghibl (lưu bản gốc, phục hồi theo lần); (3) ô sửa tay có số liên kết đổi → chọn riêng.
       Mỗi sheet vẫn lưu từng ô như cũ; nút này để rà soát tổng thể trước khi trình duyệt. Tháng đã duyệt / đã chi: chỉ xem. */
    var LUU_CHO = false;
    function soLuuCN() { var k = ky(), db = DB_QT[k.nam + "-" + k.thang], n = 0; if (db && typeof db === "object") n += +($("#slDongBoQT .sl-dbso").text() || 0);
        if (ve && ve.s.k === "ns3341") n += dongCanXem().filter(function (z) { return z.khop && z.lech.length && !z.khoa; }).length; return n + NGUON_DOI.length; }
    function nutLuuCN() {
        var $b = $("#slLuuCN"); if (!$b.length) $b = $("<button type='button' class='sl-nut' id='slLuuCN' title='Lưu — tháng dự kiến: lưu bảng lương tháng theo công thức; tháng đã có bảng lương: rà soát mọi thay đổi chờ lưu trên tất cả sheet (bảng lương, tạm ứng, BH, đồng bộ quá trình, ô sửa tay có số liên kết đổi) rồi lưu một lần — lưu bản gốc, phục hồi theo lần.'><i class='fas fa-save' aria-hidden='true'></i><span class='sl-an'>Lưu cập nhật</span><b></b></button>").insertBefore("#slSua");
        var n = soLuuCN(); $b.find("b").text(n ? "(" + n + ")" : ""); $b.toggleClass("is-canh", n > 0);
        if (!$("#slTep").length) $("<button type='button' class='sl-nut' id='slTep' aria-label='Tệp chứng từ' title='📎 Tệp chứng từ đã chi trả của tháng (bảng lương, chuyển khoản, chi CTV dự án, BHXH, sao kê…) — mở / tải bản gốc để đối chứng, thêm liên kết Drive hoặc tải tệp lên'><i class='fas fa-paperclip' aria-hidden='true'></i><span class='sl-an'>Tệp chứng từ</span></button>").insertBefore("#slIn");
        if (!$("#slCTThang").length) $("<button type='button' class='sl-nut' id='slCTThang' aria-label='Quản lý chứng từ theo tháng' title='🗂 Quản lý tất cả chứng từ lương theo từng tháng (ma trận loại × tháng; bấm số để mở danh sách tháng đó)'><i class='fas fa-folder-open' aria-hidden='true'></i><span class='sl-an'>Chứng từ theo tháng</span></button>").insertBefore("#slIn");
        if (!$("#slHoanTac").length) $("<button type='button' class='sl-nut' id='slHoanTac' disabled aria-label='Hoàn tác'><i class='fas fa-undo' aria-hidden='true'></i><span class='sl-an'>Hoàn tác</span></button>" +
            "<button type='button' class='sl-nut' id='slMacDinh' aria-label='Trả ô về mặc định' title='↺ Trả Ô đang chọn về MẶC ĐỊNH (số theo công thức) — từng ô một, lưu vết, hoàn tác được'><i class='fas fa-eraser' aria-hidden='true'></i><span class='sl-an'>Mặc định</span></button>").insertAfter($b);
        nutHT();
    }
    function luuBLThang($nut) {   // [02/12] lưu (phát sinh) bảng lương tháng dự kiến theo công thức — gọi từ nút 💾 duy nhất
        var k = ky(); $nut = $nut || $("#slLuuCN");
        if (!w.confirm("Lưu (phát sinh) bảng lương tháng " + k.thang + "/" + k.nam + " theo công thức?\nSố dự kiến sẽ được ghi vào CSDL; sau đó vẫn sửa / tính lại được cho đến khi duyệt.")) return;
        $nut.prop("disabled", true);
        return $.ajax({ url: "/Luong/CalculateAll", type: "POST", dataType: "json", global: false, data: { Nam: k.nam, Thang: k.thang } }).then(function (r2) {
            if (r2 && r2.IsSuccess === false) return showErrorNotify(r2.Message || "Chưa lưu được bảng lương tháng.");
            if (w.showSuccessNotify) w.showSuccessNotify("Đã lưu bảng lương tháng " + k.thang + "/" + k.nam + "."); kho = {}; dcKy = null; DUKIEN = {}; mo(dang);
        }, function () { showErrorNotify("Không lưu được bảng lương tháng."); }).always(function () { $nut.prop("disabled", false); });
    }
    /* ===== [02/12] THỜI VỤ: nhập trực tiếp · import · kế thừa · đối chiếu chi phí dự án · lịch sử ===== */
    var TV = {};
    function tvGhi(p, ok) { return goi("tv", p).then(function (d) { if (d && d.DemoKhongGhi) { showErrorNotify("Bản demo: không ghi dữ liệu thật."); return d; } if (ok && w.showSuccessNotify) w.showSuccessNotify(ok); kho = {}; mo(dang); return d; }, function (m) { showErrorNotify(m); return $.Deferred().reject(m); }); }
    /* [02/12] sheet Thời vụ trình bày theo NHÓM DỰ ÁN: mỗi tiêu đề nhóm giống bảng đối chiếu trên — số người · tổng chi tiết · đã ứng · thực nhận · chi phí dự án (đã ghi) · lệch · 📎; bấm để thu / mở */
    var NHOM_THU = {}, TV_DC_HIEN = false;
    /* [02/12] LỌC NHANH sheet Lương chính thức: ô sửa tay · sai công thức · dưới sàn · thanh toán tăng/giảm/mới so tháng trước · không đóng BH · tạm ứng chờ nhập · đã nghỉ · vị trí việc làm */
    var NSLL = { loc: "", vt: "" }, NSLL_NUT = [["sua", "✎ Ô sửa tay"], ["saict", "⚠ Lệch công thức"], ["san", "Dưới sàn / không hưởng"], ["tang", "▲ Thanh toán tăng"], ["giam", "▼ Thanh toán giảm"], ["moi", "Mới so tháng trước"], ["khongbh", "Không đóng BH"], ["tu", "Tạm ứng chờ nhập"], ["nghi", "Đã nghỉ"]];
    function nsVT(x) { return g(x, "ChucVu") || g(x, "TenChucVu") || g(x, "TenVTVL") || ""; }
    function nsLoc(x, l) { if (x._nhom) return true; var sh = SHEET_K.ns3341;
        if (l === "sua") return Object.keys(sh._ma || {}).some(function (ma) { return !!oSuaNS(x, ma); });
        if (l === "saict") return Object.keys(CT_NS).some(function (ma) { try { return !!kiemNS(x, ma); } catch (e) { return false; } });
        if (l === "san") { var ks = kiemSan(x); return !!ks; }
        if (l === "tang" || l === "giam" || l === "moi") { var tr = ttTruoc("bl", x); if (tr === undefined) return false; if (tr === null) return l === "moi"; var ch = Math.round(ns(x, "Q")) - Math.round(so(tr)); return l === "tang" ? ch > 0 : l === "giam" ? ch < 0 : false; }
        if (l === "khongbh") return khongDongBH(x);
        if (l === "tu") { var z = tuMD(x); return !so(x.TamUngDuAn) && !!(z && z.MacDinh == null); }
        if (l === "nghi") return !!nghiCua(x);
        return true; }
    function nsHien(x) { return (!NSLL.loc || nsLoc(x, NSLL.loc)) && (!NSLL.vt || nsVT(x) === NSLL.vt); }
    function veNSLoc() {
        var tat = (SHEET_K.ns3341._tat || []).filter(function (x) { return !x._nhom; }), vt = {}; tat.forEach(function (x) { var v = nsVT(x) || "(chưa có)"; vt[v] = (vt[v] || 0) + 1; });
        var dem = function (l) { return tat.filter(function (x) { return (!NSLL.vt || nsVT(x) === NSLL.vt) && nsLoc(x, l); }).length; };
        return "<div class='tv-dau'><div class='tv-nut' role='group' aria-label='Lọc nhanh lương chính thức'>" +
            "<button type='button' class='sl-nut" + (!NSLL.loc ? " is-xanhd" : "") + "' data-nsll=''>Tất cả <b>" + tat.length + "</b></button>" +
            NSLL_NUT.map(function (n) { var c = dem(n[0]); return !c && NSLL.loc !== n[0] ? "" : "<button type='button' class='sl-nut" + (NSLL.loc === n[0] ? " is-xanhd" : "") + "' data-nsll='" + n[0] + "'>" + E(n[1]) + " <b>" + c + "</b></button>"; }).join("") +
            "<span class='tv-gach' aria-hidden='true' title='Vị trí việc làm'></span>" + Object.keys(vt).sort().map(function (v) { return "<button type='button' class='sl-nut" + (NSLL.vt === v ? " is-xanhd" : "") + "' data-nsvt='" + E(v) + "' title='Vị trí việc làm: " + E(v) + "'>" + E(v) + " <b>" + vt[v] + "</b></button>"; }).join("") +
            (NSLL.loc || NSLL.vt ? "<button type='button' class='sl-nut' data-nsll='-' title='Bỏ lọc'><i class='fas fa-times' aria-hidden='true'></i><span class='sl-an'>Bỏ lọc</span></button>" : "") + "</div></div>";
    }
    $(document).on("click", "#slThan [data-nsll]", function () { var v = this.getAttribute("data-nsll"); if (v === "-") { NSLL.loc = ""; NSLL.vt = ""; } else NSLL.loc = NSLL.loc === v ? "" : v; giuCuon(function () { mo("ns3341"); }); })
      .on("click", "#slThan [data-nsvt]", function () { var v = this.getAttribute("data-nsvt"); NSLL.vt = NSLL.vt === v ? "" : v; giuCuon(function () { mo("ns3341"); }); });
    /* [02/12] LỌC NHANH sheet Biến động nhân sự: khối (hiệu lực / sửa dữ liệu) · nhóm sự kiện (đếm) · người đã nghỉ / vào làm / có người · tìm nhanh */
    var BDL = { tat: [], khoi: "", nhom: "", loc: "", tim: "", nguoi: "", gom: "khoi" };
    function bdNhom(x) { return BDL.gom === "nguoi" ? "Người ghi: " + (x.Nguoi || "(không ghi)") : BDL.gom === "nhom" ? "Nhóm sự kiện: " + (x.Nhom || "(khác)") : (x.LoaiSuKien === "SUA" ? "Sửa dữ liệu đầu vào ghi trong tháng (nhật ký)" : "Thay đổi có hiệu lực trong tháng"); }
    function bdLoc(x, l) { return l === "nghi" ? !!(x.NhanSuId && nghiCua(x)) : l === "dangLam" ? !!(x.NhanSuId && !nghiCua(x)) : l === "vao" ? /^vào làm/i.test(x.NoiDung || "") : l === "congty" ? !x.NhanSuId : true; }
    function bdHien(x, timCa) { if (BDL.khoi && (BDL.khoi === "SUA") !== (x.LoaiSuKien === "SUA")) return false; if (BDL.nhom && (x.Nhom || "(khác)") !== BDL.nhom) return false; if (BDL.nguoi && (x.Nguoi || "(không ghi)") !== BDL.nguoi) return false;
        if (BDL.loc && !bdLoc(x, BDL.loc)) return false; if (timCa && BDL.tim && bo([x.HoTen, x.MaNhanSu, x.Nhom, x.NoiDung, x.Nguon, x.Nguoi].join(" ")).indexOf(bo(BDL.tim)) < 0) return false; return true; }
    function veBDLoc() {
        var tat = BDL.tat || [], dem = function (f) { return tat.filter(f).length; }, nhom = {};
        tat.forEach(function (x) { if (BDL.khoi && (BDL.khoi === "SUA") !== (x.LoaiSuKien === "SUA")) return; var n = x.Nhom || "(khác)"; nhom[n] = (nhom[n] || 0) + 1; });
        var chip = function (thuoc, gt, ten, n, tt) { return n || BDL[thuoc] === gt ? "<button type='button' class='sl-nut" + (BDL[thuoc] === gt ? " is-xanhd" : "") + "' data-bdl='" + thuoc + "|" + E(gt) + "'" + (tt ? " title='" + E(tt) + "'" : "") + ">" + E(ten) + " <b>" + n + "</b></button>" : ""; };
        var ng = {}; tat.forEach(function (x) { if (BDL.khoi && (BDL.khoi === "SUA") !== (x.LoaiSuKien === "SUA")) return; var n = x.Nguoi || "(không ghi)"; ng[n] = (ng[n] || 0) + 1; });
        var dsKhoi = function (k) { return function (x) { return !k || (k === "SUA") === (x.LoaiSuKien === "SUA"); }; };
        return "<div class='tv-dau'><div class='tv-nut' role='group' aria-label='Lọc nhanh biến động nhân sự'>" +

            "<label class='sl-loc__tim mb-0 bd-tim' title='Tìm tên, mã NS, nội dung, nguồn, người ghi'><i class='fas fa-search' aria-hidden='true'></i><input type='search' data-bdtim placeholder='Tìm nhanh…' value='" + E(BDL.tim) + "' aria-label='Tìm nhanh biến động'></label>" +
            chip("khoi", "", "Tất cả", tat.length) + chip("khoi", "HL", "Thay đổi có hiệu lực", dem(dsKhoi("HL"))) + chip("khoi", "SUA", "Sửa dữ liệu (nhật ký)", dem(dsKhoi("SUA"))) +
            "<span class='tv-gach' aria-hidden='true' title='Nhóm sự kiện'></span>" + Object.keys(nhom).sort().map(function (n) { return chip("nhom", n, n, nhom[n], "Nhóm sự kiện: " + n); }).join("") +
            "<span class='tv-gach' aria-hidden='true' title='Người ghi'></span>" + Object.keys(ng).sort(function (a, b) { return ng[b] - ng[a]; }).map(function (n) { return chip("nguoi", n, "✍ " + n, ng[n], "Người ghi: " + n); }).join("") +
            "<span class='tv-gach' aria-hidden='true'></span>" + chip("loc", "vao", "Vào làm", dem(function (x) { return bdLoc(x, "vao"); })) + chip("loc", "nghi", "Đã nghỉ", dem(function (x) { return bdLoc(x, "nghi"); }), "Người đã nghỉ (đến nay)") +
            chip("loc", "dangLam", "Đang làm", dem(function (x) { return bdLoc(x, "dangLam"); })) + chip("loc", "congty", "Sự kiện toàn công ty", dem(function (x) { return bdLoc(x, "congty"); }), "Mức lương cơ sở, tỷ lệ BH… (không gắn một người)") +
            "<span class='tv-gach' aria-hidden='true'></span><button type='button' class='sl-nut' data-thth title='Tình huống thực tế đã chi (giữ nguyên số đã chi, ghi lịch sử giải trình): xem · ghi thêm · tự rà soát tháng'><i class='fas fa-clipboard-list' aria-hidden='true'></i><span>Tình huống thực tế</span> <b>" + dem(function (x) { return /^Tình huống/.test(x.Nhom || ""); }) + "</b></button>" +
            (BDL.khoi || BDL.nhom || BDL.loc || BDL.tim || BDL.nguoi ? "<button type='button' class='sl-nut' data-bdl='xoa|' title='Bỏ mọi lọc'><i class='fas fa-times' aria-hidden='true'></i><span class='sl-an'>Bỏ lọc</span></button>" : "") + "</div></div>";
    }
    /* [02/12] LỊCH SỬ TÌNH HUỐNG THỰC TẾ (HR_LUONG_TINHHUONG): tháng đã chi giữ nguyên số liệu — chỉ ghi giải trình; tháng hiện tại / tương lai cũng ghi được.
       Tự rà soát: BL 0đ người không làm · CTV chi qua bảng lương · lương khoán của loại ngoài bảng lương · chi thời vụ chưa gán dự án. */
    var TH_LOAI = { BL_0D: "Bảng lương 0đ", CTV_QUA_BL: "CTV chi qua bảng lương", KHOAN_NGOAIBL: "Khoản chi người ngoài bảng lương", TV_CHUA_DUAN: "Thời vụ chưa gán dự án", KHAC: "Khác" };
    function moTinhHuong() {
        var k = ky(), NS = null;
        var ve2 = function ($w, d) {
            $w.find(".th-ds").html((d.Dong || []).length ? "<table class='tbl-ad__b'><thead><tr><th>Người</th><th>Tình huống</th><th>Nội dung</th><th>Số tiền</th><th>Nguồn</th><th></th></tr></thead><tbody>" +
                d.Dong.map(function (z) { return "<tr><td>" + E(z.HoTen) + "</td><td>" + E(TH_LOAI[z.Loai] || z.Loai) + "</td><td>" + E(z.NoiDung) + "</td><td class='n'>" + (z.SoTien != null ? n0(z.SoTien) : "") + "</td><td><small>" + E((z.Nguon || "") + " · " + (z.NguoiTao || "")) + "</small></td>" +
                    "<td><button type='button' class='sx-qtplus' data-thxoa='" + z.Id + "' title='Xoá ghi chú này (không ảnh hưởng số đã chi)' aria-label='Xoá'><i class='fas fa-times' aria-hidden='true'></i></button></td></tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Tháng này chưa có tình huống nào.</p>");
        };
        var h = "<div class='tbl-ad'><p>Tháng <b>" + k.thang + "/" + k.nam + "</b>" + (kyHienTai() && +kyHienTai().TrangThai === 1 ? " · <b>đã chi</b>: số liệu giữ nguyên, chỉ ghi lịch sử giải trình." : ".") + "</p>" +
            "<div class='th-ds'><p class='mo'>Đang tải…</p></div>" +
            "<h6>Ghi thêm tình huống</h6><div class='tbl-ad__dk'><label class='rong'>Nhân sự<input class='th-ns' list='thNsDs' autocomplete='off' placeholder='Gõ tên (để trống = toàn công ty)'><datalist id='thNsDs'></datalist></label>" +
            "<label>Loại<select class='th-loai'>" + Object.keys(TH_LOAI).map(function (x) { return "<option value='" + x + "'" + (x === "KHAC" ? " selected" : "") + ">" + E(TH_LOAI[x]) + "</option>"; }).join("") + "</select></label>" +
            "<label>Số tiền<input class='th-tien' type='number' step='1000'></label><label class='rong'>Nội dung<input class='th-nd' type='text' autocomplete='off' placeholder='Tình huống thực tế đã xảy ra, lý do giữ nguyên…'></label></div></div>";
        var hd = hopThoai("Tình huống thực tế — lịch sử giải trình", h, [
            ["<i class='fas fa-search'></i> Tự rà soát tháng", function ($w) { goi("th", { HanhDong: "RASOAT" }).then(function (d) { if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); ve2($w, d); if (w.showSuccessNotify) w.showSuccessNotify("Rà soát xong: thêm " + (d.SoMoi || 0) + " tình huống."); kho = {}; }, function (m) { showErrorNotify(m); }); return false; }],
            ["<i class='fas fa-save'></i> Ghi tình huống", function ($w) {
                var ten = $.trim($w.find(".th-ns").val()), ns = ten ? (NS || []).filter(function (x) { return x.HoTen === ten || (x.HoTen + " · " + (x.MaNhanSu || "")) === ten; })[0] : null;
                if (ten && !ns) { showErrorNotify("Chọn nhân sự trong danh sách gợi ý."); return false; }
                var p = { HanhDong: "THEM", NhanSuId: ns ? ns.NhanSuId : null, Loai: $w.find(".th-loai").val(), NoiDung: $.trim($w.find(".th-nd").val()), SoTien: $w.find(".th-tien").val() || null };
                if (!p.NoiDung) { showErrorNotify("Nhập nội dung."); return false; }
                goi("th", p).then(function (d) { if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); ve2($w, d); $w.find(".th-nd, .th-tien, .th-ns").val(""); kho = {}; }, function (m) { showErrorNotify(m); });
                return false; }, "is-xanhd"],
            ["Đóng", function () { kho = {}; mo(dang); }]], 980);
        hd.$w.on("click", "[data-thxoa]", function () { if (!w.confirm("Xoá ghi chú tình huống này? (số đã chi không đổi)")) return;
            goi("th", { HanhDong: "XOA", Id: this.getAttribute("data-thxoa") }).then(function (d) { if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); ve2(hd.$w, d); kho = {}; }, function (m) { showErrorNotify(m); }); });
        goi("th-ds", { HanhDong: "DS" }).then(function (d) { ve2(hd.$w, d); }, function (m) { hd.$w.find(".th-ds").html("<p class='do'>" + E(m) + "</p>"); });
        goi("ns-luong-ds", { HanhDong: "DS" }).then(function (d) { NS = d.Dong || []; hd.$w.find("#thNsDs").html(NS.map(function (x) { return "<option value='" + E(x.HoTen + " · " + (x.MaNhanSu || "")) + "'>"; }).join("")); });
    }
    $(document).on("click", "#slThan [data-thth]", moTinhHuong);
    $(document).on("click", "#slThan [data-bdl]", function () { var p = this.getAttribute("data-bdl").split("|"); if (p[0] === "xoa") { BDL.khoi = BDL.nhom = BDL.loc = BDL.tim = BDL.nguoi = ""; } else BDL[p[0]] = BDL[p[0]] === p[1] && p[0] !== "khoi" ? "" : p[1]; giuCuon(function () { mo("biendong"); }); })
      .on("change", "#slThan [data-bdnhom]", function () { BDL.nhom = this.value; giuCuon(function () { mo("biendong"); }); })
      .on("change", "#slThan [data-bdgom]", function () { BDL.gom = this.value; giuCuon(function () { mo("biendong"); }); })
      .on("change", "#slThan [data-bdnguoi]", function () { BDL.nguoi = this.value; giuCuon(function () { mo("biendong"); }); })
      .on("input", "#slThan [data-bdtim]", function () { var v = this.value; clearTimeout(BDL._t); BDL._t = setTimeout(function () { BDL.tim = v; giuCuon(function () { mo("biendong"); }); setTimeout(function () { var i = $("#slThan [data-bdtim]")[0]; if (i) { i.focus(); i.setSelectionRange(v.length, v.length); } }, 0); }, 350); });
    /* [02/12] Thời vụ dạng sheet như Lương CTV / Chi phí theo phòng: DÒNG NHÓM dự án in đậm (cộng nhóm ở các cột tiền; nội dung = số người; ghi chú = chi phí dự án · lệch; 📎), dưới là từng người; TỔNG CỘNG = cộng các dòng nhóm */
    function tvDongNhom(d) {
        if (d.tv && d.tv._tv) TV = d.tv._tv;   // dữ liệu nạp từ bộ đệm vẫn đúng kỳ
        var l = (d.tv || []).filter(tvHien), nh = {}, thuTu = [];
        l.forEach(function (x) { var kk = String(x.DuAnId || ""); if (!nh[kk]) { nh[kk] = []; thuTu.push(kk); } nh[kk].push(x); });
        var out = [];
        thuTu.forEach(function (kk, gi) { var ds = nh[kk], x0 = ds[0], cong = function (f) { return ds.reduce(function (a, q) { return a + so(q[f]); }, 0); },
                z = (TV.DoiChieu || []).filter(function (q) { return String(q.DuAnId || "").toLowerCase() === String(x0.DuAnId || "00000000-0000-0000-0000-000000000000").toLowerCase(); })[0] || {},
                tt = cong("ThanhTien"), ttCP = ds.reduce(function (a3, q) { return a3 + (so(q.ThanhTien) < 60000000 ? so(q.ThanhTien) : 0); }, 0), lech = z.ChiPhi == null ? ttCP : ttCP - so(z.ChiPhi),   /* chi phí dự án không tính chuyển gộp ≥ 60 tr */ thieu = ds.filter(function (q) { return !q.CCCD || !q.SoTaiKhoan || !q.TepId || !q.MaDuAn; }).length;
            out.push({ _nhom: 1, _tvk: kk, _tvi: gi, _lech: lech, _soGoiY: ds.filter(function (q) { return !q.MaDuAn && q.GoiYDuAnId; }).length, HoTen: x0.MaDuAn ? x0.MaDuAn + " — " + (x0.TenDuAn || "") : "Chưa gán dự án", MaDuAn: x0.MaDuAn, DuAnId: x0.DuAnId,
                NoiDung: ds.length + " người" + (thieu ? " · ⚠ " + thieu + " dòng thiếu thông tin" : ""), ThanhTien: tt, DaTamUng: cong("DaTamUng"), ThueTncn: cong("ThueTncn"), ThucNhan: cong("ThucNhan"),
                GhiChu: TVL.caNam ? "Cả năm · " + ds.map(function (q) { return q.Thang; }).filter(function (v, i2, a2) { return a2.indexOf(v) === i2; }).map(function (v) { return "T" + v; }).join(", ") : "Chi phí dự án (đã ghi): " + (z.ChiPhi == null ? "—" : n0(z.ChiPhi)) + " · " + (Math.abs(lech) > 1 ? "Lệch " + n0(lech) : "✓ khớp") });
            if (TVL.caNam) out[out.length - 1]._lech = 0;
            ds.forEach(function (x, q) { x._stt = q + 1; x._tvk = kk; x._tvi = gi; out.push(x); }); });
        return out;
    }   // [02/12] người dùng: ẩn bảng đối chiếu đầu sheet (tiêu đề nhóm dự án đã thể hiện)
    /* [02/12] lọc nhanh sheet Thời vụ: chip đếm số dòng + chọn dự án + thu / mở tất cả nhóm */
    var TVL = { loc: "tatca", da: "", caNam: false }, TVL_NUT = [["tatca", "Tất cả"], ["thieucccd", "⚠ Thiếu CCCD"], ["thieutk", "⚠ Thiếu tài khoản"], ["chuamc", "📎 Chưa minh chứng"], ["chuada", "Chưa gán dự án"], ["gop", "Chuyển gộp ≥ 60 tr"], ["lech", "Dự án lệch chi phí"], ["nghi", "Đã nghỉ"], ["ngoai", "Ngoài bảng lương"], ["sua", "Đã sửa"]];
    function tvLech(x) { var z = (TV.DoiChieu || []).filter(function (q) { return String(q.DuAnId || "").toLowerCase() === String(x.DuAnId || "00000000-0000-0000-0000-000000000000").toLowerCase(); })[0]; return !!z && Math.abs(so(z.Lech)) > 1; }
    function tvLoc(x, l) { return l === "thieucccd" ? !x.CCCD : l === "thieutk" ? !x.SoTaiKhoan : l === "chuamc" ? !x.TepId : l === "chuada" ? !x.MaDuAn : l === "gop" ? so(x.ThanhTien) >= 60000000 : l === "lech" ? tvLech(x) : l === "nghi" ? !!(x.NhanSuId && x.LoaiNS !== 6 && nghiCua(x)) : l === "ngoai" ? x.LoaiNS === 6 || (x.NhanSuId && x.LoaiNS != null && [1, 2, 3, 4, 8, 9].indexOf(x.LoaiNS) < 0) : l === "sua" ? so(x.SoLanSua) > 0 : true; }
    function tvHien(x) { return tvLoc(x, TVL.loc) && (!TVL.da || String(x.DuAnId || "_chua") === TVL.da); }
    function veTVLoc() { var tat = TV.Dong || [], dem = function (l) { return tat.filter(function (x) { return tvLoc(x, l) && (!TVL.da || String(x.DuAnId || "_chua") === TVL.da); }).length; }, da = {};
        tat.forEach(function (x) { var kk = String(x.DuAnId || "_chua"); if (!da[kk]) da[kk] = { ten: x.MaDuAn || "Chưa gán dự án", n: 0 }; da[kk].n++; });
        var dt = {}, kt = ky().thang; (TV.DemThang || []).forEach(function (z) { dt[z.Thang] = z; });
        var dai = "<span class='tv-thang' role='group' aria-label='Lọc theo tháng'>" + [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(function (m) { var z = dt[m];
                return "<button type='button' class='sl-nut tv-th" + (!TVL.caNam && m === kt ? " is-xanhd" : "") + (z ? "" : " is-rong") + "' data-tvthang='" + m + "' title='" + E("Tháng " + m + (z ? ": " + z.SoDong + " dòng · " + n0(z.Tien) + " · " + z.SoDuAn + " dự án" + (z.ChuaDuAn ? " · " + z.ChuaDuAn + " chưa gán dự án" : "") + (z.DaChi ? " · đã chi trả" : "") : ": chưa có chi trả")) + "'>T" + m + (z ? "<b>" + z.SoDong + "</b>" : "") + (z && z.ChuaDuAn ? "<i class='tv-thcanh' aria-hidden='true'></i>" : "") + "</button>"; }).join("") +
            "<button type='button' class='sl-nut" + (TVL.caNam ? " is-xanhd" : "") + "' data-tvthang='0' title='Cả năm " + ky().nam + " — gom mọi tháng theo dự án (chỉ xem; chọn tháng để sửa)'>Cả năm</button></span>";
        return dai + "<span class='tv-loc' role='group' aria-label='Lọc nhanh chi trả thời vụ'><span class='tv-gach' aria-hidden='true'></span><select class='tv-dasel' data-tvda aria-label='Lọc theo dự án' title='Lọc theo dự án'><option value=''>Mọi dự án (" + tat.length + ")</option>" +
            Object.keys(da).map(function (kk) { return "<option value='" + E(kk) + "'" + (TVL.da === kk ? " selected" : "") + ">" + E(da[kk].ten + " (" + da[kk].n + ")") + "</option>"; }).join("") + "</select>" +
            TVL_NUT.map(function (n) { var c = dem(n[0]); return n[0] !== "tatca" && !c && TVL.loc !== n[0] ? "" : "<button type='button' class='sl-nut" + (TVL.loc === n[0] ? " is-xanhd" : "") + "' data-tvloc='" + n[0] + "'>" + E(n[1]) + " <b>" + c + "</b></button>"; }).join("") +
            "<button type='button' class='sl-nut' data-tvthu='1' title='Thu gọn mọi nhóm dự án'><i class='fas fa-compress-alt' aria-hidden='true'></i><span class='sl-an'>Thu gọn tất cả</span></button><button type='button' class='sl-nut' data-tvthu='0' title='Mở mọi nhóm dự án'><i class='fas fa-expand-alt' aria-hidden='true'></i><span class='sl-an'>Mở tất cả</span></button></span>"; }
    $(document).on("click", "#slThan [data-tvthang]", function () { var m = +this.getAttribute("data-tvthang");
        if (!m) { TVL.caNam = !TVL.caNam; kho = {}; return giuCuon(function () { mo("thoivu"); }); }
        TVL.caNam = false; kho = {}; if (m === ky().thang) return mo("thoivu"); $("#slThang").val(m).trigger("change"); });
    $(document).on("click", "#slThan [data-tvloc]", function () { TVL.loc = this.getAttribute("data-tvloc"); giuCuon(function () { mo("thoivu"); }); })
      .on("change", "#slThan [data-tvda]", function () { TVL.da = this.value; giuCuon(function () { mo("thoivu"); }); })
      .on("click", "#slThan [data-tvthu]", function () { var thu = this.getAttribute("data-tvthu") === "1"; ((ve && ve.dong) || []).forEach(function (q) { if (!q._nhom) return; var khoa = "thoivu\u0001" + q._tvk; if (thu) NHOM_THU[khoa] = 1; else delete NHOM_THU[khoa]; });
          $("#slThan tr.sx-tvnhom").toggleClass("is-thu", thu).each(function () { $(this).find("td").eq(1).text(thu ? "▸" : "▾"); }); $("#slThan tr[class*='tvk-']").not(".sx-tvnhom").toggleClass("sx-an-nhom", thu); });
    function tvNhomDau(ten, ds, soCot, thu) {
        var x0 = ds[0] || {}, daId = String(x0.DuAnId || "00000000-0000-0000-0000-000000000000").toLowerCase(),
            z = (TV.DoiChieu || []).filter(function (q) { return String(q.DuAnId || "").toLowerCase() === daId; })[0] || {},
            cong = function (f) { return ds.reduce(function (a, q) { return a + so(q[f]); }, 0); }, tt = cong("ThanhTien"), ttCP = ds.reduce(function (a3, q) { return a3 + (so(q.ThanhTien) < 60000000 ? so(q.ThanhTien) : 0); }, 0), lech = z.ChiPhi == null ? ttCP : ttCP - so(z.ChiPhi),   /* chi phí dự án không tính chuyển gộp ≥ 60 tr */
            thieu = ds.filter(function (q) { return !q.CCCD || !q.SoTaiKhoan || !q.TepId || !q.MaDuAn; }).length;
        var cell = function (v, lop, tt) { return "<span class='tvg-o" + (lop ? " " + lop : "") + "'" + (tt ? " title='" + E(tt) + "'" : "") + ">" + v + "</span>"; };
        return "<td colspan='" + soCot + "' class='sx-tvg'><div class='tvg'>" +
            cell("<button type='button' class='sx-nhomnut' aria-expanded='" + !thu + "' title='" + (thu ? "Mở" : "Thu gọn") + " nhóm'>" + (thu ? "▸" : "▾") + "</button>", "tvg-nut") +
            cell(E(ten) + (thieu ? " <span class='sx-nhomchip is-canh' title='Dòng thiếu CCCD / tài khoản / minh chứng / dự án'>⚠ " + thieu + "</span>" : ""), "tvg-ten") +
            cell(String(ds.length), "tvg-n", "Số người") + cell(n0(tt), "tvg-n", "Tổng chi tiết (thành tiền)") +
            cell(z.ChiPhi == null ? "" : n0(z.ChiPhi) + (so(z.ChiPhiSoDong) > 1 ? " <small>(" + z.ChiPhiSoDong + " dòng)</small>" : ""), "tvg-n", "Chi phí dự án (đã ghi)") +
            cell(Math.abs(lech) > 1 ? "<b class='do'>" + n0(lech) + "</b>" + (x0.MaDuAn && !TV.Khoa ? " <button type='button' class='sx-qtplus' data-tvcp='" + E(x0.DuAnId) + "' title='Đưa chi phí dự án = tổng chi tiết (lưu vết, phục hồi được)'>⟳</button>" : "") : "<b class='ok'>✓</b>", "tvg-n", "Lệch = tổng chi tiết − chi phí dự án") +
            cell(x0.MaDuAn ? "<button type='button' class='sx-qtplus' data-tvtep='" + E(x0.DuAnId) + "' data-tvten='" + E(x0.MaDuAn) + "' title='Tệp chứng từ chi trả của dự án tháng này'><i class='fas fa-paperclip' aria-hidden='true'></i></button>" : "", "tvg-tep") +
            "</div></td>";
    }
    $(document).on("click", "#slThan tr.sx-tvnhom", function (e) { if ($(e.target).closest("[data-tvcp],[data-tvtep],a,input,select").length) return;
        var m = /tvk-(\d+)/.exec(this.className); if (!m) return; var x = ((ve && ve.dong) || []).filter(function (q) { return q._nhom && q._tvi === +m[1]; })[0]; if (!x) return;
        var khoa = "thoivu\u0001" + x._tvk, thu = !NHOM_THU[khoa]; if (thu) NHOM_THU[khoa] = 1; else delete NHOM_THU[khoa];
        $(this).toggleClass("is-thu", thu).find("td").eq(1).text(thu ? "▸" : "▾"); $("#slThan tr.tvk-" + m[1]).not(this).toggleClass("sx-an-nhom", thu); });
    $(document).on("click", "#slThan tr.sx-nhomdau", function (e) { if ($(e.target).closest("[data-tvcp],[data-tvtep],a").length) return; var kk = this.getAttribute("data-nhomk"), khoa = (ve && ve.s ? ve.s.k : "") + "\u0001" + kk, thu = !NHOM_THU[khoa];
        if (thu) NHOM_THU[khoa] = 1; else delete NHOM_THU[khoa];
        $(this).toggleClass("is-thu", thu).find(".sx-nhomnut").text(thu ? "▸" : "▾").attr("aria-expanded", String(!thu));
        $("#slThan tr").filter(function () { return this.getAttribute("data-nhomt") === kk; }).toggleClass("sx-an-nhom", thu); });
    function veTVTruoc() {
        var dc = (TV.DoiChieu || []), k = ky();
        var h = "<div class='tv-dau'><div class='tv-nut'>" + (TV.Khoa ? "" :   /* [02/12] trạng thái đã chi trả đã hiện trên thanh công cụ — không lặp */
              "<button type='button' class='sl-nut' data-tv='them'><i class='fas fa-plus' aria-hidden='true'></i><span>Thêm dòng</span></button>" +
              "<button type='button' class='sl-nut is-xanhd' data-tv='nhanh' title='Nhập nhanh chấm công CTV / khoán: dự án + người + ĐVT + số lượng × đơn giá (mẫu 13)'><i class='fas fa-bolt' aria-hidden='true'></i><span>Nhập nhanh CTV</span></button>" +
              "<button type='button' class='sl-nut' data-tv='import' title='Import .xlsx / .csv (bảng lương thời vụ theo dự án, danh sách chuyển khoản) hoặc dán từ Excel — xem trước rồi mới ghi'><i class='fas fa-file-import' aria-hidden='true'></i><span>Import</span></button>" +
              "<button type='button' class='sl-nut' data-tv='kethua' title='Kế thừa dòng lương khoán thời vụ (loại 9) đã lưu thành dòng chi trả — xem trước'><i class='fas fa-link' aria-hidden='true'></i><span>Kế thừa</span></button>") +
            "<button type='button' class='sl-nut' data-tv='mau' title='Tải tệp mẫu CSV'><i class='fas fa-download' aria-hidden='true'></i><span class='sl-an'>Tải mẫu</span></button>" +
            "<button type='button' class='sl-nut' data-tv='ls' title='Lịch sử thay đổi + phục hồi theo lần'><i class='fas fa-history' aria-hidden='true'></i><span class='sl-an'>Lịch sử</span></button>" + ((TV.Dong || []).length ? veTVLoc() : "") + "</div>";
        var soLech = dc.filter(function (z) { return Math.abs(so(z.Lech)) > 1; }).length;
        if (dc.length && TV_DC_HIEN) h += "<details class='tv-dcbox'><summary>Đối chiếu chi phí theo dự án — " + dc.length + " dự án" + (soLech ? " · <span class='do'>" + soLech + " lệch</span>" : " · <span class='ok'>khớp</span>") + " <small class='mo'>(chi tiết ở tiêu đề từng nhóm bên dưới)</small></summary>" +
            "<table class='tbl-ad__b tv-dc'><thead><tr><th>Dự án</th><th>Số người</th><th>Tổng chi tiết</th><th>Chi phí dự án (đã ghi)</th><th>Lệch</th><th></th></tr></thead><tbody>" +
            dc.map(function (z) { var lech = so(z.Lech); return "<tr><td>" + E(z.MaDuAn ? z.MaDuAn + " — " + (z.TenDuAn || "") : "Chưa gán dự án") + "</td><td class='n'>" + (z.SoNguoi || "") + "</td><td class='n'>" + n0(z.ChiTiet) + "</td><td class='n'>" + n0(z.ChiPhi) + (z.ChiPhiSoDong > 1 ? " (" + z.ChiPhiSoDong + " dòng)" : "") + "</td><td class='n " + (Math.abs(lech) > 1 ? "do" : "ok") + "'>" + (Math.abs(lech) > 1 ? n0(lech) : "✓") + "</td><td style='white-space:nowrap'>" + (z.MaDuAn ? "<button type='button' class='sl-nut' data-tvtep='" + E(z.DuAnId) + "' data-tvten='" + E(z.MaDuAn) + "' title='Tệp chứng từ chi trả của dự án tháng này'><i class='fas fa-paperclip' aria-hidden='true'></i></button> " : "") +
                (z.MaDuAn && so(z.ChiTiet) && Math.abs(lech) > 1 && !TV.Khoa ? "<button type='button' class='sl-nut' data-tvcp='" + E(z.DuAnId) + "' title='Đưa chi phí dự án tháng " + k.thang + "/" + k.nam + " = tổng chi tiết (lưu vết, phục hồi được)'>Đồng bộ chi phí</button>" : "") + "</td></tr>"; }).join("") + "</tbody></table></details>";
        else if (!dc.length) h += "<p class='mo'>Chưa có dòng chi trả thời vụ / chi phí dự án tháng " + k.thang + "/" + k.nam + ".</p>";
        return h + "</div>";
    }
    function suaTV(td, x, c, khoiTao) {
        if (TVL.caNam) return showErrorNotify("Đang xem CẢ NĂM — chỉ xem. Bấm tháng (T1–T12) để sửa dòng của tháng đó.");
        if (TV.Khoa) return showErrorNotify("Tháng đã duyệt / chi trả — số liệu thời vụ đã khoá.");
        if (!c.tv || !x.Id) return; var $td = $(td), $i;
        if (c.tv === "DuAnId") { $i = $("<select class='sx-nhap'><option value=''>— chưa gán —</option>" + (TV.DuAn || []).map(function (d) { return "<option value='" + E(d.Id) + "'" + (String(d.Id).toLowerCase() === String(x.DuAnId || "").toLowerCase() ? " selected" : "") + ">" + E(d.MaDuAn + " — " + d.TenDuAn) + "</option>"; }).join("") + "</select>"); }
        else $i = $("<input class='sx-nhap' type='text'>").val(khoiTao != null ? khoiTao : (x[c.tv] == null ? "" : (c.k === "chu" ? x[c.tv] : soDep(x[c.tv]))));
        $td.addClass("sx-dangsua").empty().append($i); $i.trigger("focus"); var xong = false;
        var luu = function () { if (xong) return; xong = true; var v = $i.val(), p = { HanhDong: "LUU", Id: x.Id, Nam: ky().nam, Thang: ky().thang };
            if (c.k === "chu" || c.tv === "DuAnId") p[c.tv] = $.trim(v) || null; else { var n = v === "" ? null : so(String(v).replace(/\./g, "").replace(",", ".")); p[c.tv] = n; }
            if (String(p[c.tv] == null ? "" : p[c.tv]) === String(x[c.tv] == null ? "" : x[c.tv])) return veLai(); tvGhi(p).fail(function () { veLai(); }); };
        $i.on("keydown", function (e) { if (e.key === "Enter") { e.preventDefault(); luu(); } else if (e.key === "Escape") { xong = true; veLai(); } }).on("blur change", function (e) { if (e.type === "change" && c.tv !== "DuAnId") return; luu(); });
    }
    /* [02/12] Thời vụ như các sheet lương khác: ô đã sửa tô vàng góc đỏ (so với giá trị GỐC lúc tạo dòng), chuột phải → lịch sử ô, phục hồi theo lần, trả về gốc, xoá dòng; ↶ / Ctrl+Z hoàn tác */
    var TV_TEN = { HoTen: "Họ và tên", DuAnId: "Dự án", NoiDung: "Nội dung", DonVi: "ĐVT", SoLuong: "Số lượng", DonGia: "Đơn giá", ThanhTien: "Thành tiền", DaTamUng: "Đã tạm ứng", ThueTncn: "Thuế TNCN", CCCD: "CCCD", SoTaiKhoan: "Số tài khoản", NganHang: "Ngân hàng", GhiChu: "Ghi chú", TepId: "Minh chứng", NgayChi: "Ngày chi" };
    function tvChuan(f, v) { if (v == null || v === "") return ""; if (/^(SoLuong|DonGia|ThanhTien|DaTamUng|ThueTncn)$/.test(f)) return String(so(v)); if (/Id$/.test(f)) return String(v).toLowerCase(); return String(v).trim(); }
    function tvHienGT(f, v) { if (v == null || v === "") return ""; if (f === "DuAnId") { var d = (TV.DuAn || []).filter(function (q) { return String(q.Id).toLowerCase() === String(v).toLowerCase(); })[0]; return d ? d.MaDuAn : String(v); }
        if (f === "TepId") return "tệp đính kèm"; return /^(SoLuong|DonGia|ThanhTien|DaTamUng|ThueTncn)$/.test(f) ? soDep(v) : String(v); }
    function tvGoc(x, f) { if (!x._gocObj) { try { x._gocObj = x.Goc ? JSON.parse(x.Goc) : {}; } catch (e) { x._gocObj = {}; } } var gv = x._gocObj[f]; return { khac: tvChuan(f, gv) !== tvChuan(f, x[f]), gt: gv, hien: tvHienGT(f, gv) }; }
    function tvMenuO(x, c) {
        var f = c && c.tv, ten = f ? TV_TEN[f] || f : null;
        goi("tv-ds", { HanhDong: "LSDONG", Id: x.Id }).then(function (d) {
            var ls = (d.LichSu || []).map(function (l) { var cu = {}, moi = {}; try { cu = l.SnapCu ? JSON.parse(l.SnapCu) : {}; } catch (e) { } try { moi = l.SnapMoi ? JSON.parse(l.SnapMoi) : {}; } catch (e) { } return $.extend(l, { _cu: cu, _moi: moi }); });
            var cuaO = f ? ls.filter(function (l) { return l.ThaoTac === "THEM" || (l.ThaoTac === "SUA" && (!l.Truong || ("," + l.Truong + ",").indexOf("," + f + ",") >= 0) && tvChuan(f, l._cu[f]) !== tvChuan(f, l._moi[f])) || l.ThaoTac === "XOA" || l.ThaoTac === "PHUCHOI"; }) : ls;
            var g0 = f ? tvGoc(x, f) : null, khoa = !!TV.Khoa;
            var h = "<div class='tbl-ad'><p><b>" + E(x.HoTen) + "</b>" + (x.MaDuAn ? " · " + E(x.MaDuAn) : "") + (f ? " — ô <b>" + E(ten) + "</b>: hiện <b>" + E(tvHienGT(f, x[f]) || "(trống)") + "</b>" + (x.Goc ? " · gốc " + E(g0.hien || "(trống)") : "") : "") + "</p>" +
                (khoa ? "<p class='do'>🔒 Tháng đã duyệt / chi trả — chỉ xem lịch sử; muốn sửa / phục hồi hãy «Mở khoá» trên thanh công cụ (ceo mở ngay, người khác gửi đề nghị).</p>" : "") +
                "<table class='tbl-ad__b'><thead><tr><th>Lúc</th><th>Người</th><th>Thao tác</th><th>" + (f ? E(ten) + ": trước → sau" : "Trường đổi") + "</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                (cuaO.length ? cuaO.map(function (l) { var tt2 = { THEM: "Tạo dòng", SUA: "Sửa", XOA: "Xoá dòng", PHUCHOI: "Phục hồi" }[l.ThaoTac] || l.ThaoTac;
                    var doi = f ? (l.ThaoTac === "THEM" ? "→ " + E(tvHienGT(f, l._moi[f]) || "(trống)") : E(tvHienGT(f, l._cu[f]) || "(trống)") + " → " + E(tvHienGT(f, l._moi[f]) || "(trống)")) : E((l.Truong || "").split(",").map(function (q) { return TV_TEN[q] || q; }).join(", "));
                    return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + tt2 + "</td><td>" + doi + "</td><td>" + E(l.LyDo || "") + "</td><td style='white-space:nowrap'>" +
                        (!khoa && f && l.ThaoTac === "SUA" ? "<a href='#' data-tvpo='" + l.Id + "' data-lay='cu' title='Đưa ô về giá trị TRƯỚC lần sửa này'>↺ Về trước lần này</a>" : "") +
                        (!khoa && f && l.ThaoTac === "SUA" && l !== cuaO[0] ? " · <a href='#' data-tvpo='" + l.Id + "' data-lay='moi' title='Đưa ô về giá trị SAU lần sửa này'>Dùng bản này</a>" : "") + "</td></tr>"; }).join("") : "<tr><td colspan='6' class='mo'>Chưa có thay đổi.</td></tr>") + "</tbody></table></div>";
            var nut = [];
            if (!khoa && f && x.Goc && g0.khac) nut.push(["↺ Trả về gốc", function ($w, win) { win.close(); tvGhi({ HanhDong: "PHUCHOI_O", Id: x.Id, Truong: f, Lay: "goc" }, "Đã trả ô «" + ten + "» về gốc."); }, "is-xanhd"]);
            nut.push(["⇄ Di dời sang dự án…", function ($w, win) { win.close(); tvDiDoi([x], "Di dời sang dự án"); }]);
            if (!khoa) nut.push(["🗑 Xoá dòng", function ($w, win) { var ly = w.prompt("Xoá dòng thời vụ «" + x.HoTen + "» (" + n0(x.ThanhTien) + ")? Lý do (lưu vết, phục hồi được):", ""); if (ly === null) return false; win.close(); tvGhi({ HanhDong: "XOA", Id: x.Id, LyDo: ly || null }, "Đã xoá dòng."); }]);
            nut.push(["Đóng"]);
            var hd = hopThoai("Lịch sử " + (f ? "ô «" + ten + "»" : "dòng") + " — " + x.HoTen, h, nut, 920);
            hd.$w.on("click", "[data-tvpo]", function (e) { e.preventDefault(); hd.win.close(); tvGhi({ HanhDong: "PHUCHOI_O", Id: x.Id, Truong: f, LsId: +this.getAttribute("data-tvpo"), Lay: this.getAttribute("data-lay") }, "Đã phục hồi ô «" + ten + "» (lưu vết, hoàn tác được)."); });
        }, function (m) { showErrorNotify(m); });
    }
    /* [02/12] DI DỜI dòng chi trả sang dự án (từng dòng / cả nhóm / theo gợi ý) — chỉ đổi phân loại, không đổi tiền; được cả tháng đã chi; lưu vết, hoàn tác */
    function tvDiDoi(ds, tieu) {
        var l = ds.filter(function (q) { return q.Id; }); if (!l.length) return; var goiY = l[0].GoiYDuAnId || "";
        var h = "<div class='tbl-ad'><p>Di dời <b>" + l.length + "</b> dòng (" + n0(l.reduce(function (a, q) { return a + so(q.ThanhTien); }, 0)) + ") sang dự án:</p><input class='form-control tv-ddtim' placeholder='Gõ để tìm mã / tên dự án…'>" +
            "<select class='form-control tv-ddsel' size='8' style='margin-top:6px'>" + (TV.DuAn || []).map(function (d) { return "<option value='" + E(d.Id) + "'" + (String(d.Id).toLowerCase() === String(goiY).toLowerCase() ? " selected" : "") + ">" + E(d.MaDuAn + " — " + d.TenDuAn) + "</option>"; }).join("") + "</select>" +
            "<label class='d-block mt-2'>Lý do<input class='form-control tv-ddly' value='" + E(tieu || "Di dời sang dự án") + "'></label><p class='mo'>Chỉ đổi phân loại dự án (không đổi tiền) — làm được cả tháng đã chi; lưu vết, ↶ hoàn tác / phục hồi theo ô.</p></div>";
        var hd = hopThoai("⇄ Di dời sang dự án", h, [["Di dời", function ($w, win) { var da = $w.find(".tv-ddsel").val(); if (!da) { showErrorNotify("Chọn dự án đích."); return false; } win.close();
            tvGhi({ HanhDong: "DIDOI", Dong: l.map(function (q) { return { Id: q.Id, DuAnId: da }; }), LyDo: $.trim($w.find(".tv-ddly").val()) || null }, "Đã di dời " + l.length + " dòng."); return false; }, "is-xanhd"], ["Đóng"]], 680);
        hd.$w.on("input", ".tv-ddtim", function () { var t = bo(this.value); hd.$w.find(".tv-ddsel option").each(function () { this.hidden = !!t && bo(this.textContent).indexOf(t) < 0; }); });
    }
    function tvApGoiY(ds) {
        var l = ds.filter(function (q) { return q.Id && !q.MaDuAn && q.GoiYDuAnId; }); if (!l.length) return;
        var h = "<div class='tbl-ad'><p>Áp dụng gợi ý dự án cho <b>" + l.length + "</b> dòng — bỏ chọn dòng không đúng:</p><table class='tbl-ad__b'><thead><tr><th></th><th>Họ tên</th><th>Thành tiền</th><th>Nội dung</th><th>Gợi ý</th><th>Căn cứ</th></tr></thead><tbody>" +
            l.map(function (q, k2) { return "<tr><td><input type='checkbox' data-gyc='" + k2 + "' checked></td><td>" + E(q.HoTen) + "</td><td class='n'>" + n0(q.ThanhTien) + "</td><td>" + E((q.NoiDung || "").slice(0, 50)) + "</td><td><b>" + E(q.GoiYMaDuAn) + "</b></td><td class='mo'>" + E(q.GoiYLyDo || "") + "</td></tr>"; }).join("") + "</tbody></table></div>";
        hopThoai("💡 Áp dụng gợi ý dự án", h, [["Áp dụng", function ($w, win) { var chon2 = $w.find("[data-gyc]:checked").map(function () { return l[+this.getAttribute("data-gyc")]; }).get(); if (!chon2.length) return false; win.close();
            tvGhi({ HanhDong: "DIDOI", Dong: chon2.map(function (q) { return { Id: q.Id, DuAnId: q.GoiYDuAnId }; }), LyDo: "Áp dụng gợi ý dự án (theo ghi chú / người đã chi)" }, "Đã đưa " + chon2.length + " dòng vào dự án gợi ý."); return false; }, "is-xanhd"], ["Đóng"]], 960);
    }
    $(document).on("click", "#slThan [data-tvgy]", function (e) { e.stopPropagation(); var x = ve.dong[+this.getAttribute("data-tvgy")]; if (!x) return; tvGhi({ HanhDong: "DIDOI", Dong: [{ Id: x.Id, DuAnId: x.GoiYDuAnId }], LyDo: "Áp dụng gợi ý: " + (x.GoiYLyDo || "") }, "Đã đưa vào " + x.GoiYMaDuAn + "."); })
      .on("click", "#slThan [data-tvdd]", function (e) { e.stopPropagation(); var gi = +this.getAttribute("data-tvdd"); tvDiDoi((ve.dong || []).filter(function (q) { return !q._nhom && q._tvi === gi; }), "Di dời cả nhóm"); })
      .on("click", "#slThan [data-tvgyall]", function (e) { e.stopPropagation(); var gi = +this.getAttribute("data-tvgyall"); tvApGoiY((ve.dong || []).filter(function (q) { return !q._nhom && q._tvi === gi; })); });
    function tvThem() {
        var ten = w.prompt("Họ tên người nhận tiền công thời vụ (tháng " + ky().thang + "/" + ky().nam + "):", ""); if (ten === null || !$.trim(ten)) return;
        tvGhi({ HanhDong: "LUU", HoTen: $.trim(ten) }, "Đã thêm dòng — nhập dự án, số lượng, đơn giá… trực tiếp trên sheet.");
    }
    /* [03/12] MẪU 13 — NHẬP NHANH CHẤM CÔNG CTV / KHOÁN: chọn dự án + người + ĐVT khoán + số lượng × đơn giá = thành tiền;
       «Lưu & nhập tiếp» giữ dự án / ĐVT / đơn giá để nhập liên tục; bảng kê các dòng vừa nhập (tổng). Ghi qua tv LUU (lịch sử, khoá tháng đã chi). */
    var TV_DVT = ["ngày công", "giờ", "buổi", "hồ sơ", "trang", "tài liệu", "gói", "lượt", "km", "tháng", "công trình"];
    function tvNhanh() {
        var lay = QT_GY ? $.Deferred().resolve(QT_GY).promise() : goi("qt-them-goiy", { HanhDong: "GOIY" }).then(function (d) { QT_GY = d || { NhanSu: [] }; return QT_GY; }, function () { return { NhanSu: [] }; });
        lay.then(function (gy) {
            var nguoi = {}, them = function (ten, x) { var k = bo(ten); if (ten && !nguoi[k]) nguoi[k] = $.extend({ HoTen: ten }, x); };
            (TV.Dong || []).forEach(function (x) { them(x.HoTen, { NhanSuId: x.NhanSuId, CCCD: x.CCCD, SoTaiKhoan: x.SoTaiKhoan, NganHang: x.NganHang }); });
            (gy.NhanSu || []).forEach(function (n) { them(n.HoTen, { NhanSuId: n.NhanSuId, Ma: n.MaNhanSu }); });
            var ds = Object.keys(nguoi).map(function (k) { return nguoi[k]; }), daNhap = [], k = ky();
            var h = "<style>.tvn .tbl-ad__dk select,.tvn .tbl-ad__dk input{width:100%;max-width:100%;min-width:0;box-sizing:border-box}.tvn .tbl-ad__dk label{min-width:0}" +
                ".tvn .tvn-tt{font-weight:700;color:var(--primary-color);background:var(--bg-color,#f5f7fb)}.tvn .tvn-bk-tieu{font-size:14.5px;font-weight:700;margin:14px 0 6px}.tvn .tvn-bk-tieu small{font-weight:500;color:var(--font-color)}</style>" +
                "<div class='tbl-ad tvn'><p class='ghichu'>Tháng <b>" + k.thang + "/" + k.nam + "</b> — chọn dự án, người, đơn vị khoán; thành tiền = số lượng × đơn giá. «Lưu &amp; nhập tiếp» giữ dự án, ĐVT, đơn giá.</p>" +
                "<div class='tbl-ad__dk'>" +
                "<label class='rong'>Dự án<select class='tvn-da'><option value=''>— chọn dự án —</option>" + (TV.DuAn || []).map(function (d) { return "<option value='" + E(d.Id) + "'" + (TVL.da && String(d.Id).toLowerCase() === String(TVL.da).toLowerCase() ? " selected" : "") + ">" + E((d.MaDuAn || "") + (d.TenDuAn ? " — " + d.TenDuAn : "")) + "</option>"; }).join("") + "</select></label>" +
                "<label class='rong'>Người nhận (gõ tên — chưa có thì tạo dòng mới)<input class='tvn-ten' type='text' list='tvnDsNg' autocomplete='off'></label>" +
                "<label class='rong'>Nội dung công việc<input class='tvn-nd' type='text' autocomplete='off' placeholder='vd: Số hoá hồ sơ, nhập liệu, khảo sát…'></label>" +
                "<label>ĐVT khoán<input class='tvn-dvt' type='text' list='tvnDsDvt' autocomplete='off' value='ngày công'></label>" +
                "<label>Số lượng<input class='tvn-sl' type='text' inputmode='decimal' autocomplete='off'></label>" +
                "<label>Đơn giá<input class='tvn-dg' type='text' inputmode='numeric' autocomplete='off'></label>" +
                "<label>Thành tiền<input class='tvn-tt' type='text' readonly tabindex='-1'></label>" +
                "<label class='tvn-tk'>CCCD<input class='tvn-cccd' type='text' autocomplete='off'></label>" +
                "<label class='tvn-tk'>Số tài khoản<input class='tvn-stk' type='text' autocomplete='off'></label>" +
                "<label class='tvn-tk'>Ngân hàng<input class='tvn-nh' type='text' autocomplete='off'></label></div>" +
                "<datalist id='tvnDsNg'>" + ds.map(function (n) { return "<option value='" + E(n.HoTen) + "'>" + E([n.Ma, n.CCCD].filter(Boolean).join(" · ")) + "</option>"; }).join("") + "</datalist>" +
                "<datalist id='tvnDsDvt'>" + TV_DVT.map(function (d) { return "<option value='" + E(d) + "'>"; }).join("") + "</datalist>" +
                "<h4 class='tvn-bk-tieu'>Bảng kê vừa nhập <small class='tvn-tong'></small></h4><div class='tvn-bk'><p class='ghichu'>Chưa có dòng nào.</p></div></div>";
            var soN = function (v) { return so(String(v || "").replace(/\./g, "").replace(",", ".")); };
            var tinh = function ($w) { var tt = Math.round(soN($w.find(".tvn-sl").val()) * soN($w.find(".tvn-dg").val())); $w.find(".tvn-tt").val(tt ? soDep(tt) : ""); return tt; };
            var veBK = function ($w) {
                var tong = daNhap.reduce(function (a2, x) { return a2 + x.tt; }, 0);
                $w.find(".tvn-tong").text(daNhap.length ? "— " + daNhap.length + " dòng · " + soDep(tong) : "");
                $w.find(".tvn-bk").html(daNhap.length ? "<table class='tbl-ad__b'><thead><tr><th>#</th><th>Dự án</th><th>Người nhận</th><th>Nội dung</th><th>ĐVT</th><th>SL</th><th>Đơn giá</th><th>Thành tiền</th></tr></thead><tbody>" +
                    daNhap.map(function (x, i) { return "<tr><td>" + (i + 1) + "</td><td>" + E(x.da) + "</td><td>" + E(x.ten) + "</td><td>" + E(x.nd || "") + "</td><td>" + E(x.dvt || "") + "</td><td class='n'>" + E(x.sl) + "</td><td class='n'>" + soDep(x.dg) + "</td><td class='n'><b>" + soDep(x.tt) + "</b></td></tr>"; }).join("") +
                    "</tbody><tfoot><tr><td colspan='7'><b>Tổng</b></td><td class='n'><b>" + soDep(tong) + "</b></td></tr></tfoot></table>" : "<p class='ghichu'>Chưa có dòng nào.</p>");
            };
            var luu = function ($w, win, tiep) {
                var ten = $.trim($w.find(".tvn-ten").val()), da = $w.find(".tvn-da").val(), sl = soN($w.find(".tvn-sl").val()), dg = soN($w.find(".tvn-dg").val());
                if (!da) { showErrorNotify("Chọn dự án."); return false; } if (!ten) { showErrorNotify("Nhập người nhận."); return false; } if (!sl || !dg) { showErrorNotify("Nhập số lượng và đơn giá."); return false; }
                var n = nguoi[bo(ten)] || {}, p = { HanhDong: "LUU", HoTen: ten, DuAnId: da, NoiDung: $.trim($w.find(".tvn-nd").val()) || null, DonVi: $.trim($w.find(".tvn-dvt").val()) || null,
                    SoLuong: sl, DonGia: dg, CCCD: $.trim($w.find(".tvn-cccd").val()) || null, SoTaiKhoan: $.trim($w.find(".tvn-stk").val()) || null, NganHang: $.trim($w.find(".tvn-nh").val()) || null, LyDo: "Nhập nhanh CTV (mẫu 13)" };
                if (n.NhanSuId) p.NhanSuId = n.NhanSuId;
                goi("tv", p).then(function (d) {
                    if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                    daNhap.push({ da: $w.find(".tvn-da option:selected").text(), ten: ten, nd: p.NoiDung, dvt: p.DonVi, sl: sl.toLocaleString("vi-VN"), dg: dg, tt: Math.round(sl * dg) }); veBK($w);
                    if (d && d.Dong) { TV = d; } kho = {};
                    if (tiep) { $w.find(".tvn-ten, .tvn-sl, .tvn-cccd, .tvn-stk, .tvn-nh, .tvn-tt").val(""); $w.find(".tvn-ten").trigger("focus"); }
                    else { win.close(); mo("thoivu"); }
                    if (w.showSuccessNotify) w.showSuccessNotify("Đã thêm: " + ten + " · " + soDep(Math.round(sl * dg)));
                }, function (m) { showErrorNotify(m); });
                return false;
            };
            var hd = hopThoai("Nhập nhanh chấm công CTV / khoán — tháng " + k.thang + "/" + k.nam, h,
                [["<i class='fas fa-plus'></i> Lưu & nhập tiếp", function ($w, win) { return luu($w, win, true); }, "is-xanhd"], ["<i class='fas fa-save'></i> Lưu & đóng", function ($w, win) { return luu($w, win, false); }],
                 ["Đóng", function () { if (daNhap.length) mo("thoivu"); }]], 860);
            hd.$w.on("input", ".tvn-sl, .tvn-dg", function () { tinh(hd.$w); })
                .on("change", ".tvn-ten", function () { var n = nguoi[bo(this.value)]; if (n) { hd.$w.find(".tvn-cccd").val(n.CCCD || ""); hd.$w.find(".tvn-stk").val(n.SoTaiKhoan || ""); hd.$w.find(".tvn-nh").val(n.NganHang || ""); } })
                .on("keydown", "input", function (e) { if (e.key === "Enter") { e.preventDefault(); luu(hd.$w, hd.win, true); } });
            setTimeout(function () { hd.$w.find(hd.$w.find(".tvn-da").val() ? ".tvn-ten" : ".tvn-da").trigger("focus"); }, 60);
        });
    }
    // đọc .xlsx (mọi sheet) → mảng dòng; tự nhận dòng tiêu đề có «họ … tên»
    function docXlsxBang(file) {
        var dd = $.Deferred(), fr = new FileReader(); fr.onerror = function () { dd.reject("Không đọc được tệp."); };
        fr.onload = function () {
            if (/\.csv$/i.test(file.name)) { var txt = new TextDecoder("utf-8").decode(fr.result); return dd.resolve([{ ten: file.name, dong: txt.split(/\r?\n/).map(function (l) { return l.split(/[,;\t](?=(?:[^"]*"[^"]*")*[^"]*$)/).map(function (z) { return z.replace(/^"|"$/g, "").trim(); }); }) }]); }
            if (!w.JSZip) return dd.reject("Trang chưa nạp thư viện đọc Excel (JSZip).");
            (JSZip.loadAsync ? JSZip.loadAsync(fr.result) : new Promise(function (ok) { ok(new JSZip(fr.result)); })).then(function (z) {
                var doc = function (p) { var f = z.file(p); return !f ? Promise.resolve("") : f.async ? f.async("string") : Promise.resolve(f.asText()); }, xml = function (t) { return new DOMParser().parseFromString(t, "application/xml"); };
                return Promise.all([doc("xl/workbook.xml"), doc("xl/_rels/workbook.xml.rels"), doc("xl/sharedStrings.xml")]).then(function (r0) {
                    var wb = xml(r0[0]), rel = xml(r0[1]), ss = r0[2] ? Array.prototype.map.call(xml(r0[2]).getElementsByTagName("si"), function (si) { return Array.prototype.map.call(si.getElementsByTagName("t"), function (t) { return t.textContent; }).join(""); }) : [];
                    return Promise.all(Array.prototype.map.call(wb.getElementsByTagName("sheet"), function (sh) {
                        var rid = sh.getAttribute("r:id") || sh.getAttributeNS("http://schemas.openxmlformats.org/officeDocument/2006/relationships", "id");
                        var tg = Array.prototype.filter.call(rel.getElementsByTagName("Relationship"), function (x) { return x.getAttribute("Id") === rid; })[0].getAttribute("Target").replace(/^\/?(xl\/)?/, "");
                        return doc("xl/" + tg).then(function (t) { var x = xml(t), dong = [];
                            Array.prototype.forEach.call(x.getElementsByTagName("row"), function (rw) { var hang = []; Array.prototype.forEach.call(rw.getElementsByTagName("c"), function (cc) {
                                var ref = cc.getAttribute("r") || "", col = ref.replace(/\d+/g, ""), n = 0; for (var q = 0; q < col.length; q++) n = n * 26 + col.charCodeAt(q) - 64;
                                var v = (cc.getElementsByTagName("v")[0] || {}).textContent, ty = cc.getAttribute("t"); if (ty === "s") v = ss[+v]; else if (ty === "inlineStr") v = (cc.getElementsByTagName("t")[0] || {}).textContent;
                                hang[n - 1] = v == null ? "" : String(v); }); dong.push(hang); });
                            return { ten: sh.getAttribute("name"), dong: dong }; }); }));
                });
            }).then(function (ds) { dd.resolve(ds); }, function (e) { dd.reject(String(e)); });
        };
        fr.readAsArrayBuffer(file); return dd.promise();
    }
    // nhận cột theo tiêu đề → dòng import
    function tvTachBang(bang) {
        var kq = []; (bang || []).forEach(function (b) {
            var rows = b.dong || [], hi = -1; for (var q = 0; q < Math.min(rows.length, 15); q++) { var t = bo((rows[q] || []).join(" | ")); if (/ho (va )?ten|ten don vi thu huong|ho ten/.test(t)) { hi = q; break; } } if (hi < 0) return;
            var dau = (rows[hi] || []).map(function (z) { return bo(z); }), tim = function (re) { for (var q2 = 0; q2 < dau.length; q2++) if (re.test(dau[q2] || "")) return q2; return -1; };
            var cTen = tim(/ho (va )?ten|ten don vi thu huong/), cDa = tim(/noi lam viec|du an|ma du an/), cNd = tim(/noi dung|cong viec|chi tiet thanh toan/), cSl = tim(/so gio|khoi luong|so luong|gio cong/), cDg = tim(/don gia/),
                cTt = tim(/thanh tien|so tien|tong tien|amount/), cTu = tim(/tam ung|da ung|lan 1/), cTk = tim(/so tai khoan|account/), cNh = tim(/ngan hang/), cCc = tim(/cccd|cmnd|can cuoc/), cGc = tim(/ghi chu/);
            var sob = function (v) { if (v == null || v === "") return null; var t2 = String(v).replace(/[()\s]/g, ""); if (/^-?[\d.]+,\d+$/.test(t2)) t2 = t2.replace(/\./g, "").replace(",", "."); else if (/^-?\d{1,3}(\.\d{3})+$/.test(t2)) t2 = t2.replace(/\./g, ""); var n = Number(t2.replace(/,/g, "")); return isFinite(n) ? n : null; };
            for (var q3 = hi + 1; q3 < rows.length; q3++) { var rw = rows[q3] || [], ten = cTen >= 0 ? String(rw[cTen] || "").trim() : ""; if (!ten || /^tong|^cong|^ky ten/.test(bo(ten))) continue;
                var tt = cTt >= 0 ? sob(rw[cTt]) : null, sl = cSl >= 0 ? sob(rw[cSl]) : null;
                if (cTt < 0 && cTk >= 0) for (var q4 = Math.max(cTen, cNh) + 1; q4 < (cNd > q4 ? cNd : rw.length); q4++) { if (q4 === cTk) continue; var z4 = String(rw[q4] || "").trim(); if (/^[\d.,\s]+$/.test(z4) && z4.replace(/\D/g, "").length >= 4) { tt = sob(z4); break; } }   // [02/12] lô chuyển khoản MB: cột số tiền không có tiêu đề
                var _ = 0, dg = cDg >= 0 ? sob(rw[cDg]) : null; if (!tt && !(sl && dg)) continue;
                kq.push({ HoTen: ten, DuAn: cDa >= 0 ? rw[cDa] : null, NoiDung: cNd >= 0 ? rw[cNd] : b.ten, SoLuong: sl, DonGia: dg, ThanhTien: tt, DaTamUng: cTu >= 0 ? sob(rw[cTu]) : 0, SoTaiKhoan: cTk >= 0 ? String(rw[cTk] || "").replace(/\s/g, "") : null, NganHang: cNh >= 0 ? rw[cNh] : null, CCCD: cCc >= 0 ? rw[cCc] : null, GhiChu: cGc >= 0 ? rw[cGc] : null }); }
        }); return kq;
    }
    function tvImport() {
        var h = "<div class='tbl-ad'><p>Chọn tệp <b>.xlsx / .csv</b> (bảng lương thời vụ theo dự án, danh sách chuyển khoản…) hoặc <b>dán</b> bảng từ Excel / Google Sheets (có dòng tiêu đề «Họ và tên», «Thành tiền»/«Số tiền»…).</p>" +
            "<p><input type='file' class='tv-tep' accept='.xlsx,.csv'></p><textarea class='form-control tv-dan' rows='5' placeholder='…hoặc dán bảng vào đây'></textarea>" +
            "<p class='mt-2'><label>Dự án mặc định cho dòng không ghi dự án <select class='form-control tv-da'><option value=''>— tự nhận theo nơi làm việc / ghi chú —</option>" + (TV.DuAn || []).map(function (d) { return "<option value='" + E(d.MaDuAn) + "'>" + E(d.MaDuAn + " — " + d.TenDuAn) + "</option>"; }).join("") + "</select></label></p><p><label>📎 Tệp minh chứng (đính kèm đối chứng, dữ liệu vẫn quản lý theo dòng) <select class='form-control tv-tepmc'><option value=''>— chưa gắn —</option></select></label></p><div class='tv-xt'></div></div>";
        var ds = [], hd = hopThoai("Import chi trả thời vụ — tháng " + ky().thang + "/" + ky().nam, h, [["Ghi các dòng MỚI", function ($w, win) { ghi(win); return false; }, "is-xanhd"], ["Đóng"]], 1000);
        goi("tep-ds", { HanhDong: "DS", Nam: ky().nam, Thang: ky().thang }).then(function (d) { var l = (d.Dong || []).filter(function (x) { return x.KieuTep !== "thumuc"; }).sort(function (a, b) { return (/THOIVU|CK_CTV/.test(b.Loai) ? 1 : 0) - (/THOIVU|CK_CTV/.test(a.Loai) ? 1 : 0); });
            hd.tepDs = l; hd.$w.find(".tv-tepmc").append(l.map(function (x) { return "<option value='" + E(x.Id) + "'>" + E((TEN_LOAI_TEP[x.Loai] || x.Loai) + " · " + x.TenFile + (x.MaDuAn ? " · " + x.MaDuAn : "")) + "</option>"; }).join("")); });
        var chonTepTheoTen = function (ten) { var b0 = bo(String(ten || "").replace(/\.[^.]+$/, "")); (hd.tepDs || []).some(function (x) { if (bo(String(x.TenFile).replace(/\.[^.]+$/, "")) === b0) { hd.$w.find(".tv-tepmc").val(x.Id); return true; } }); };
        var xemTruoc = function (bang) { ds = tvTachBang(bang); var da = hd.$w.find(".tv-da").val(), tep = hd.$w.find(".tv-tepmc").val() || null; ds.forEach(function (z) { if (!z.DuAn && da) z.DuAn = da; z.TepId = tep; });
            if (!ds.length) return hd.$w.find(".tv-xt").html("<p class='do'>Không nhận được dòng nào (cần dòng tiêu đề có «Họ và tên» và cột tiền).</p>");
            goi("tv-ds", { HanhDong: "IMPORT", Ghi: 0, Dong: ds }).then(function (d) {
                hd.$w.find(".tv-xt").html("<p><b>" + d.SoMoi + "</b> mới · " + d.SoTrung + " trùng (bỏ qua) · <span class='do'>" + d.SoLoi + " lỗi</span></p><table class='tbl-ad__b'><thead><tr><th>#</th><th>Họ tên</th><th>Dự án</th><th>Nội dung</th><th>SL</th><th>Đơn giá</th><th>Thành tiền</th><th>Đã ứng</th><th>Hồ sơ</th><th>📎</th><th>Trạng thái</th></tr></thead><tbody>" +
                    (d.Dong || []).map(function (z) { return "<tr><td>" + z.Stt + "</td><td>" + E(z.HoTen) + "</td><td>" + E(z.MaDuAn || z.DuAnTxt || "") + "</td><td>" + E((z.NoiDung || "").slice(0, 40)) + "</td><td class='n'>" + n1(z.SoLuong) + "</td><td class='n'>" + n0(z.DonGia) + "</td><td class='n'>" + n0(z.ThanhTien) + "</td><td class='n'>" + n0(z.DaTamUng) + "</td><td>" + (z.CoHoSo ? "✓" : "") + "</td><td>" + (z.TenTep ? "<span title='" + E(z.TenTep) + "'>📎</span>" : "") + "</td><td class='" + (/LỖI/.test(z.TrangThai) ? "do" : /TRÙNG/.test(z.TrangThai) ? "mo" : "") + "'>" + E(z.TrangThai) + "</td></tr>"; }).join("") + "</tbody></table>");
            }, function (m) { showErrorNotify(m); }); };
        hd.$w.on("change", ".tv-tep", function () { var f = this.files && this.files[0]; if (!f) return; docXlsxBang(f).then(function (b) { hd.tenTep = f.name; chonTepTheoTen(f.name); xemTruoc(b); }, function (m) { showErrorNotify(m); }); })
             .on("input", ".tv-dan", function () { var t = this.value; if (!t.trim()) return; hd.tenTep = "dán"; xemTruoc([{ ten: "dán", dong: t.split(/\r?\n/).map(function (l) { return l.split("\t"); }) }]); })
             .on("change", ".tv-da, .tv-tepmc", function () { var f = hd.$w.find(".tv-tep")[0].files[0]; if (f) $(hd.$w.find(".tv-tep")).trigger("change"); else hd.$w.find(".tv-dan").trigger("input"); });
        function ghi(win) { if (!ds.length) return showErrorNotify("Chưa có dòng để ghi."); if (!w.confirm("Ghi các dòng MỚI vào chi trả thời vụ tháng " + ky().thang + "/" + ky().nam + "? (lưu vết, phục hồi theo lần)")) return;
            tvGhi({ HanhDong: "IMPORT", Ghi: 1, Nguon: "import:" + (hd.tenTep || ""), Dong: ds }, "Đã import — xem đối chiếu chi phí dự án ở đầu sheet.").then(function () { win.close(); }); }
    }
    function tvKeThua() {
        goi("tv-ds", { HanhDong: "KETHUA", Ghi: 0, Nam: ky().nam, Thang: ky().thang }).then(function (d) {
            var ds = d.Dong || [], n = ds.filter(function (z) { return /^KẾ THỪA/.test(z.TrangThai); }).length;
            var h = "<div class='tbl-ad'><p>Dòng lương khoán thời vụ (loại 9) đã lưu tháng " + ky().thang + "/" + ky().nam + " → dòng chi trả (liên kết, <b>không đổi tiền</b> ở lương khoán). Dòng job tự chép tháng trước bị loại (nghi vấn).</p><table class='tbl-ad__b'><thead><tr><th>Họ tên</th><th>Dự án (nhận theo ghi chú)</th><th>Thành tiền</th><th>Ghi chú</th><th>Trạng thái</th></tr></thead><tbody>" +
                ds.map(function (z) { return "<tr><td>" + E(z.HoTen) + "</td><td>" + E(z.MaDuAn || "—") + "</td><td class='n'>" + n0(z.ThanhTien) + "</td><td>" + E(z.GhiChu || "") + "</td><td class='" + (/NGHI VẤN/.test(z.TrangThai) ? "do" : "") + "'>" + E(z.TrangThai) + "</td></tr>"; }).join("") + "</tbody></table></div>";
            var hd = hopThoai("Kế thừa lương khoán thời vụ — " + ky().thang + "/" + ky().nam, h, (n && !TV.Khoa ? [["Kế thừa " + n + " dòng", function () { tvGhi({ HanhDong: "KETHUA", Ghi: 1 }, "Đã kế thừa " + n + " dòng."); }, "is-xanhd"]] : []).concat([["Đóng"]]), 980);
        }, function (m) { showErrorNotify(m); });
    }
    function tvLichSu() {
        goi("tv-ds", { HanhDong: "LS" }).then(function (d) {
            var ls = d.LichSu || [], ten = { THEM: "Thêm", SUA: "Sửa", XOA: "Xoá", PHUCHOI: "Phục hồi" };
            var h = "<div class='tbl-ad'>" + (ls.length ? "<table class='tbl-ad__b'><thead><tr><th>Lúc</th><th>Người</th><th>Loại</th><th>Thao tác</th><th>Đối tượng</th><th>Số trước → sau</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                ls.map(function (l) { return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + (l.Bang === "CP" ? "Chi phí dự án" : "Chi trả") + "</td><td>" + E(ten[l.ThaoTac] || l.ThaoTac) + "</td><td>" + E(l.HoTen || "") + "</td><td class='n'>" + n0(l.TienCu) + " → " + n0(l.TienMoi) + "</td><td>" + E(l.LyDo || "") + "</td><td>" +
                    (l.DaPhucHoi ? "<i>đã phục hồi</i>" : TV.Khoa ? "" : "<a href='#' data-tvph='" + E(l.LanId) + "'>↺ Phục hồi lần này</a>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Chưa có thay đổi.</p>") + "</div>";
            var hd = hopThoai("Lịch sử chi trả thời vụ — " + ky().thang + "/" + ky().nam, h, [["Đóng"]], 1000);
            hd.$w.on("click", "[data-tvph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi về trước lần thay đổi này?")) return; hd.win.close(); tvGhi({ HanhDong: "PHUCHOI", LanId: this.getAttribute("data-tvph") }, "Đã phục hồi."); });
        });
    }
    $(document).on("click", "#slThan [data-tv]", function () { var a = this.getAttribute("data-tv");
        if (a === "them") tvThem(); else if (a === "nhanh") tvNhanh(); else if (a === "import") tvImport(); else if (a === "kethua") tvKeThua(); else if (a === "ls") tvLichSu();
        else if (a === "mau") { var csv = "\ufeffHọ và tên,Mã dự án,Nội dung,ĐVT,Số lượng,Đơn giá,Thành tiền,Đã tạm ứng,Số tài khoản,Ngân hàng,CCCD,Ghi chú\n"; var bl = new Blob([csv], { type: "text/csv;charset=utf-8" }), a2 = document.createElement("a"); a2.href = URL.createObjectURL(bl); a2.download = "mau_chi_tra_thoi_vu.csv"; a2.click(); } })
      .on("click", "#slThan [data-tvcp]", function () { if (!w.confirm("Đưa chi phí dự án tháng " + ky().thang + "/" + ky().nam + " = tổng chi tiết thời vụ? (sửa dòng chi phí liên kết hoặc tạo mới; lưu vết, phục hồi được)")) return; tvGhi({ HanhDong: "DONGBO_CP", DuAnId: this.getAttribute("data-tvcp") }, "Đã đồng bộ chi phí dự án."); })
      .on("contextmenu", "#slThan td[data-r]", function (e) { if (!ve || ve.s.ghi !== "tv") return; var x = ve.dong[+this.getAttribute("data-r")], c = ve.s.cot[+this.getAttribute("data-j")]; if (!x || !x.Id) return; e.preventDefault(); e.stopImmediatePropagation(); tvMenuO(x, c); });
    /* ===== [02/12] TỆP CHỨNG TỪ ĐÃ CHI TRẢ (đối chứng): liên kết Drive / tệp tải lên theo kỳ · loại · dự án — tep-ds / tep (luong_tep_chitra_02-12.sql) ===== */
    var TEN_LOAI_TEP = { LUONG_NV: "Lương nhân viên", CK_CTV: "Chuyển khoản CTV", THOIVU: "Thời vụ / CTV dự án", BHXH: "Bảo hiểm xã hội", SAOKE: "Sao kê ngân hàng", CHIPHI: "Chi phí", CHAMCONG: "Chấm công", THANGLUONG: "Thang lương", HOSO_NS: "Hồ sơ nhân sự / CCCD", KHAC: "Khác" };
    function urlTep(x, tai) {
        if (!x.DriveId) return null; var gs = x.KieuTep === "gsheet";
        if (x.KieuTep === "thumuc") return "https://drive.google.com/drive/folders/" + x.DriveId;   // thư mục (CCCD…): mở thư mục, tải cả thư mục từ Drive
        if (tai) return gs ? "https://docs.google.com/spreadsheets/d/" + x.DriveId + "/export?format=xlsx" : "https://drive.google.com/uc?export=download&id=" + x.DriveId;
        return gs ? "https://docs.google.com/spreadsheets/d/" + x.DriveId + "/edit" : "https://drive.google.com/file/d/" + x.DriveId + "/view";
    }
    function taiTepLen(x) { goi("tep-ds", { HanhDong: "TAI", Id: x.Id }).then(function (d) { if (!d || !d.NoiDung) return showErrorNotify("Tệp không có nội dung.");
        var bin = atob(d.NoiDung), u = new Uint8Array(bin.length); for (var q = 0; q < bin.length; q++) u[q] = bin.charCodeAt(q);
        var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([u])); a.download = d.TenFile || "tep"; a.click(); }, function (m) { showErrorNotify(m); }); }
    function moTepChiTra(loc) {
        loc = loc || {}; var k = $.extend({}, ky()); if (loc.thang) k.thang = loc.thang;
        goi("tep-ds", { HanhDong: "DS", Nam: k.nam, Thang: loc.caNam ? null : k.thang, DuAnId: loc.duAnId || null, Loai: loc.loai || null }).then(function (d) {
            var ds = d.Dong || [], nhom = {}; ds.forEach(function (x) { var g0 = x.Thang === k.thang || (x.ThangDen && k.thang >= x.Thang && k.thang <= x.ThangDen) || loc.caNam ? x.Loai : "_khac"; (nhom[g0] = nhom[g0] || []).push(x); });
            var dem = {}; (d.DemThang || []).forEach(function (z) { dem[z.Thang] = z.SoTep; });
            var dai = "<div class='ct-dai' role='tablist' aria-label='Chọn tháng'>" + [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(function (m) { return "<button type='button' class='sl-nut" + (!loc.caNam && m === k.thang ? " is-dang" : "") + "' data-tepm='" + m + "' title='Tháng " + m + ": " + (dem[m] || 0) + " tệp'>T" + m + (dem[m] ? "<small> " + dem[m] + "</small>" : "") + "</button>"; }).join("") +
                "<button type='button' class='sl-nut' data-tep='ql' title='🗂 Quản lý chứng từ theo tháng (ma trận loại × tháng)'><i class='fas fa-th' aria-hidden='true'></i><span class='sl-an'>Quản lý theo tháng</span></button></div>";
            var h = "<div class='tbl-ad tep-ct'>" + dai + "<p>Chứng từ lương đã chi trả — " + (loc.caNam ? "năm " + k.nam : "tháng <b>" + k.thang + "/" + k.nam + "</b>") + (loc.loai ? " · " + E(TEN_LOAI_TEP[loc.loai] || loc.loai) + " <a href='#' data-tep='boloai'>(bỏ lọc loại)</a>" : "") + (loc.tenDuAn ? " · dự án <b>" + E(loc.tenDuAn) + "</b>" : "") +
                ". Bấm <b>Mở</b> để xem trên Drive, <b>Tải</b> để tải bản gốc đối chứng.</p><div class='tv-nut'><button type='button' class='sl-nut' data-tep='them'><i class='fas fa-link' aria-hidden='true'></i><span>Thêm liên kết Drive</span></button>" +
                "<button type='button' class='sl-nut' data-tep='len'><i class='fas fa-upload' aria-hidden='true'></i><span>Tải tệp lên</span></button><button type='button' class='sl-nut' data-tep='canam'><i class='fas fa-calendar' aria-hidden='true'></i><span>" + (loc.caNam ? "Chỉ tháng này" : "Cả năm") + "</span></button>" +
                "<button type='button' class='sl-nut' data-tep='ls' title='Lịch sử thay đổi + phục hồi'><i class='fas fa-history' aria-hidden='true'></i><span class='sl-an'>Lịch sử</span></button></div>";
            var thuTu = Object.keys(TEN_LOAI_TEP).concat(["_khac"]);
            thuTu.forEach(function (lo) { var l = nhom[lo]; if (!l || !l.length) return;
                h += "<h6>" + (lo === "_khac" ? "Chưa rõ tháng / dùng chung cả năm" : TEN_LOAI_TEP[lo] || lo) + " <small class='mo'>(" + l.length + ")</small></h6><table class='tbl-ad__b'><tbody>" +
                    l.map(function (x) { var i = ds.indexOf(x), thieu = [].concat(x.Thang == null ? ["tháng"] : [], !x.MaDuAn && /THOIVU|HOSO_NS|CHIPHI|CHAMCONG/.test(x.Loai) ? ["dự án"] : []);
                        return "<tr" + (thieu.length ? " class='tep-thieu' title='" + E("⚠ Thiếu thông tin: " + thieu.join(", ") + " — bấm ✎ để bổ sung") + "'" : "") + "><td>" + (thieu.length ? "<span class='do'>⚠</span> " : "") + "<i class='fas fa-" + (x.KieuTep === "thumuc" ? "folder" : x.KieuTep === "pdf" ? "file-pdf" : x.KieuTep === "anh" ? "file-image" : x.CoNoiDung ? "file" : "file-excel") + "' aria-hidden='true'></i> " + E(x.TenFile) +
                        (x.ThangDen ? " <small class='ct-khoang' title='Tệp phủ nhiều tháng'>T" + x.Thang + "–T" + x.ThangDen + "</small>" : "") + (x.MaDuAn ? " <small class='mo'>· " + E(x.MaDuAn) + "</small>" : "") + (x.ThuMuc ? "<br><small class='mo'>" + E(x.ThuMuc) + "</small>" : "") + (x.GhiChu ? "<br><small>💬 " + E(x.GhiChu) + "</small>" : "") + "</td>" +
                        "<td style='white-space:nowrap'>" + (x.DriveId ? "<a class='sl-nut' target='_blank' rel='noopener' href='" + E(urlTep(x)) + "'>Mở</a> <a class='sl-nut' target='_blank' rel='noopener' href='" + E(urlTep(x, 1)) + "'>Tải</a>" : "<button type='button' class='sl-nut' data-tept='" + i + "'>Tải</button>") +
                        " <button type='button' class='sl-nut' data-teps='" + i + "' title='Sửa tháng / loại / dự án / ghi chú'><i class='fas fa-pen' aria-hidden='true'></i></button> <button type='button' class='sl-nut' data-tepx='" + i + "' title='Xoá khỏi danh mục (phục hồi được)'><i class='fas fa-trash' aria-hidden='true'></i></button></td></tr>"; }).join("") + "</tbody></table>"; });
            if (!ds.length) h += "<p class='mo'>Chưa có tệp nào.</p>";
            var hd = hopThoai("📎 Tệp chứng từ đã chi trả", h + "</div>", [["Đóng"]], 1000);
            var chonLoai = function (v) { return "<select class='form-control tep-loai'>" + Object.keys(TEN_LOAI_TEP).map(function (lo) { return "<option value='" + lo + "'" + (lo === v ? " selected" : "") + ">" + TEN_LOAI_TEP[lo] + "</option>"; }).join("") + "</select>"; };
            var ghi = function (p, ok) { return goi("tep", $.extend({ Nam: k.nam }, p)).then(function (r0) { if (r0 && r0.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify(ok); hd.win.close(); moTepChiTra(loc); }, function (m) { showErrorNotify(m); }); };
            var form = function (tieu, x, them, cb) {
                var h2 = "<div class='tbl-ad'>" + (them === "lk" ? "<label class='d-block'>Liên kết Google Drive<input class='form-control tep-url' placeholder='https://drive.google.com/file/d/…'></label>" : them === "len" ? "<label class='d-block'>Chọn tệp (≤ 10 MB)<input type='file' class='form-control tep-file'></label>" : "") +
                    "<label class='d-block'>Tên tệp<input class='form-control tep-ten' value='" + E(x.TenFile || "") + "'></label><div style='display:flex;gap:8px;flex-wrap:wrap'><label>Tháng<input type='number' min='1' max='12' class='form-control tep-thang' value='" + (x.Thang == null ? "" : x.Thang) + "' style='width:90px'></label><label title='Tệp phủ nhiều tháng (sao kê quý, tổng hợp năm…) — để trống nếu chỉ 1 tháng'>Đến tháng<input type='number' min='1' max='12' class='form-control tep-thangden' value='" + (x.ThangDen == null ? "" : x.ThangDen) + "' style='width:90px'></label><label>Loại" + chonLoai(x.Loai || "KHAC") + "</label>" +
                    "<label>Dự án<select class='form-control tep-da'><option value=''>—</option>" + ((TV && TV.DuAn) || []).map(function (q) { return "<option value='" + E(q.Id) + "'" + (String(q.Id).toLowerCase() === String(x.DuAnId || "").toLowerCase() ? " selected" : "") + ">" + E(q.MaDuAn) + "</option>"; }).join("") + "</select></label></div>" +
                    "<label class='d-block'>Ghi chú<input class='form-control tep-gc' value='" + E(x.GhiChu || "") + "'></label></div>";
                return hopThoai(tieu, h2, [["Lưu", function ($w) { var p = { Thang: +$w.find(".tep-thang").val() || null, ThangDen: +$w.find(".tep-thangden").val() || null, Loai: $w.find(".tep-loai").val(), DuAnId: $w.find(".tep-da").val() || null, TenFile: $.trim($w.find(".tep-ten").val()) || null, GhiChu: $.trim($w.find(".tep-gc").val()) };
                    cb(p, $w); return false; }, "is-xanhd"], ["Đóng"]], 620); };
            hd.$w.on("click", "[data-tep]", function () { var a = this.getAttribute("data-tep");
                if (a === "canam") { hd.win.close(); return moTepChiTra($.extend({}, loc, { caNam: !loc.caNam })); }
                if (a === "ql") { hd.win.close(); return moQLChungTu(); }
                if (a === "boloai") { hd.win.close(); return moTepChiTra($.extend({}, loc, { loai: null })); }
                if (a === "ls") return goi("tep-ds", { HanhDong: "LS", Nam: k.nam }).then(function (d2) { var ls = d2.LichSu || [];
                    var h3 = "<div class='tbl-ad'><table class='tbl-ad__b'><tbody>" + ls.map(function (l) { return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + E(l.ThaoTac) + "</td><td>" + E(l.TenFile || "") + "</td><td>" + E(l.LyDo || "") + "</td><td>" + (l.DaPhucHoi ? "<i>đã phục hồi</i>" : "<a href='#' data-tepph='" + E(l.LanId) + "'>↺ Phục hồi</a>") + "</td></tr>"; }).join("") + "</tbody></table></div>";
                    var f3 = hopThoai("Lịch sử tệp chứng từ", h3, [["Đóng"]], 900); f3.$w.on("click", "[data-tepph]", function (e) { e.preventDefault(); f3.win.close(); ghi({ HanhDong: "PHUCHOI", LanId: this.getAttribute("data-tepph") }, "Đã phục hồi."); }); });
                form(a === "them" ? "Thêm liên kết Drive" : "Tải tệp lên", { Thang: loc.caNam ? null : k.thang, Loai: loc.duAnId ? "THOIVU" : "KHAC", DuAnId: loc.duAnId }, a === "them" ? "lk" : "len", function (p, $w) {
                    if (a === "them") { var u = $.trim($w.find(".tep-url").val()); if (!u) return showErrorNotify("Dán liên kết Drive."); return ghi($.extend(p, { HanhDong: "LUU", Url: u }), "Đã thêm tệp."); }
                    var fi = $w.find(".tep-file")[0].files[0]; if (!fi) return showErrorNotify("Chọn tệp."); if (fi.size > 10485760) return showErrorNotify("Tệp lớn hơn 10 MB — lưu lên Drive rồi gắn liên kết.");
                    var fr = new FileReader(); fr.onload = function () { ghi($.extend(p, { HanhDong: "LUU", TenFile: p.TenFile || fi.name, NoiDung: String(fr.result).split(",")[1] }), "Đã tải tệp lên."); }; fr.readAsDataURL(fi); });
            }).on("click", "[data-tepm]", function () { hd.win.close(); moTepChiTra($.extend({}, loc, { thang: +this.getAttribute("data-tepm"), caNam: false })); })
              .on("click", "[data-tept]", function () { taiTepLen(ds[+this.getAttribute("data-tept")]); })
              .on("click", "[data-teps]", function () { var x = ds[+this.getAttribute("data-teps")]; form("Sửa phân loại — " + x.TenFile, x, null, function (p) { ghi($.extend(p, { HanhDong: "LUU", Id: x.Id }), "Đã lưu."); }); })
              .on("click", "[data-tepx]", function () { var x = ds[+this.getAttribute("data-tepx")], ly = w.prompt("Xoá «" + x.TenFile + "» khỏi danh mục? (tệp gốc trên Drive vẫn giữ) Lý do:", ""); if (ly === null) return; ghi({ HanhDong: "XOA", Id: x.Id, LyDo: ly || null }, "Đã xoá khỏi danh mục."); });
        }, function (m) { showErrorNotify(m); });
    }
    /* [02/12] gắn tệp minh chứng cho dòng chi trả thời vụ (dòng / cả dự án chưa gắn) — dữ liệu theo dòng, tệp chỉ để đối chứng */
    function tvGanTep(x) {
        goi("tep-ds", { HanhDong: "DS", Nam: ky().nam, Thang: ky().thang }).then(function (d) {
            var l = (d.Dong || []).filter(function (t) { return t.KieuTep !== "thumuc"; }), cungDA = (TV.Dong || []).filter(function (t) { return t.Id && !t.TepId && String(t.DuAnId || "") === String(x.DuAnId || ""); });
            l.sort(function (a, b) { var da = function (t) { return (String(t.DuAnId || "").toLowerCase() === String(x.DuAnId || "").toLowerCase() ? 2 : 0) + (/THOIVU|CK_CTV/.test(t.Loai) ? 1 : 0); }; return da(b) - da(a); });
            var h = "<div class='tbl-ad'><p>Chọn tệp chứng từ tháng " + ky().thang + "/" + ky().nam + " làm minh chứng cho <b>" + E(x.HoTen) + "</b>" + (x.MaDuAn ? " · " + E(x.MaDuAn) : "") + ".</p><select class='form-control tv-gtep'><option value=''>— bỏ gắn —</option>" +
                l.map(function (t) { return "<option value='" + E(t.Id) + "'" + (String(t.Id).toLowerCase() === String(x.TepId || "").toLowerCase() ? " selected" : "") + ">" + E((TEN_LOAI_TEP[t.Loai] || t.Loai) + " · " + t.TenFile + (t.MaDuAn ? " · " + t.MaDuAn : "")) + "</option>"; }).join("") + "</select>" +
                (cungDA.length > 1 ? "<label class='mt-2 d-block'><input type='checkbox' class='tv-gall'> Gắn cho cả " + cungDA.length + " dòng chưa có minh chứng của " + E(x.MaDuAn || "nhóm chưa gán dự án") + "</label>" : "") + "</div>";
            hopThoai("📎 Tệp minh chứng", h, [["Lưu", function ($w, win) { var tep = $w.find(".tv-gtep").val() || null, ds = $w.find(".tv-gall").prop("checked") ? cungDA : [x];
                if (ds.indexOf(x) < 0) ds = ds.concat([x]); var p0 = $.when(); ds.forEach(function (t) { p0 = p0.then(function () { return goi("tv", { HanhDong: "LUU", Id: t.Id, TepId: tep, LyDo: "Gắn tệp minh chứng" }); }); });
                p0.then(function () { if (w.showSuccessNotify) w.showSuccessNotify("Đã gắn minh chứng cho " + ds.length + " dòng."); win.close(); kho = {}; mo(dang); }, function (m) { showErrorNotify(m); }); return false; }, "is-xanhd"], ["Đóng"]], 760);
        }, function (m) { showErrorNotify(m); });
    }
    /* [02/12] QUẢN LÝ CHỨNG TỪ THEO THÁNG: ma trận loại × tháng (tệp phủ nhiều tháng — sao kê quý, tổng hợp năm — tính ở mọi tháng), bấm ô → danh sách tháng đó */
    function moQLChungTu() {
        var k = ky(); goi("tep-ds", { HanhDong: "DS", Nam: k.nam, Thang: k.thang }).then(function (d) {
            var mt = {}, loai = {}; (d.MaTran || []).forEach(function (z) { (mt[z.Loai] = mt[z.Loai] || {})[z.Thang] = z; loai[z.Loai] = 1; });
            var dem = {}; (d.DemThang || []).forEach(function (z) { dem[z.Thang] = z.SoTep; });
            var th = []; for (var m = 1; m <= 12; m++) th.push(m);
            var h = "<div class='tbl-ad ct-qt'><p>Chứng từ lương đã chi trả năm <b>" + k.nam + "</b> theo tháng. Bấm số để mở danh sách tháng đó (mở / tải bản gốc, sửa tháng · loại · dự án, thêm liên kết / tải lên). <span class='do'>⚠</span> = thiếu dự án.</p><div class='ct-cuon'><table class='tbl-ad__b'><thead><tr><th>Loại chứng từ</th>" +
                th.map(function (m) { return "<th class='n" + (m === k.thang ? " ct-dang" : "") + "'>T" + m + "</th>"; }).join("") + "<th class='n' title='Chưa rõ tháng'>?</th></tr></thead><tbody>" +
                Object.keys(TEN_LOAI_TEP).filter(function (lo) { return loai[lo]; }).map(function (lo) { var r = mt[lo] || {};
                    return "<tr><td>" + E(TEN_LOAI_TEP[lo]) + "</td>" + th.concat([0]).map(function (m) { var z = r[m]; return "<td class='n" + (m === k.thang ? " ct-dang" : "") + "'>" + (z ? "<a href='#' data-ctm='" + m + "' data-ctl='" + lo + "'>" + z.SoTep + "</a>" + (z.SoThieuDuAn ? "<span class='do' title='" + z.SoThieuDuAn + " tệp thiếu dự án'>⚠</span>" : "") : "<span class='mo'>·</span>") + "</td>"; }).join("") + "</tr>"; }).join("") +
                "</tbody><tfoot><tr><th>Tổng tệp</th>" + th.map(function (m) { return "<th class='n" + (m === k.thang ? " ct-dang" : "") + "'><a href='#' data-ctm='" + m + "'>" + (dem[m] || 0) + "</a></th>"; }).join("") + "<th class='n'>" + (d.ChuaRoThang || 0) + "</th></tr></tfoot></table></div></div>";
            var hd = hopThoai("🗂 Quản lý chứng từ theo tháng — " + k.nam, h, [["Đóng"]], 1100);
            hd.$w.on("click", "[data-ctm]", function (e) { e.preventDefault(); var m = +this.getAttribute("data-ctm"); hd.win.close(); moTepChiTra({ thang: m || null, loai: this.getAttribute("data-ctl") || null, caNam: m === 0, veQL: 1 }); });
        }, function (m) { showErrorNotify(m); });
    }
    if (/[?&]ct=1/.test(location.search)) setTimeout(function () { moQLChungTu(); }, 1800);   // [02/12] lối vào «Chứng từ lương theo tháng» từ menu phân hệ
    $(document).on("click", "#slCTThang", function () { moQLChungTu(); }).on("click", "#slThan [data-tvgan]", function () { var x = (ve && ve.dong || [])[+this.getAttribute("data-tvgan")]; if (x) tvGanTep(x); });
    $(document).on("click", "#slTep", function () { moTepChiTra(); }).on("click", "#slThan [data-tvtep]", function () { moTepChiTra({ duAnId: this.getAttribute("data-tvtep"), tenDuAn: this.getAttribute("data-tvten"), caNam: false }); });
    function moLuuCN() {
        var k0 = ky(); if (DUKIEN[k0.nam + "-" + k0.thang] && !kyHienTai()) return luuBLThang($("#slLuuCN"));
        if (!ve || ve.s.k !== "ns3341") { LUU_CHO = true; return mo("ns3341"); }   // cần sheet Lương chính thức để tính đủ chuỗi liên kết
        var k = ky(), t = k.thang + "/" + k.nam, khoaThang = daChiKhoa() || !!(LD.d && LD.d.DaDuyet);
        var ds = dongCanXem(), ghiDuoc = ds.filter(function (z) { return z.khop && z.lech.length && !z.khoa; }), canXuLy = ds.filter(function (z) { return !z.khop && !z.khoa; });
        var db = DB_QT[k.nam + "-" + k.thang], soDb = +($("#slDongBoQT .sl-dbso").text() || 0);
        var h = "<div class='tbl-ad'><p>Rà soát thay đổi chờ lưu — tháng <b>" + t + "</b>" + (khoaThang ? " · <b class='do'>tháng đã " + (daChiKhoa() ? "chi trả" : "duyệt") + " — chỉ xem; cần sửa thì gửi đề nghị mở khoá</b>" : "") + ".</p>";
        h += "<h6>1. Đồng bộ Quá trình thâm niên ↔ lương khoán ↔ hồ sơ</h6>" + (soDb ? "<label class='lcn-chon'><input type='checkbox' data-lcn='db' checked " + (khoaThang ? "disabled" : "") + "> Ghi " + soDb + " mục đồng bộ (tự phát sinh quá trình / khoán còn thiếu, điền hồ sơ) — chi tiết ở nút «Đồng bộ quá trình»</label>" : "<p class='mo'>Không có mục nào.</p>");
        h += "<h6>2. Bảng lương chính thức: số theo liên kết / công thức khác số đang lưu</h6>" + (ghiDuoc.length ? "<table class='tbl-ad__b'><thead><tr><th><input type='checkbox' data-lcn='tatca' checked " + (khoaThang ? "disabled" : "") + " aria-label='Chọn tất cả'></th><th>Nhân sự</th><th>Thay đổi (đang lưu → mới)</th></tr></thead><tbody>" +
            ghiDuoc.map(function (z, i) { return "<tr><td><input type='checkbox' data-lcn='bl' data-i='" + i + "' checked " + (khoaThang ? "disabled" : "") + "></td><td>" + E(z.x.HoTen) + "</td><td>" + z.lech.map(function (q) { return q.ma + " " + E(q.ten) + ": " + n0(q.luu) + " → <b>" + n0(q.song) + "</b>"; }).join("<br>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Không có dòng nào.</p>");
        if (canXuLy.length) h += "<p class='do'>⚠ " + canXuLy.length + " dòng lệch chuỗi công thức (" + E(canXuLy.map(function (z) { return z.x.HoTen; }).join(", ")) + ") — xử lý ở «Kiểm tra liên kết» trước, chưa lưu ở đây.</p>";
        h += "<h6>3. Ô sửa tay có số liên kết đổi</h6>" + (NGUON_DOI.length ? "<p>" + NGUON_DOI.length + " ô — <a href='#' data-lcn='nd'>chọn Theo số mới / Giữ số sửa</a>.</p>" : "<p class='mo'>Không có.</p>");
        h += "<p class='mo'>Sau khi lưu: các sheet phụ (Phiếu lương, Trích nộp BH, tổng hợp…) tự lấy theo số mới. Mọi dòng ghi đều lưu bản gốc — xem / phục hồi ở «Kiểm tra liên kết» › lịch sử khắc phục và «Đồng bộ quá trình» › các lần đồng bộ.</p></div>";
        var nut = [["Đóng"]]; if (!khoaThang && (soDb || ghiDuoc.length)) nut.unshift(["<i class='fas fa-save' aria-hidden='true'></i> Lưu các mục đã chọn", function ($w, win) { luu($w, win); return false; }, "is-xanhd"]);
        var hd = hopThoai("Lưu cập nhật — rà soát thay đổi tháng " + t, h, nut);
        hd.$w.on("change", "[data-lcn=tatca]", function () { hd.$w.find("[data-lcn=bl]").prop("checked", this.checked); })
             .on("click", "[data-lcn=nd]", function (e) { e.preventDefault(); hd.win.close(); moNguonDoi(); });
        function luu($w, win) {
            var chon = $w.find("[data-lcn=bl]:checked").map(function () { return ghiDuoc[+this.getAttribute("data-i")]; }).get(), coDb = $w.find("[data-lcn=db]").is(":checked") && soDb;
            if (!chon.length && !coDb) return showErrorNotify("Chưa chọn mục nào.");
            var ly = w.prompt("Lưu cập nhật tháng " + t + ": " + (coDb ? soDb + " mục đồng bộ quá trình" : "") + (coDb && chon.length ? " + " : "") + (chon.length ? chon.length + " dòng bảng lương" : "") + ".\nLý do (bắt buộc — lưu vết):", "Rà soát & lưu cập nhật tháng " + t);
            if (ly === null) return; if (!$.trim(ly)) return showErrorNotify("Nhập lý do."); ly = $.trim(ly);
            var demo = false, loi = [], xong = 0, p = $.Deferred().resolve().promise();
            if (coDb) p = p.then(function () { return goi("qt-dongbo", { Nam: k.nam, Thang: k.thang, Ghi: 1 }).then(function (r2) { if (r2 && r2.DemoKhongGhi) demo = true; }, function (m) { loi.push("Đồng bộ quá trình: " + m); }); });
            chon.forEach(function (z) { p = p.then(function () { return ghiBangLuong(z, ly).then(function (d) { xong++; if (d && d.DemoKhongGhi) demo = true; }, function (m) { loi.push(z.x.HoTen + ": " + m); }); }); });
            p.always(function () { win.close(); kho = {}; delete DB_QT[k.nam + "-" + k.thang];
                if (demo) showErrorNotify("Bản demo: không ghi dữ liệu thật."); else if (loi.length) showErrorNotify("Lỗi: " + loi.join("; ")); else if (w.showSuccessNotify) w.showSuccessNotify("Đã lưu cập nhật" + (coDb ? " · đồng bộ quá trình" : "") + (xong ? " · " + xong + " dòng bảng lương" : "") + " (bản gốc lưu, phục hồi được).");
                mo(dang); });
        }
    }
    $(document).on("click", "#slLuuCN", function () { moLuuCN(); });
    function veNutChiTra() {
        var $b = $("#slChiTra"); if (!$b.length) return; var z = kyHienTai(), k = ky(), h;
        var duKien = DUKIEN[k.nam + "-" + k.thang] && !z;
        if (duKien) h = "<span class='sl-ctnhan is-dukien' title='" + E("BẢNG LƯƠNG DỰ KIẾN tháng " + k.thang + "/" + k.nam + " — tính theo công thức (Quá trình thâm niên, chế độ người, ngày công dự kiến = đủ công J5, khoán CTV theo mức gần nhất, tạm ứng theo 3 tháng đã chi). Chưa ghi vào CSDL.\nBấm 💾 để lưu bảng lương tháng → rà soát → Trình duyệt.") + "'>🧮 Dự kiến</span>";   // [02/12] một nút lưu duy nhất (💾)
        else if (!z) h = (LD.d && (LD.d.DaDuyet || LD.d.LaCeo) ? "<button type='button' class='sl-nut' data-ct='XACNHAN' title='" + E("Xác nhận đã chi trả lương tháng " + k.thang + "/" + k.nam + " — khoá số liệu thực tế.\nThẩm quyền: kế toán chi lương sau khi bảng lương đã được phê duyệt" + (LD.d.DaDuyet ? "" : " (ceo xác nhận được ngay)") + ".") + "'><i class='fas fa-check-double' aria-hidden='true'></i><span>Xác nhận chi trả</span></button>"
                                       : "<button type='button' class='sl-nut' disabled title='Cần người duyệt phê duyệt bảng lương tháng trước khi xác nhận chi trả.'><i class='fas fa-check-double' aria-hidden='true'></i><span>Xác nhận chi trả</span></button>");
        else if (+z.TrangThai === 1) h = "<span class='sl-ctnhan is-khoa' title='" + E("Xác nhận: " + (z.NguoiXacNhan || "") + " " + (z.NgayXacNhan || "") + (z.GhiChu ? "\n" + z.GhiChu : "")) + "'>🔒 Đã chi</span>" +
            (KY_CT.laCeo ? "<button type='button' class='sl-nut is-cam' data-ct='MOSUA' title='ceo: mở khoá ngay, không qua quy trình (lưu vết).' aria-label='Mở khoá sửa'><i class='fas fa-lock-open' aria-hidden='true'></i><span class='sl-an'>Mở khoá sửa</span></button>" : "");
        else h = "<span class='sl-ctnhan is-mo' title='" + E("Mở bởi " + (z.NguoiMoSua || "") + " " + (z.NgayMoSua || "") + " — " + (z.LyDoMoSua || "")) + "'>🔓 Đang mở sửa</span>" +
            (KY_CT.laCeo ? "<button type='button' class='sl-nut' data-ct='KHOALAI'><i class='fas fa-lock' aria-hidden='true'></i><span>Khoá lại</span></button>" : "");
        $b.html(veDuyet() + h);
        $("#slResetMD").prop("hidden", !(dang === "ns3341" || dang === "ctv") || daChiKhoa());   // [02/12] tháng đã chi: ẩn nút Mặc định hệ thống
        var kk = k.nam + "-" + k.thang; if (DB_QT && !DB_QT[kk]) { DB_QT[kk] = 1; kiemDongBo(); } else if (DB_QT) dbSo(DB_QT[kk]);   // [01/12] đếm mục cần đồng bộ Quá trình thâm niên
    }
    var RS_KEY = function (nam, thang) { return "soLuong:rs:" + nam + "-" + thang; };
    function luuTomTat(t) { var k = ky(); try { localStorage.setItem(RS_KEY(k.nam, k.thang), JSON.stringify({ sai: t.sai, san: t.san, lech: t.lech, nguoi: t.nguoi, ds: t.ds.slice(0, 40), luc: new Date().toISOString() })); } catch (e) { } danhDauThang(); }
    function docTomTat(nam, thang) { try { return JSON.parse(localStorage.getItem(RS_KEY(nam, thang)) || "null"); } catch (e) { return null; } }
    function danhDauThang() { var nam = ky().nam; $("#slThang option").each(function () { var t = +this.value, r2 = docTomTat(nam, t), ten = "Tháng " + t; var ct = KY_CT.nam === nam && KY_CT.ky[t]; this.text = (r2 ? (r2.nguoi ? ten + " ⚠" + r2.nguoi : ten + " ✓") : ten) + (ct ? (+ct.TrangThai === 1 ? " 🔒" : " 🔓") : ""); }); }
    function capNhatNutKiemTra() { if (ve && ve.s.k === "ns3341") luuTomTat(tomTatThang(ve.dong)); var n = dongCanXem().length; $("#slKiemTra").toggleClass("is-canh", n > 0).find("b").text(n ? " " + n : ""); }
    function ghiBangLuong(k, ly) {
        var v = k.v, p = { HanhDong: "GHI", NhanSuId: g(k.x, "NhanSuId"), LyDo: ly }; "EFGHIJKNPQ".split("").forEach(function (m) { p[m] = m === "G" ? v[m] : Math.round(v[m]); });
        return goi("sl-ghibl", p);
    }
    function moKiemTra(chi) {
        var ds = chi ? chi.map(kiemTraDong) : dongCanXem(), coThe = ds.filter(function (k) { return k.khop && k.lech.length && !k.khoa; });
        var h = "<div class='tbl-ad'><p>Tháng " + ky().thang + "/" + ky().nam + " — " + (ds.length ? ds.length + " dòng có số liên kết khác số đang lưu hoặc lệch công thức." : "Mọi số liên kết khớp số đang lưu và công thức ✓") + "</p>";
        ds.forEach(function (k, i) {
            h += "<h6>" + E(k.x.HoTen) + " <small class='mo'>" + E(k.x.MaNhanSu || "") + (k.khoa ? " · đã duyệt / chốt — không ghi được" : "") + "</small></h6>";
            if (k.lech.length) h += "<table class='tbl-ad__b'><thead><tr><th>Cột</th><th>Đang lưu (bảng lương)</th><th>Theo liên kết / công thức</th><th>Chênh</th></tr></thead><tbody>" +
                k.lech.map(function (z) { return "<tr><td>" + z.ma + " · " + E(z.ten) + "</td><td class='n'>" + n0(z.luu) + "</td><td class='n do'>" + n0(z.song) + "</td><td class='n'>" + n0(z.song - z.luu) + "</td></tr>"; }).join("") + "</tbody></table>";
            // [01/12] Lương CB đã chi ↔ Quá trình thâm niên: lệch / chưa có giai đoạn → hướng dẫn + bổ sung quá trình cho khớp số đã chi
            var gdQ = gdTai(k.x), eLuu = so(k.x.LuongCoBan), eQT = gdQ && gdQ.LuongCB != null ? so(gdQ.LuongCB) : null;
            if (eLuu > 0 && (eQT == null || Math.abs(eLuu - eQT) > 1)) {
                var t1 = ky().nam + "-" + ("0" + ky().thang).slice(-2) + "-01";
                h += "<div class='kp-qt'><p><b>Quá trình thâm niên</b>: " + (eQT == null ? "chưa có giai đoạn nào phủ tháng này" : "Lương CB giai đoạn " + ngayVN(gdQ.TuNgay) + " là " + n0(eQT)) + " — bảng lương đã chi " + n0(eLuu) + ".</p>" +
                     "<p class='mo'>Kiểm tra: (1) đối chiếu file lương / chuyển khoản tháng này; (2) số đã chi ĐÚNG → bổ sung quá trình cho khớp; (3) quá trình ĐÚNG → bảng lương lưu sai, sửa bảng lương" + (daChiKhoa() ? " (tháng đã chi trả: ceo mở khoá)" : "") + ".</p>" +
                     "<button type='button' class='sl-nut is-xanhd' data-bsqt='" + i + "' data-tu='" + t1 + "' data-e='" + eLuu + "'>＋ Bổ sung Quá trình thâm niên: Lương CB " + n0(eLuu) + " từ " + ngayVN(t1) + "</button></div>";
            }
            var ksD = kiemSan(k.x); if (ksD && ksD.canh) h += "<p class='do'>⚠ Mức lương dưới mức sàn " + n0(ksD.san) + ": " + E(ksD.ly) + " — đề xuất điều chỉnh thang hoặc xếp lại bậc / nâng Lương CB ở Quá trình thâm niên.</p>";
            if (k.khoa && k.saiCT) h += "<p class='mo'>⚠ Dòng đã duyệt / chốt — giữ số đã lưu dù khác công thức; mở chốt để khắc phục.</p>";
            h += "<p>Kiểm công thức: " + k.ct.map(function (z) { if (z.canh) return "<span class='do'>⚠ E: " + E(z.canh) + "</span>"; return z.ok ? "<span class='ok'>✓ " + z.ma + " = " + z.ct + "</span>" : "<span class='do'>✗ " + z.ma + " = " + z.ct + " → đúng ra " + n0(z.mong) + ", đang " + n0(z.co) + (z.sua ? " (ô sửa tay: " + E(z.sua.LyDo || "") + ")" : "") + "</span>"; }).join(" · ") + "</p>";
            var nut = k.ct.filter(function (z) { return !z.ok && z.sua; }).map(function (z) { return "<button type='button' class='sl-nut' data-ve='" + i + "|" + z.ma + "'>↺ Về số theo công thức (" + z.ma + ")</button>"; });
            if (daChiKhoa()) nut = ["<span class='mo'>🔒 Tháng đã chi trả — giữ số liệu thực tế, chỉ hiện cảnh báo (ceo mở khoá để khắc phục).</span>"];
            else if (k.khop && k.lech.length && !k.khoa) nut.push("<button type='button' class='sl-nut is-xanhd' data-ghi='" + i + "'>✔ Khắc phục: ghi " + k.lech.length + " số vào bảng lương</button>");
            else if (!k.khop) nut.push("<span class='mo'>Gợi ý: sửa / phục hồi ô làm lệch công thức trước, khi chuỗi khớp mới khắc phục được.</span>");
            h += "<div class='tbl-ad__goiy'>" + nut.join(" ") + "</div>";
        });
        h += "<h6>Lịch sử khắc phục tháng này</h6><div class='kp-ls'><p class='mo'>Đang tải…</p></div></div>";
        var nutDuoi = [["Đóng"]]; if (coThe.length > 1 && !daChiKhoa()) nutDuoi.unshift(["✔ Khắc phục tất cả dòng khớp (" + coThe.length + ")", function ($w, win) { chayGhi(coThe, win); return false; }, "is-xanhd"]);
        var hd = hopThoai("Kiểm tra liên kết & khắc phục", h, nutDuoi);
        hd.$w.on("click", "[data-bsqt]", function () {
            var z = ds[+this.getAttribute("data-bsqt")], tu = this.getAttribute("data-tu"), e = +this.getAttribute("data-e");
            var ly = w.prompt("Bổ sung Quá trình thâm niên cho " + z.x.HoTen + ": Lương CB " + n0(e) + " từ " + ngayVN(tu) + " (khớp số đã chi; các tháng sau theo giai đoạn này đến khi có mốc mới).\nLý do / căn cứ (bắt buộc):", "Bổ sung theo lương đã chi tháng " + ky().thang + "/" + ky().nam);
            if (ly === null || !$.trim(ly)) return;
            ghiLuongCBQT(g(z.x, "NhanSuId"), tu, e, $.trim(ly)).then(function (d) { hd.win.close(); kho = {}; if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify("Đã bổ sung Quá trình thâm niên (lưu vết, phục hồi được)."); mo(dang); }, function (m) { showErrorNotify(m); });
        });
        hd.$w.on("click", "[data-ghi]", function () { chayGhi([ds[+this.getAttribute("data-ghi")]], hd.win); })
             .on("click", "[data-ve]", function () { var a = this.getAttribute("data-ve").split("|"), z = ds[+a[0]].ct.filter(function (y) { return y.ma === a[1]; })[0]; hd.win.close(); phucHoi({ Sheet: z.sua.Sheet, KhoaDong: z.sua.KhoaDong, Cot: z.sua.Cot }).then(function () { kho = {}; mo(dang); }); });
        taiLsKhacPhuc(hd);
    }
    function chayGhi(ks, win) {
        var ly = w.prompt("Khắc phục " + ks.length + " dòng: ghi số theo liên kết / công thức vào bảng lương (lưu bản gốc, phục hồi được).\nLý do (bắt buộc):", "Đồng bộ số liên kết theo công thức");
        if (ly === null) return; if (!$.trim(ly)) return showErrorNotify("Nhập lý do khắc phục.");
        var loi = [], xong = 0, demo = false;
        ks.reduce(function (p, k) { return p.then(function () { return ghiBangLuong(k, $.trim(ly)).then(function (d) { xong++; if (d && d.DemoKhongGhi) demo = true; }, function (m) { loi.push(k.x.HoTen + ": " + m); }); }); }, $.Deferred().resolve().promise())
            .always(function () {
                win.close(); kho = {};
                if (demo) showErrorNotify("Bản demo: không ghi bảng lương thật.");
                else if (loi.length) showErrorNotify("Lỗi: " + loi.join("; ")); else if (w.showSuccessNotify) w.showSuccessNotify("Đã khắc phục " + xong + " dòng — lưu bản gốc, xem / phục hồi ở «Kiểm tra liên kết».");
                mo(dang);
            });
    }
    function taiLsKhacPhuc(hd) {
        goi("sl-ghibl", { HanhDong: "DS" }).then(function (d) {
            var ds = (d && d.Dong) || [], moiNhat = {};
            ds.forEach(function (l) { if (!l.DaPhucHoi && !moiNhat[l.NhanSuId]) moiNhat[l.NhanSuId] = l.Id; });
            hd.$w.find(".kp-ls").html(ds.length ? "<table class='tbl-ad__b'><thead><tr><th>Nhân sự</th><th>Lương CB gốc → mới</th><th>Thực nhận gốc → mới</th><th>Lý do</th><th>Người sửa</th><th>Ngày sửa</th><th>Trạng thái</th><th></th></tr></thead><tbody>" +
                ds.map(function (l) { return "<tr><td>" + E(l.HoTen) + "</td><td class='n'>" + n0(l.LuongGoc) + " → " + n0(l.LuongMoi) + "</td><td class='n'>" + n0(l.ThucLinhGoc) + " → " + n0(l.ThucLinhMoi) + "</td><td>" + E(l.LyDo || "") + "</td><td>" + E(l.NguoiSua || "") + "</td><td>" + E(l.NgaySua || "") + "</td><td>" + (l.DaPhucHoi ? "↺ phục hồi " + E(l.NguoiPhucHoi || "") + " " + E(l.NgayPhucHoi || "") : "đang áp dụng") + "</td><td>" + (moiNhat[l.NhanSuId] === l.Id ? "<button type='button' class='sl-nut is-cam' data-phbl='" + l.Id + "'>↺ Phục hồi số gốc</button>" : "") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Chưa có lần khắc phục nào.</p>");
            hd.$w.off("click.phbl").on("click.phbl", "[data-phbl]", function () {
                if (!w.confirm("Phục hồi số gốc của bảng lương (trước lần khắc phục này)?")) return;
                goi("sl-ghibl", { HanhDong: "PHUCHOI", Id: this.getAttribute("data-phbl") }).then(function (r) { hd.win.close(); kho = {}; if (r && r.DemoKhongGhi) showErrorNotify("Bản demo: không ghi dữ liệu thật."); else if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi số gốc bảng lương."); mo(dang); }, function (m) { showErrorNotify(m); });
            });
        }, function () { hd.$w.find(".kp-ls").html("<p class='mo'>Không đọc được lịch sử.</p>"); });
    }
    function phucHoi(tham) { return goi("sl-dc-phuchoi", tham).then(function (d) { napDc(d); veLai(); if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi số gốc.");
            if (ve && ve.s.k === "ctv") ve.dong.forEach(function (x, i) { if (!x._nhom && g(x, "Id") && (!tham.KhoaDong || tham.KhoaDong === khoaDong(x, i))) ghiLK(x, "Phục hồi ô trên sheet", true); }); }, function (m) { showErrorNotify(m); }); }
    /* [02/12] LƯƠNG KHOÁN: sửa ô sheet Lương CTV → ghi xuyên dòng lương khoán thật (sl-ghilk) theo số sống của sheet; đổi mức khoán → Quá trình thâm niên + hồ sơ;
       lịch sử + phục hồi (từng lần / bản gốc); tháng đã chi chặn ở máy chủ. Dòng đã ghi: đánh dấu, «↺» xem lịch sử. */
    var LK = { ky: "", m: {} };
    function napLK() { var k = ky(), key = k.nam + "-" + k.thang; return goi("sl-ghilk-ds", { HanhDong: "DS", Nam: k.nam, Thang: k.thang }).then(function (d) { LK = { ky: key, m: {} }; ((d && d.Dong) || []).forEach(function (z) { LK.m[String(z.KhoanId).toLowerCase()] = z; }); if (ve && ve.s.k === "ctv") veLai(); }, function () { }); }
    function lkCua(x) { var k = ky(); if (LK.ky !== k.nam + "-" + k.thang) { LK.ky = k.nam + "-" + k.thang; LK.m = {}; napLK(); } return LK.m[String(g(x, "Id") || "").toLowerCase()] || null; }
    function ghiLK(x, ly, im) {
        var id = g(x, "Id"); if (!id) { if (!im) showErrorNotify("Dòng dự kiến chưa có lương khoán — đã lưu điều chỉnh trên sheet; lưu bảng lương tháng để ghi vào lương khoán."); return; }
        var D = Math.round(oGT("ctv", x, "D")), Ev = Math.round(oGT("ctv", x, "E")), F = Math.round(oGT("ctv", x, "F")), H = Math.round(oGT("ctv", x, "H"));
        goi("sl-ghilk", { HanhDong: "GHI", KhoanId: id, Muc: D, ThanhTien: F - Ev, TangThem: Ev, ThucLanh: H, LyDo: ly || null }).then(function (r) {
            if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
            if (r && !r.KhongDoi && w.showSuccessNotify) w.showSuccessNotify("Đã ghi vào lương khoán (đổi mức khoán → cập nhật Quá trình thâm niên + hồ sơ) — có lịch sử, phục hồi được.");
            kho = {}; napLK();
        }, function (m) { showErrorNotify(m); });
    }
    function moLsLK(x) {
        var id = g(x, "Id"), k = ky(); goi("sl-ghilk-ds", { HanhDong: "DS", Nam: k.nam, Thang: k.thang, KhoanId: id }).then(function (d) {
            var ls = (d && d.LichSu) || [], f = function (j) { try { var o = JSON.parse(j || "{}"); return "khoán " + soDep(o.MucTienCongKhoan) + " · tăng thêm " + soDep(o.NgayNghiTangThem) + " · thực lãnh " + soDep(o.TongThucLanh); } catch (e) { return ""; } };
            var h = "<div class='tbl-ad'><p>Lương khoán <b>" + E(x.HoTen) + "</b> tháng " + k.thang + "/" + k.nam + " — " + ls.length + " lần ghi từ sheet (mới nhất trên cùng).</p><table class='tbl-ad__b'><thead><tr><th>Lúc</th><th>Người</th><th>Thao tác</th><th>Trước</th><th>Sau</th><th>Dữ liệu liên quan</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                ls.map(function (l) { return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + (l.ThaoTac === "GHI" ? "ghi" : "phục hồi") + "</td><td>" + E(f(l.SnapJson)) + "</td><td>" + E(f(l.MoiJson)) + "</td><td>" + E(l.LienQuan || "") + "</td><td>" + E(l.LyDo || "") + "</td><td>" +
                    (l.ThaoTac === "GHI" && !l.DaPhucHoi ? "<a href='#' data-lkph='" + l.Id + "'>↺ Phục hồi</a>" : l.DaPhucHoi ? "<i>đã phục hồi</i>" : "") + "</td></tr>"; }).join("") + "</tbody></table></div>";
            var hd = hopThoai("Lịch sử lương khoán — " + x.HoTen, h, [["↺ Phục hồi bản gốc", function () { if (!w.confirm("Phục hồi lương khoán (và Quá trình thâm niên / hồ sơ đã đổi theo) về BẢN GỐC trước lần sửa đầu tiên?")) return false;
                    goi("sl-ghilk", { HanhDong: "PHUCHOI", KhoanId: id, VeGoc: 1 }).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi bản gốc."); kho = {}; mo(dang); napLK(); }, function (m) { showErrorNotify(m); }); }, "is-cam"], ["Đóng"]], 1000);
            hd.$w.on("click", "[data-lkph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi lần ghi này?")) return;
                goi("sl-ghilk", { HanhDong: "PHUCHOI", LogId: +this.getAttribute("data-lkph") }).then(function (r) { hd.win.close(); if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); kho = {}; mo(dang); napLK(); }, function (m) { showErrorNotify(m); }); });
        }, function (m) { showErrorNotify(m); });
    }
    /* [01/12] MÃ NS hiển thị = TÊN + chữ cái đầu của HỌ và CHỮ LÓT, không dấu, viết thường (Trần Thị Bích Trâm → tramttb);
       hai người trùng mã → thêm số thứ tự (theo danh sách nhân sự). Khoá dòng / lịch sử sửa vẫn theo MaNhanSu gốc. */
    var MA_NS = null;
    function maTuTen(ten) { var w2 = bo(ten).replace(/[^a-z ]/g, "").split(" ").filter(Boolean); if (!w2.length) return ""; var t = w2.pop(); return t + w2.map(function (z) { return z.charAt(0); }).join(""); }
    function maNS(x) {
        if (!x || x._nhom || !x.HoTen) return x ? x.MaNhanSu : "";
        if (!MA_NS) { MA_NS = {}; var dem = {}, ds = (DV.ns || []).slice().sort(function (a, b) { return so(a.ThuTu == null ? 1e9 : a.ThuTu) - so(b.ThuTu == null ? 1e9 : b.ThuTu) || String(a.HoTen).localeCompare(String(b.HoTen), "vi"); });
            ds.forEach(function (n) { var m = maTuTen(n.HoTen); if (!m) return; dem[m] = (dem[m] || 0) + 1; MA_NS["#" + String(n.Id).toLowerCase()] = dem[m] > 1 ? m + dem[m] : m; }); }
        var id = g(x, "NhanSuId"); var v = id && MA_NS["#" + String(id).toLowerCase()]; return v || maTuTen(x.HoTen) || x.MaNhanSu;
    }
    function giaTri(c, x, i, tat) { if (c.v === "MaNhanSu" && x && !x._nhom) return maNS(x); if (c.f && x && !x._nhom) return c.f(x, i, tat); return typeof c.v === "function" ? c.v(x, i, tat) : x[c.v]; }
    /* ===== [01/12] LIÊN KẾT SỐ LIỆU GIỮA CÁC SHEET (như công thức các file lương T1–T10) =====
       oGT(sheet, dòng, mã cột) = giá trị SỐNG của ô: số đã sửa tay (có lịch sử) nếu có, ngược lại công thức f / số lưu.
       Sửa một ô nhập → mọi ô công thức cùng dòng, các sheet tham chiếu (BHXH, PC thêm giờ, CTV, Chi phí theo phòng, Tổng CP, Phiếu) tự tính lại. */
    var GIO = { ky: "", m: {} };
    function oGT(sk, x, ma, sau) {
        var s = SHEET_K[sk]; if (!s || !s._ma || s._ma[ma] == null || !x) return 0; if ((sau || 0) > 30) return 0;
        var j = s._ma[ma], c = s.cot[j], o = BO_DC || c.khongSua || c.boQuaDc ? null : dc[sk + "\u0001" + khoaDong(x, -1) + "\u0001" + khoaCot(c, j)];
        if (o && o.GiaTriMoi !== "" && o.GiaTriMoi != null) return so(o.GiaTriMoi);
        return so(giaTri(c, x, -1, null));
    }
    function ns(x, ma) { return oGT("ns3341", x, ma); }
    /* [02/12] mặc định Tạm ứng dự án (cột N) cho tháng chưa chi — tu-md (sp_HR_LUONG_TamUngDuAn_MacDinh) */
    var TUMD = { key: null, m: {}, ct: [], dang: false };
    function napTUMD() {
        var k = ky(), key = k.nam + "-" + k.thang; if (TUMD.key === key || TUMD.dang) return; TUMD.dang = true;
        goi("tu-md", {}).then(function (d) { var m = {}; ((d && d.Dong) || []).forEach(function (z) { m[String(z.NhanSuId).toUpperCase()] = z; }); TUMD = { key: key, m: m, ct: (d && d.CacThang) || [], dang: false }; if (ve) veLai(); },
                             function () { TUMD = { key: key, m: {}, ct: [], dang: false }; });
    }
    function tuMD(x) { var k = ky(); if (TUMD.key !== k.nam + "-" + k.thang) { napTUMD(); return null; } return TUMD.m[String(g(x, "NhanSuId") || "").toUpperCase()] || { MacDinh: null, GoiY: null, CacSo: [] }; }
    /* [02/12] cột THANH TOÁN (Lương chính thức Q · Lương CTV H) so với tháng trước: tăng / giảm tô màu + comment số tháng trước đã lĩnh từng người */
    var TTTR = { key: null, bl: null, ctv: null, dang: false, nhan: "" };
    function napTTTR() {
        var k = ky(), key = k.nam + "-" + k.thang; if (TTTR.key === key || TTTR.dang) return; TTTR.dang = true;
        var pn = k.thang === 1 ? k.nam - 1 : k.nam, pt = k.thang === 1 ? 12 : k.thang - 1, ban = function (ds, tien) { var m = {}; (ds || []).forEach(function (x) { var v = so(g(x, tien)); [g(x, "NhanSuId") ? "#" + String(g(x, "NhanSuId")).toLowerCase() : null, "@" + bo(g(x, "HoTen"))].forEach(function (kk) { if (kk) m[kk] = (m[kk] || 0) + v; }); }); return m; };
        $.when(goi("bl-tonghop", { Nam: pn, Thang: pt }).then(function (d) { return (d && d.Dong) || []; }, function () { return []; }),
               goi("lk-ds", { Nam: pn, Thang: pt }).then(function (d) { return (d && d.Dong) || []; }, function () { return []; }))
            .then(function (bl, ctv) { var bh = bl.length ? ban(bl.map(function (x) { return $.extend({}, x, { _bh: so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn) }); }), "_bh") : null;
                    TTTR = { key: key, bl: bl.length ? ban(bl, "ThucLanh") : null, bh: bh, ctv: ctv.length ? ban(ctv, "TongThucLanh") : null, dang: false, nhan: pt + "/" + pn }; if (ve) veLai(); },
                  function () { TTTR = { key: key, bl: null, ctv: null, dang: false, nhan: "" }; });
    }
    function ttTruoc(sk, x) {   // undefined = chưa có dữ liệu tháng trước để so; null = tháng trước không có người này
        var k = ky(); if (TTTR.key !== k.nam + "-" + k.thang) { napTTTR(); return undefined; }
        var m = sk === "ctv" ? TTTR.ctv : TTTR.bl; if (!m) return undefined;
        var a = g(x, "NhanSuId") ? m["#" + String(g(x, "NhanSuId")).toLowerCase()] : undefined; if (a == null) a = m["@" + bo(g(x, "HoTen"))]; return a == null ? null : a;
    }
    // [02/12] số đã LƯU (import file / nhập tay / ghi bảng lương) được ưu tiên; chỉ dòng chưa có số mới dùng mặc định theo 3 tháng đã chi
    function nTU(x) { if (so(x.TamUngDuAn)) return so(x.TamUngDuAn); var z = tuMD(x); if (!z) return so(x.TamUngDuAn); return z.MacDinh == null ? 0 : so(z.MacDinh); }
    function khoaLuu(x) { return so(g(x, "DuyetLuong")) >= 2; }   // dòng đã duyệt / chốt: giữ số đã lưu
    function theoCong(x, tien) { var g0 = so(x.SoCong); return khoaLuu(x) || !g0 ? tien : Math.round(tien / g0 * ns(x, "G")); }
    /* 07/12/2026 — hạn chốt công tháng (CC_HAN_CHOT): chốt trễ → giờ OT tháng đó dồn sang kỳ sau (sp_HR_SOLUONG_GioCong trả OtDonRa / OtDonVao…).
       Ghi chú cho sheet Thống kê giờ công / làm thêm giờ; số OT đã là số sau khi dồn nên cột K tự tính theo (kSong). */
    // 10/12 Đợt 6: bảng công tháng (HR_CONG_THANG) bên cạnh giờ công SmartBee — chỉ đối chiếu
    function bcTrangThai(x) {
        if (x.BcNgayCong == null) return x._khongGC ? "" : "Chưa tổng hợp";
        return (["Tạm tính", "Trưởng phòng đã duyệt", "Kế toán đã duyệt", "Đã chốt"][x.BcTrangThai] || "") + (x.BcLech ? " · có thay đổi sau chốt" : "") + (bcLech(x) ? " · ⚠ khác ngày làm" : "");
    }
    function bcLech(x) { return x.BcNgayCong != null && !x._khongGC && Math.abs((Number(x.TongSoNgayLamViec) || 0) - (Number(x.BcNgayCong) || 0)) >= 0.5; }
    function otDonGhi(x) {
        var n1d = function (v) { return (Math.round((+v || 0) * 10) / 10).toLocaleString("vi-VN"); }, l = [];
        if (so(x.OtDonRa) || so(x.OtCtDonRa)) l.push("Chốt công trễ (hạn " + (x.HanChot ? x.HanChot.split("-").reverse().join("/") : "ngày 01 tháng sau") + "): OT " + n1d(x.OtDonRa) + " / " + n1d(x.OtCtDonRa) + " giờ dồn sang kỳ sau");
        if (so(x.OtDonVao) || so(x.OtCtDonVao)) l.push("Cộng OT dồn từ " + (x.SoThangDonVao > 1 ? x.SoThangDonVao + " tháng" : "tháng") + " trước: " + n1d(x.OtDonVao) + " / " + n1d(x.OtCtDonVao) + " giờ");
        return l.join(" · ");
    }
    function napGio(gc) { if (!gc) return; var k = ky(); GIO = { ky: k.nam + "-" + k.thang, m: {} }; gc.forEach(function (z) { GIO.m[bo(z.HoTen)] = { t: so(z.SoGioOT), c: so(z.SoGioCongOTWeekend), t0: z.SoSua && z.GocOT != null ? so(z.GocOT) : so(z.SoGioOT), c0: z.SoSua && z.GocOTCT != null ? so(z.GocOTCT) : so(z.SoGioCongOTWeekend) }; }); }
    function gioCua(ten, ma) {
        var k = ky(); if (GIO.ky !== k.nam + "-" + k.thang) return null; var h = GIO.m[bo(ten)]; if (!h) return null;
        var sua = function (cot) { var o = BO_DC ? null : dc["themgio\u0001" + (ma || "") + "\u0001" + cot]; return o && o.GiaTriMoi !== "" && o.GiaTriMoi != null ? so(o.GiaTriMoi) : null; };
        var t = sua("G15"), c = sua("G2"); return { t: t != null ? t : h.t, c: c != null ? c : h.c, t0: h.t0, c0: h.c0 };
    }
    // K sống = khoản khác (K đã lưu − tiền thêm giờ tính trên E đã lưu + giờ gốc) + tiền thêm giờ tính trên E hiện tại + giờ hiện tại
    function kSong(x) {
        var k0 = so(x.TienOtBangLuong) + so(x.ThuongKhac); if (khoaLuu(x)) return k0; var h = gioCua(x.HoTen, x.MaNhanSu); if (!h) return k0;
        var e0 = so(x.LuongCoBan), e = ns(x, "E"); return k0 - Math.round((h.t0 * 1.5 + h.c0 * 2) * e0 / 176) + Math.round((h.t * 1.5 + h.c * 2) * e / 176);   // lương giờ = E ÷ 22 ÷ 8 như file / thực chi
    }
    function otCtvChenh(x) {   // CTV: chênh tiền làm thêm giờ khi giờ (sửa ở PC thêm giờ) hoặc mức khoán đổi
        var h = gioCua(g(x, "HoTen"), g(x, "MaNhanSu")); if (!h) return 0; var lm = so(LMIN_KY.v), d0 = so(g(x, "MucTienCongKhoan")), d1 = oGT("ctv", x, "D");
        var lg = function (m, chia) { return (lm ? Math.min(m, lm) : m) / chia; }; return Math.round((h.t * 1.5 + h.c * 2) * lg(d1, 176)) - Math.round((h.t0 * 1.5 + h.c0 * 2) * lg(d0, 176));
    }
    var LMIN_KY = { v: 0 }, J5_KY = { v: 22 };
    /* [01/12] CÔNG THỨC THỐNG NHẤT (phương án đã duyệt):
       • lương giờ làm thêm = E ÷ 22 ÷ 8 — ĐÚNG THỰC TẾ ĐÃ CHI (file PC THEM GIO chia cố định 22; rà soát 01/12: dùng ÷ J5 làm K/Q các tháng 21/23 ngày lệch số đã chi)
       • F = E × 10,5%; tháng nghỉ không lương ≥ 14 ngày (J5 − G ≥ 14) → không đóng BH (F = 0)
       • E ≥ mức sàn = MAX(mức thang của VTVL · bậc, Lmin); Lương CB = 0 theo quá trình = «không hưởng lương» (không cảnh báo) */
    function j5Cua(x) { return so(x && x.SoCongChuan) || so(J5_KY.v) || 22; }
    function napJ5(bl) { var m = 0; (bl || []).forEach(function (z) { m = Math.max(m, so(z.SoCongChuan)); }); J5_KY.v = m || 22; }
    // [02/12] người dùng: số đã lưu CÓ đóng BH mà quy tắc nghỉ không lương ≥ 14 ngày cho ra 0 → GIỮ NGUYÊN số đã lưu, đánh dấu ĐỎ (vd Kim T11/2026)
    function giuBH(x) { return so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn) > 0 && khongDongBH(x); }
    function khongDongBH(x) { var j5 = j5Cua(x); return j5 > 0 && j5 - ns(x, "G") >= 14; }
    /* [01/12] E ← QUÁ TRÌNH THÂM NIÊN: mỗi giai đoạn (mốc quá trình bậc + mốc đổi Lương CB) có «Lương CB (E)»; E tháng = giai đoạn hiệu lực cuối tháng */
    var QTM = { ky: "", m: {} };
    function napQT(qt) { if (!qt) return; var k = ky(); QTM = { ky: k.nam + "-" + k.thang, m: {} }; qt.forEach(function (z) { var id = String(z.NhanSuId || "").toLowerCase(); (QTM.m[id] = QTM.m[id] || []).push(z); }); }
    function gdTai(x) {
        var k = ky(); if (QTM.ky !== k.nam + "-" + k.thang) return null; var ds = QTM.m[String(g(x, "NhanSuId") || "").toLowerCase()]; if (!ds) return null;
        var cuoi = k.nam + "-" + ("0" + k.thang).slice(-2) + "-" + ("0" + new Date(k.nam, k.thang, 0).getDate()).slice(-2);
        return ds.filter(function (z) { return z.TuNgay <= cuoi && (!z.DenNgay || z.DenNgay >= cuoi); }).sort(function (a, b) { return a.TuNgay < b.TuNgay ? 1 : -1; })[0] || null;
    }
    var NGUON_E = (function () { try { return localStorage.getItem("soLuong:nguonE") || "qt"; } catch (e) { return "qt"; } })();   // qt = Quá trình thâm niên · thang = Thang bảng lương
    function eNguon(gd) { return !gd ? null : NGUON_E === "thang" ? (gd.LuongThang != null ? so(gd.LuongThang) : null) : (gd.LuongCB != null ? so(gd.LuongCB) : null); }
    function eTuQT(x) { if (khoaLuu(x)) return so(x.LuongCoBan); var v = eNguon(gdTai(x)); return v != null ? v : so(x.LuongCoBan); }
    function ghiLuongCBQT(nsId, tu, giaTriMoi, ly) { return goi("qt-luongcb", { HanhDong: "GHI", NhanSuId: nsId, TuNgay: tu, LuongCB: giaTriMoi, LyDo: ly }); }
    function moLsLuongCB(x) {
        goi("qt-luongcb", { HanhDong: "DS", NhanSuId: x.NhanSuId }).then(function (d) {
            var ds = (d && d.Dong) || [];
            var h = "<div class='tbl-ad'><p><b>" + E(x.HoTen) + "</b> — lịch sử sửa «Lương CB (E)» từ Quá trình thâm niên / Lương chính thức.</p><table class='tbl-ad__b'><thead><tr><th>Áp dụng từ</th><th>Số gốc</th><th>Số mới</th><th>Lý do</th><th>Người sửa</th><th>Ngày sửa</th><th>Trạng thái</th><th></th></tr></thead><tbody>" +
                (ds.length ? ds.map(function (l) { return "<tr><td>" + ngayVN(l.TuNgay) + (l.Moi ? " (mốc mới)" : "") + "</td><td class='n'>" + soDep(l.LuongCBGoc) + "</td><td class='n do'>" + soDep(l.LuongCBMoi) + "</td><td>" + E(l.LyDo || "") + "</td><td>" + E(l.NguoiSua || "") + "</td><td>" + E(l.NgaySua || "") + "</td><td>" + (l.DaPhucHoi ? "↺ phục hồi " + E(l.NguoiPhucHoi || "") + " " + E(l.NgayPhucHoi || "") : "đang áp dụng") + "</td><td>" + (l.LaMoiNhat ? "<button type='button' class='sl-nut is-cam' data-phqt='" + l.Id + "'>↺ Phục hồi số gốc</button>" : "") + "</td></tr>"; }).join("") : "<tr><td colspan='8'>Chưa sửa lần nào.</td></tr>") + "</tbody></table></div>";
            var hd = hopThoai("Lịch sử Lương CB (E) — " + x.HoTen, h, [["Đóng"]]);
            hd.$w.on("click", "[data-phqt]", function () { if (!w.confirm("Phục hồi số gốc của mốc này? Lương chính thức các tháng liên quan tự tính lại.")) return;
                goi("qt-luongcb", { HanhDong: "PHUCHOI", Id: this.getAttribute("data-phqt") }).then(function (r2) { hd.win.close(); kho = {}; if (r2 && r2.DemoKhongGhi) showErrorNotify("Bản demo: không ghi dữ liệu thật."); else if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi Lương CB gốc."); mo(dang); }, function (m) { showErrorNotify(m); }); });
        }, function (m) { showErrorNotify(m); });
    }
    // lấy «Mức theo thang» làm Lương CB (E) của giai đoạn (ghi tham số, lưu vết, phục hồi được)
    function layTheoThang(x) {
        if (x.LuongThang == null) return showErrorNotify("Giai đoạn này chưa có mức theo thang (chức vụ chưa gắn thang bảng lương).");
        if (Math.abs(so(x.LuongThang) - so(x.LuongCB)) < 1) return showErrorNotify("Lương CB đã bằng mức theo thang.");
        if (!w.confirm("Lấy mức theo THANG BẢNG LƯƠNG " + n0(x.LuongThang) + " (" + (x.TenVTVL || x.MaVTVL || "") + " · bậc " + (x.BacThang || 1) + ") làm Lương CB (E) từ " + ngayVN(x.TuNgay) + " cho " + x.HoTen + "?\nĐang: " + n0(x.LuongCB) + ". Sheet Lương chính thức các tháng trong giai đoạn tự tính lại.")) return;
        var ly = w.prompt("Lý do (bắt buộc — lưu vết, phục hồi được):", "Áp lương theo thang bảng lương"); if (ly === null || !$.trim(ly)) return;
        ghiLuongCBQT(x.NhanSuId, x.TuNgay, Math.round(so(x.LuongThang)), $.trim(ly)).then(function (d) { kho = {}; if (d && d.DemoKhongGhi) showErrorNotify("Bản demo: không ghi dữ liệu thật."); else if (w.showSuccessNotify) w.showSuccessNotify("Đã áp lương theo thang từ " + ngayVN(x.TuNgay) + "."); mo(dang); }, function (m) { showErrorNotify(m); });
    }
    function suaLuongCBQT(x) {
        var v = w.prompt("«Lương CB (E)» cho giai đoạn từ " + ngayVN(x.TuNgay) + (x.DenNgay ? " đến " + ngayVN(x.DenNgay) : "") + " của " + x.HoTen + "\n(áp dụng cho Lương chính thức mọi tháng trong giai đoạn):", x.LuongCB != null ? String(Math.round(so(x.LuongCB))) : "");
        if (v === null) return; var n = Number(String(v).replace(/[\s.]/g, "").replace(",", ".")); if (!isFinite(n) || n < 0) return showErrorNotify("Lương CB phải là số ≥ 0.");
        var ly = w.prompt("Lý do (bắt buộc — lưu vết, phục hồi được):", ""); if (ly === null) return; if (!$.trim(ly)) return showErrorNotify("Cần ghi lý do.");
        ghiLuongCBQT(x.NhanSuId, x.TuNgay, n, $.trim(ly)).then(function (d) { kho = {}; if (d && d.DemoKhongGhi) showErrorNotify("Bản demo: không ghi dữ liệu thật."); else if (w.showSuccessNotify) w.showSuccessNotify("Đã lưu Lương CB từ " + ngayVN(x.TuNgay) + " — sheet Lương chính thức tự tính lại; tháng đã lưu lệch hiện ô cam → «Kiểm tra liên kết» để khắc phục."); mo(dang); }, function (m) { showErrorNotify(m); });
    }
    var TEN_SHEET = function (k) { var s = SHEET_K[k]; return s ? s.ten : k; };
    function oSuaLienQuan(x) {   // các ô đã sửa tay trong tháng có thể làm đổi ô này: cùng người (mã NS) ở mọi sheet; dòng tổng hợp → mọi ô sửa
        var ma = x && !x._nhom ? String(g(x, "MaNhanSu") || (x._bl && x._bl.MaNhanSu) || "").toLowerCase() : "", ds = [];
        Object.keys(dc).forEach(function (k) { var o = dc[k]; if (!ma || String(o.KhoaDong || "").toLowerCase() === ma) ds.push(o); });
        return ds;
    }
    function moTaLienQuan(x, v, goc) {
        var ds = oSuaLienQuan(x), dong = ds.slice(0, 6).map(function (o) { return "• " + TEN_SHEET(o.Sheet) + " › " + (o.TenCot || o.Cot) + ": " + soDep(o.GiaTriGoc) + " → " + soDep(o.GiaTriMoi) + " (" + (o.NguoiSua || "") + " " + (o.NgaySua || "") + (o.LyDo ? " · " + o.LyDo : "") + ")"; });
        return "🔴 Tự tính lại do ô đã sửa: " + n0(goc) + " → " + n0(v) + " (chênh " + n0(so(v) - goc) + ")\n" + (dong.length ? dong.join("\n") + (ds.length > 6 ? "\n… và " + (ds.length - 6) + " ô sửa khác" : "") : "• các ô sửa trong tháng") + "\nXoá / phục hồi ô nguồn → số này tự về số gốc. Chuột phải: kiểm tra & khắc phục.";
    }
    function giaTriGoc(sk, ma, x) { var s = SHEET_K[sk], c = s.cot[s._ma[ma]]; return so(typeof c.v === "function" ? c.v(x) : x[c.v]); }   // số đã lưu (trước công thức / sửa tay)
    function chenhNS(x, ma) { return ns(x, ma) - giaTriGoc("ns3341", ma, x); }
    function chenhCtv(x, ma) { return oGT("ctv", x, ma) - giaTriGoc("ctv", ma, x); }
    function napLienKet(d) { napGio(d.gc); napJ5(d.bl); var lmK = lminTai(d.min); LMIN_KY.v = lmK ? so(g(lmK, "MucLuongCoSo")) : 0; }
    function dinh(c, v) { if (c.k === "hs") { var n = so(v); return !n ? "" : n < 100 ? n.toLocaleString("vi-VN", { maximumFractionDigits: 4 }) : n0(n); } return c.k === "chu" ? E(v) : c.k === "stt" ? v : c.k === "n1" ? n1(v) : c.k === "pt" ? pt(v) : n0(v); }
    function veDau(s) {
        var soCot = s.cot.length, h = "";
        s.dau.forEach(function (hang) { h += "<tr class='sx-dau'><th class='sx-so'></th>" + hang.map(function (o) { return "<th" + (o[1] > 1 ? " colspan='" + o[1] + "'" : "") + (o[2] > 1 ? " rowspan='" + o[2] + "'" : "") + ">" + E(o[0]) + "</th>"; }).join("") + "</tr>"; });
        return h;
    }
    /* [02/12] TỔNG CỘNG mọi sheet: đánh dấu ▲ tăng / ▼ giảm so với THÁNG TRƯỚC (tính lại đúng công thức sheet của tháng trước, nạp nền, có bộ nhớ đệm); rê chuột xem số tháng trước + chênh */
    var TONG_TRUOC = {}, SS_DANG = false;
    function khoaSS(x) { return x._nhom ? "nhom:" + bo(String(x.kh || x.HoTen || "")) : String(g(x, "NhanSuId") || g(x, "MaNhanSu") || bo(g(x, "HoTen") || "") || (x.nd ? "nd:" + bo(x.nd) + "|" + (x.no || "") + "|" + (x.co || "") : "")).toLowerCase(); }
    function dongCot(s, dong) { var r = {}; s.cot.forEach(function (c, j) { if (!c.soThang) return; var m = r[j] = {}; dong.forEach(function (x, i) { if (x._nhom && !x.kh && !x.HoTen) return; var k0 = khoaSS(x); if (k0) m[k0] = (m[k0] || 0) + so(giaTriDc(s, c, j, x, i, dong)); }); }); return r; }
    function tongCot(s, dong) { var t = {}; s.cot.forEach(function (c, j) { if (!c.tong) return; t[j] = dong.reduce(function (a, x, i) { return c.tong === 2 && !x._nhom ? a : a + so(giaTriDc(s, c, j, x, i, dong)); }, 0); }); return t; }
    function soSanhThangTruoc(s, dong) {
        if (!s.cot || !s.cot.some(function (c) { return c.tong || c.soThang; }) || s.cauTruc || (s.k === "thoivu" && TVL.caNam) || !dong.length) return;
        var k = ky(), pt = k.thang === 1 ? { nam: k.nam - 1, thang: 12 } : { nam: k.nam, thang: k.thang - 1 }, khoa = s.k + "|" + pt.nam + "-" + pt.thang + "|" + (DV.chon || "") + "|" + (loc || "") + (s.k === "thoivu" ? "|" + TVL.loc + "|" + TVL.da : ""), hienTai = tongCot(s, dong);
        var ap = function (t) { if (dang !== s.k || ky().thang !== k.thang || ky().nam !== k.nam) return; var $td = $("#slThan tr.sx-tong").last().children("td");
            s.cot.forEach(function (c, j) { if (!c.tong || t[j] == null) return; var cu = t[j], moi = hienTai[j], ch = moi - cu, $o = $td.eq(j + 1); if (!$o.length) return; $o.find(".sx-tdoi").remove();
                var pct = cu ? " (" + (ch > 0 ? "+" : "") + (ch / Math.abs(cu) * 100).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%)" : "";
                var tt = "So với tháng " + pt.thang + "/" + pt.nam + ": " + n0(cu) + (Math.abs(ch) < 0.5 ? " — không đổi" : " → chênh " + (ch > 0 ? "+" : "") + n0(ch) + pct);
                $o.attr("title", tt).append(Math.abs(ch) < 0.5 ? " <span class='sx-tdoi bang'>=</span>" : " <span class='sx-tdoi " + (ch > 0 ? "tang" : "giam") + "'>" + (ch > 0 ? "▲" : "▼") + "</span>"); });
            // [02/12] cột có soThang (vd Tổng nộp BH): đánh dấu TỪNG DÒNG so với tháng trước
            Object.keys(t._dong || {}).forEach(function (j) { var m = t._dong[j], c = s.cot[j]; dong.forEach(function (x, i) { if (x._nhom && !x.kh && !x.HoTen) return; var k0 = khoaSS(x), $c = $("#slThan td[data-r='" + i + "'][data-j='" + j + "']"); if (!$c.length) return; $c.find(".sx-tdoi").remove();
                var moi = so(giaTriDc(s, c, +j, x, i, dong)), cu = m[k0];
                if (cu == null) { if (moi) $c.append(" <span class='sx-tdoi bang' title='Tháng " + pt.thang + "/" + pt.nam + " chưa có'>mới</span>"); return; }
                var ch = moi - cu; $c.attr("title", "Tháng " + pt.thang + "/" + pt.nam + ": " + n0(cu) + (Math.abs(ch) < 0.5 ? " — không đổi" : " → chênh " + (ch > 0 ? "+" : "") + n0(ch)));
                if (Math.abs(ch) >= 0.5) $c.append(" <span class='sx-tdoi " + (ch > 0 ? "tang" : "giam") + "'>" + (ch > 0 ? "▲" : "▼") + "</span>"); }); }); };
        if (TONG_TRUOC[khoa]) return ap(TONG_TRUOC[khoa]);
        if (SS_DANG) return; SS_DANG = true;
        var luu = { TV: TV, dc: dc, dcKy: dcKy, nslLoai: NSL.loai, nslDaChi: NSL.daChi, nkTh: NK.th, nkTong: NK.tong, gd: GD_DS, qt: typeof QT_CV !== "undefined" ? QT_CV : null, tvl: $.extend({}, TVL) };
        var xong = function () { KY_GHI = null; TV = luu.TV; dc = luu.dc; dcKy = luu.dcKy; NSL.loai = luu.nslLoai; NSL.daChi = luu.nslDaChi; NK.th = luu.nkTh; NK.tong = luu.nkTong; GD_DS = luu.gd; if (luu.qt) QT_CV = luu.qt;
            s.nguon.forEach(function (m) { if (/^(nsl|nk|tbl-gd|qt|tlbhgd)$/.test(m)) delete kho[m + ":" + pt.nam + "-" + pt.thang]; });   // nguồn có biến toàn cục → không giữ đệm kỳ trước
            try { if (ve && ve.s === s && ve.dRaw) s.dong(ve.dRaw); } catch (e) { } demSua(); SS_DANG = false; };
        KY_GHI = pt; dcKy = null;
        var p; try { p = $.when.apply($, s.nguon.map(nguon).concat([taiDc()])); } catch (e) { xong(); return; }
        p.done(function () { var a = arguments, d = {}, t = null;
            s.nguon.forEach(function (m, i) { d[m] = (s.nguon.length > 1 ? a[i] : a[0]) || []; if (THEO_NGUOI.indexOf(m) >= 0) d[m] = locLam(d[m]); });
            try { var g0 = locDong(s.dong(d)); if (s.locNhanh) g0 = g0.filter(function (x) { return x._nhom || s.locNhanh(x); }); t = tongCot(s, g0); t._dong = dongCot(s, g0); } catch (e) { t = null; }
            xong(); if (t) { TONG_TRUOC[khoa] = t; ap(t); }
        }).fail(function () { xong(); });
    }
    function veBang(s, dong) {
        NGUON_DOI = [];
        var k = ky(), t = ("0" + k.thang).slice(-2) + "/" + k.nam, soCot = s.cot.length, r = 0;
        var h = "<table class='sx'><thead><tr class='sx-chu'><th class='sx-goc'></th>"; for (var i = 0; i < soCot; i++) h += "<th>" + cot(i) + "</th>"; h += "</tr></thead><tbody>";
        var hang = function (noi, lop, tt0) { r++; return "<tr" + (lop ? " class='" + lop + "'" : "") + (tt0 || "") + "><td class='sx-so'>" + r + "</td>" + noi + "</tr>"; };
        if (!s.khongTieuDe) {   // sheet «chỉ dòng dữ liệu» (Quá trình thâm niên) bỏ khối tên công ty / tiêu đề / đơn vị
            h += hang("<td colspan='" + soCot + "' class='sx-cty'>" + E(cty()) + "</td>");
            h += hang("<td colspan='" + soCot + "' class='sx-td'>" + E(s.tieuDe(t, k)) + "</td>");
            if (s.mauDau) s.mauDau(dong, k).forEach(function (m) { h += hang("<td colspan='" + soCot + "' class='sx-mau " + (m[1] || "") + "'>" + m[0] + "</td>"); });
            else h += hang("<td colspan='" + soCot + "' class='sx-dv'>Đơn vị: đồng</td>");
        }
        h += veDau(s).replace(/<th class='sx-so'><\/th>/g, function () { r++; return "<th class='sx-so'>" + r + "</th>"; });
        var nhomCu = null, nhomDs = {}, thuNhom = function (kk) { return !!NHOM_THU[s.k + "\u0001" + kk]; };
        if (s.nhom && s.nhomDau) dong.forEach(function (x) { var kk = s.nhom(x); (nhomDs[kk] = nhomDs[kk] || []).push(x); });
        dong.forEach(function (x, i) {
            if (s.nhom) { var tenNhom = s.nhom(x); if (tenNhom !== nhomCu) { nhomCu = tenNhom;
                h += s.nhomDau ? hang(s.nhomDau(tenNhom, nhomDs[tenNhom] || [], soCot, thuNhom(tenNhom)), "sx-nhomh sx-nhomdau" + (thuNhom(tenNhom) ? " is-thu" : ""), " data-nhomk='" + E(tenNhom) + "'")
                               : hang("<td></td><td colspan='" + (soCot - 1) + "' class='sx-nhom'>" + E(tenNhom) + "</td>", "sx-nhomh"); } }
            var lopX = (s.lopDong ? s.lopDong(x) : "") + (s.nhomDau && thuNhom(nhomCu) ? " sx-an-nhom" : "");
            h += hang(s.cot.map(function (c, j) {
                var o = oDc(s, c, j, x, i), v = giaTriDc(s, c, j, x, i, dong), khoa = laOKhoa(s, c) && c.k !== "stt", lop = (c.k === "chu" ? "sx-c" : "sx-n") + (o ? " sx-sua" : "") + (khoa && c.k !== "chu" ? " sx-khoa" : "");
                var tt = o ? " data-lan='" + (o.SoLan || 1) + "' title='" + E("💬 " + (o.LyDo || "(chưa ghi chú)") + "\nĐã sửa " + (o.SoLan || 1) + " lần · số theo công thức: " + soDep(o.GiaTriGoc) + "\nLần cuối: " + (o.NguoiSua || "") + " " + (o.NgaySua || "") + "\nChuột phải: lịch sử sửa / phục hồi") + "'" : "";
                if (o && c.k !== "chu" && c.k !== "stt" && o.GiaTriGoc != null && o.GiaTriGoc !== "" && !x._nhom) { var gm = so(giaTriGocO(s, c, j, x, i, dong)); if (Math.abs(gm - so(o.GiaTriGoc)) > 0.5) { lop += " sx-nguondoi"; NGUON_DOI.push({ s: s, c: c, j: j, x: x, i: i, o: o, moi: gm }); tt = " title='" + E("⚠ Ô sửa tay — số liên kết/công thức đã đổi: lúc sửa " + soDep(o.GiaTriGoc) + " → nay " + soDep(gm) + "\nĐang giữ số sửa: " + soDep(o.GiaTriMoi) + " · 💬 " + (o.LyDo || "") + "\nBấm nút «⚠ Số liên kết đổi» trên thanh công cụ để chấp nhận số mới hay giữ số sửa.") + "'"; } }
                if (khoa && c.ct && !o) tt = " title='" + E("ƒ " + c.ct + " (ô tính tự động — sửa tay được nhưng có cảnh báo; nên sửa ô nguồn)") + "'";
                if (c.nhap && c.nhap(x)) { lop += " sx-onhap"; if (!o) tt = " title='✎ Ô nhập — sửa được (nhấp đúp / gõ số). Các bậc còn lại và bảng lương liên quan tự tính lại, có hỏi xác nhận trước khi lưu.\nChuột phải: lịch sử đổi thang (người sửa, ngày sửa) + phục hồi dữ liệu ban đầu.'"; }
                var lienQuan = false;
                if (!o && c.k !== "chu" && c.k !== "stt" && Object.keys(dc).length && v !== "" && v != null) { var g0 = so(giaTriGocO(s, c, j, x, i, dong)); if (Math.abs(so(v) - g0) > 0.5) { lienQuan = true; lop += " sx-lienquan"; tt = " title='" + E(moTaLienQuan(x, v, g0)) + "'"; } }
                var thoaThuan = s.k === "quatrinh" && (x.LuongCBNguon === "TS" || x.HeSo == null || String(x.TuNgay || "").slice(0, 10) < "2026-01-01");   // trước 01/01/2026 chưa có phiên bản thang → không so   // [02/12] lương thoả thuận (tham số người) / khoán: giữ mức thực trả — không cảnh báo lệch thang
                if (thoaThuan && (c.kiemHs || c.truong === "LuongCB") && x.LuongThang != null && (Math.abs(so(x.LuongThang) - so(x.LuongCB)) > 1 || (x.HeSo != null && x.HeSoThang != null && Math.abs(so(x.HeSo) - so(x.HeSoThang)) > 0.005))) { lop += " sx-thoathuan"; tt = " title='" + E("Lương thoả thuận (giữ mức thực trả): Lương CB (E) " + n0(x.LuongCB) + (x.HeSo != null ? " · hệ số đóng BH " + (+x.HeSo).toLocaleString("vi-VN", { maximumFractionDigits: 4 }) : " · khoán / CTV") + "\nTham chiếu thang " + (x.TenVTVL || x.MaVTVL || "") + " bậc " + (x.BacThang || 1) + ": hệ số " + (+x.HeSoThang).toLocaleString("vi-VN", { maximumFractionDigits: 4 }) + " · mức " + n0(x.LuongThang) + "\nNhấp đúp ô «Mức theo thang» nếu muốn áp theo thang.") + "'"; }
                if (!thoaThuan && s.k === "quatrinh" && c.kiemHs && x.HeSo != null && x.HeSoThang != null && Math.abs(so(x.HeSo) - so(x.HeSoThang)) > 0.005) { lop += " sx-saict"; tt = " title='" + E("⚠ Hệ số nhập " + (+x.HeSo).toLocaleString("vi-VN", { maximumFractionDigits: 4 }) + " ≠ hệ số tra từ thang " + (x.TenVTVL || x.MaVTVL || "") + " bậc " + (x.BacThang || 1) + " = " + (+x.HeSoThang).toLocaleString("vi-VN", { maximumFractionDigits: 4 }) + "\nĐề xuất: sửa bậc của giai đoạn hoặc điều chỉnh thang cho đúng (hệ số phải tra từ thang).") + "'"; }
                if (!thoaThuan && s.k === "quatrinh" && c.truong === "LuongCB" && x.LuongThang != null && Math.abs(so(x.LuongThang) - so(x.LuongCB)) > 1) { lop += " sx-khacthang"; tt = " title='" + E("ℹ Lương CB (E) " + n0(x.LuongCB) + " khác mức theo thang " + n0(x.LuongThang) + " (chênh " + n0(so(x.LuongCB) - so(x.LuongThang)) + ")\nNhấp đúp ô «Mức theo thang» để áp theo thang; nhấp đúp ô này để sửa; chuột phải: lịch sử.") + "'"; }
                // [02/12] Mức lương cơ sở: tăng / giảm so với mức áp dụng liền trước
                if (s.k === "min" && j === 3 && i > 0 && g(x, "Id") && dong[i - 1] && g(dong[i - 1], "Id")) { var mCu = so(g(dong[i - 1], "MucLuongCoSo")), mMoi = so(g(x, "MucLuongCoSo"));
                    if (Math.abs(mMoi - mCu) > 0.5) { var lenM = mMoi > mCu; lop += lenM ? " sx-tttang" : " sx-ttgiam"; tt = " title='" + E((lenM ? "▲ TĂNG" : "▼ GIẢM") + " so với mức trước (từ " + ngayVN(g(dong[i - 1], "TuNgay")) + "): " + n0(mCu) + " → " + n0(mMoi) + " (" + (lenM ? "+" : "−") + n0(Math.abs(mMoi - mCu)) + (mCu ? ", " + (lenM ? "+" : "−") + (Math.abs(mMoi - mCu) / mCu * 100).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%" : "") + ")") + "'"; } }
                // [02/12] Mức đóng: tăng / giảm so với giai đoạn liền trước của cùng nhân sự
                if (s.k === "quatrinh" && c.v === "MucDong" && x.MucDong != null && !x._nhom) {
                    var trD = null; for (var qd = i - 1; qd >= 0; qd--) { var yd = dong[qd]; if (!yd || yd._nhom) continue; if (String(yd.NhanSuId || "").toLowerCase() !== String(x.NhanSuId || "").toLowerCase()) break; if (yd.MucDong != null) { trD = yd; break; } }
                    if (trD && Math.abs(so(x.MucDong) - so(trD.MucDong)) > 1) { var lenD = so(x.MucDong) > so(trD.MucDong); lop += lenD ? " sx-tttang" : " sx-ttgiam";
                        tt = " title='" + E((lenD ? "▲ TĂNG" : "▼ GIẢM") + " mức đóng so với giai đoạn trước (" + ngayVN(trD.TuNgay) + "): " + n0(trD.MucDong) + " → " + n0(x.MucDong) + " (" + (lenD ? "+" : "−") + n0(Math.abs(so(x.MucDong) - so(trD.MucDong))) + ")") + "'"; }
                }
                // [02/12] Mức theo thang: tăng / giảm so với giai đoạn liền trước của cùng nhân sự (▲ / ▼, comment số trước)
                if (s.k === "quatrinh" && c.truong === "LuongThang" && x.LuongThang != null) {
                    var tr0 = null; for (var q0 = i - 1; q0 >= 0; q0--) { var y0 = dong[q0]; if (!y0 || y0._nhom) continue; if (String(y0.NhanSuId || "").toLowerCase() !== String(x.NhanSuId || "").toLowerCase()) break; if (y0.LuongThang != null) { tr0 = y0; break; } }
                    if (tr0 && Math.abs(so(x.LuongThang) - so(tr0.LuongThang)) > 1) { var len0 = so(x.LuongThang) > so(tr0.LuongThang); lop += len0 ? " sx-tttang" : " sx-ttgiam";
                        var ttMuc = (len0 ? "▲ TĂNG" : "▼ GIẢM") + " so với giai đoạn trước (" + ngayVN(tr0.TuNgay) + "): " + n0(tr0.LuongThang) + " → " + n0(x.LuongThang) + " (" + (len0 ? "+" : "−") + n0(Math.abs(so(x.LuongThang) - so(tr0.LuongThang))) + ")"; }
                }
                if (s.k === "quatrinh" && c.truong === "LuongThang" && x.LuongThang != null) { lop += " sx-thang"; if (!tt) tt = " title='" + E("Mức theo Thang bảng lương = hệ số bậc " + (x.BacThang || 1) + " (" + (+x.HeSoThang).toLocaleString("vi-VN", { maximumFractionDigits: 4 }) + ") × Lmin " + n0(x.LminThang) + "\nNhấp đúp: áp mức này làm Lương CB (E) của giai đoạn." + (typeof ttMuc === "string" && ttMuc ? "\n" + ttMuc : "")) + "'"; }
                var tuGoiY = null;
                if (s.k === "ns3341" && c.ma === "N" && !o && !x._nhom && !khoaLuu(x) && !daChiKhoa() && !so(x.TamUngDuAn)) { var zt = tuMD(x); if (zt && zt.MacDinh == null) tuGoiY = zt; }
                if (!lienQuan && c.goc && !o && !x._nhom && c.k !== "chu") { var gv = c.goc(x); if (Math.abs(so(v) - gv) > 1) { lop += " sx-lech"; tt = " title='" + E("ƒ Số tính theo công thức / liên kết: " + n0(v) + "\nSố đang lưu trong bảng lương: " + n0(gv) + " (chênh " + n0(so(v) - gv) + ")\nDo ô nguồn đã sửa (E, G, K, giờ làm thêm…) — chuột phải → «Kiểm tra & khắc phục» để ghi số mới (công thức khớp).") + "'"; } }
                if (s.k === "ns3341" && c.ma === "N" && !o && !x._nhom && !khoaLuu(x) && !daChiKhoa() && !tuGoiY && !(LD.d && LD.d.DaDuyet)) {   // [02/12] chưa duyệt: số N là ĐỀ XUẤT (comment)
                    var zd = tuMD(x); if (zd && zd.MacDinh != null) { lop += " sx-dexuat"; tt = " title='" + E("💬 ĐỀ XUẤT (chờ duyệt lương): Tạm ứng dự án = " + n0(zd.MacDinh) + " — bằng nhau ở 3 tháng đã chi gần nhất (" + (zd.CacSo || []).map(function (q) { return "T" + q.Thang + " " + n0(q.GiaTri); }).join(" · ") + "), tổng mọi dự án.\nSố đang lưu: " + n0(so(x.TamUngDuAn)) + "\nBẤM Ô để chọn phương án (theo đề xuất / tháng gần nhất / để trống / nhập khác) — lưu vết, phục hồi theo lần.") + "'"; }
                }
                if (!x._nhom && ((s.k === "ns3341" && c.ma === "Q") || (s.k === "ctv" && c.ma === "H"))) {
                    var tTr = ttTruoc(s.k, x), tNay = so(v);
                    if (tTr === null) { lop += " sx-ttmoi"; tt = " title='" + E("🆕 Tháng trước (" + TTTR.nhan + ") chưa lĩnh ở bảng này — tháng này " + n0(tNay)) + "'"; }
                    else if (tTr !== undefined && Math.abs(tNay - tTr) > 1) { var tang = tNay > tTr; lop += tang ? " sx-tttang" : " sx-ttgiam";
                        tt = " title='" + E((tang ? "▲ TĂNG" : "▼ GIẢM") + " so với tháng trước\nTháng trước (" + TTTR.nhan + ") đã lĩnh: " + n0(tTr) + "\nTháng này: " + n0(tNay) + "\nChênh: " + (tang ? "+" : "−") + n0(Math.abs(tNay - tTr)) + " (" + (tTr ? (Math.round(Math.abs(tNay - tTr) / Math.abs(tTr) * 1000) / 10).toLocaleString("vi-VN") + "%" : "—") + ")") + "'"; }
                    else if (tTr !== undefined) tt = " title='" + E("= Bằng tháng trước (" + TTTR.nhan + "): " + n0(tTr)) + "'";
                }
                // [02/12] TRỪ / KHÔNG TRỪ BH: tham chiếu tháng trước để gợi ý + comment cho người làm lương chọn (tháng chưa chi, dòng chưa chốt)
                if (s.k === "ns3341" && c.ma === "F" && !x._nhom && !khoaLuu(x) && !daChiKhoa() && !/sx-(giudo|saict|lech|nguondoi)/.test(lop)) {
                    var k0 = ky(), bhTr; if (TTTR.key !== k0.nam + "-" + k0.thang) napTTTR(); else if (TTTR.bh) { var a0 = g(x, "NhanSuId") ? TTTR.bh["#" + String(g(x, "NhanSuId")).toLowerCase()] : undefined; bhTr = a0 == null ? TTTR.bh["@" + bo(g(x, "HoTen"))] : a0; }
                    if (bhTr !== undefined) {
                        var truTr = so(bhTr) > 0, truNay = so(v) > 0, nguyenTac = !khongDongBH(x), j5x = j5Cua(x), gx = ns(x, "G");
                        var moTa = "Tháng trước (" + TTTR.nhan + "): " + (bhTr == null ? "chưa có dòng lương" : truTr ? "TRỪ BH " + n0(bhTr) : "KHÔNG trừ BH") +
                                   "\nTháng này: ngày công " + (n1(gx) || "0") + "/" + (n1(j5x) || "0") + " → theo nguyên tắc " + (nguyenTac ? "TRỪ BH (10,5% lương đóng)" : "KHÔNG trừ (nghỉ không lương ≥ 14 ngày)") +
                                   "\nĐang tính: " + (truNay ? "trừ " + n0(v) : "không trừ");
                        if (bhTr != null && truTr !== truNay) { lop += " sx-bhgoiy"; tt = " title='" + E("💬 CẦN CHỌN — trừ / không trừ BH khác tháng trước\n" + moTa + "\nGợi ý: " + (truTr ? "tháng trước có trừ → xem lại nếu vẫn đóng BH tháng này" : "tháng trước không trừ → xác nhận tháng này bắt đầu đóng BH") +
                                   "\nBẤM Ô để chọn phương án: như tháng trước / theo nguyên tắc / trừ BH / không trừ BH (lưu vết, phục hồi được).") + "'"; }
                        else if (!/title=/.test(tt)) tt = " title='" + E("Như tháng trước — " + moTa) + "'";
                    }
                }
                // [02/12] sheet Thời vụ: ô thiếu thông tin (dự án / CCCD / tài khoản / ngân hàng) → đánh dấu đỏ nhạt + comment cần bổ sung
                if (s.k === "thoivu" && !x._nhom && x.Id && c.tv && x.Goc) { var gTv = tvGoc(x, c.tv);
                    if (gTv.khac) { lop += " sx-tvsua"; tt = " title='" + E("✎ Đã sửa — gốc: " + (gTv.hien || "(trống)") + "\nChuột phải: lịch sử ô · phục hồi theo lần · trả về gốc · ↶ Ctrl+Z hoàn tác") + "'"; } }
                if (s.k === "thoivu" && !x._nhom && x.Id && /^(DuAnId|CCCD|SoTaiKhoan|NganHang)$/.test(c.tv || "") && !(c.tv === "DuAnId" ? x.MaDuAn : x[c.tv])) {
                    lop += " sx-thieu"; tt = " title='" + E("⚠ Thiếu " + ({ DuAnId: "dự án (chi phí dự án sẽ không đối chiếu được)", CCCD: "số CCCD (căn cứ trả lương / khấu trừ thuế)", SoTaiKhoan: "số tài khoản nhận tiền", NganHang: "ngân hàng" })[c.tv] + " — nhấp đúp để nhập.") + "'"; }
                if (tuGoiY) { lop += " sx-goiy"; tt = (tuGoiY.GoiY != null && so(tuGoiY.GoiY) !== 0 ? " data-goiy='gợi ý " + n0(tuGoiY.GoiY) + "'" : "") + " title='" + E("💬 ĐỀ XUẤT (chờ duyệt lương): Tạm ứng dự án — để TRỐNG cho người làm lương tự nhập: " + ((tuGoiY.CacSo || []).length ? "các tháng đã chi gần nhất " + tuGoiY.CacSo.map(function (q) { return "T" + q.Thang + " " + n0(q.GiaTri); }).join(" · ") + " không bằng nhau" : "chưa đủ 3 tháng đã chi") + "." + (tuGoiY.GoiY != null ? "\nGợi ý (tháng gần nhất " + (tuGoiY.ThangGoiY || "") + "): " + n0(tuGoiY.GoiY) : "") + "\nSố đang lưu: " + n0(so(x.TamUngDuAn)) + "\nBẤM Ô để chọn phương án (theo gợi ý / để trống / nhập khác) — lưu vết.") + "'"; }
                if (s.k === "ns3341" && c.ma === "E" && !x._nhom) { var gdE = gdTai(x); if (gdE && gdE.LuongThang != null && Math.abs(so(gdE.LuongThang) - so(gdE.LuongCB)) > 1) { lop += " sx-khacthang"; tt = " title='" + E("ℹ Lương CB theo Quá trình thâm niên: " + n0(gdE.LuongCB) + "\nMức theo Thang bảng lương (" + (gdE.TenVTVL || gdE.MaVTVL || "") + " · bậc " + (gdE.BacThang || 1) + " × " + n0(gdE.LminThang) + "): " + n0(gdE.LuongThang) + " (chênh " + n0(so(gdE.LuongCB) - so(gdE.LuongThang)) + ")\nNguồn E đang dùng: " + (NGUON_E === "thang" ? "Thang bảng lương" : "Quá trình thâm niên") + " — đổi ở ô «Nguồn E» trên thanh công cụ.") + "'"; } }
                if (s.k === "ns3341" && (c.ma === "M" || c.ma === "E") && !x._nhom) { var kSan = kiemSan(x); if (kSan && (c.ma === "M") !== !!kSan.canh) kSan = null; /* cảnh báo ở ô M (thực lĩnh), ghi chú ở ô E */ if (kSan) { lop += kSan.info ? " sx-khonghuong" : " sx-duoisan"; tt = " title='" + E(moTaSan(kSan) + (tt ? "\n\n" + $("<div>").html(tt.replace(/^ title='|'$/g, "")).text() : "")) + "'"; } }
                if (s.k === "ns3341" && c.ma && CT_NS[c.ma] && !x._nhom) { var ks = kiemNS(x, c.ma); if (ks) { var thucTe = daChiKhoa() || khoaLuu(x);   // [02/12] tháng đã chi: giữ giá trị thực tế, khác nguyên tắc → ĐỎ
                    lop += thucTe ? " sx-giudo" : " sx-saict"; tt = " title='" + E((thucTe ? "🔴 GIÁ TRỊ THỰC TẾ ĐÃ CHI (giữ nguyên) khác nguyên tắc — " : "") + moTaSaiCT(ks) + (o ? "\n💬 " + (o.LyDo || "") : "")) + "'"; } }
                if (!x._nhom && s.k === "bhxh" && c.ma === "NLD" && (daChiKhoa() || khoaLuu(x))) { var bhTT = so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn), bhNT = khongDongBH(x) ? 0 : Math.round(so(x.LuongCoBan) * tl().nld);
                    if (Math.abs(bhTT - bhNT) > 2) { lop += " sx-giudo"; tt = " title='" + E("🔴 GIÁ TRỊ THỰC TẾ ĐÃ CHI (giữ nguyên) khác nguyên tắc — BH NLĐ = lương đóng BH × 10,5% (nghỉ không lương ≥ 14 ngày → 0)\nĐúng nguyên tắc: " + n0(bhNT) + " · thực tế: " + n0(bhTT) + " (chênh " + n0(bhTT - bhNT) + ")") + "'"; } }
                if (!x._nhom && ((s.k === "ns3341" && c.ma === "F") || (s.k === "bhxh" && c.ma === "D")) && giuBH(x)) { lop += " sx-giudo"; tt = " title='" + E("🔴 GIỮ NGUYÊN số đã lưu (đóng bảo hiểm) — theo quy tắc nghỉ không lương ≥ 14 ngày (công chuẩn " + j5Cua(x) + " − công " + ns(x, "G") + ") thì không đóng BH (= 0).\nĐã quyết định giữ nguyên, chỉ đánh dấu đỏ.") + "'"; }
                var dt = s.dauTbl && c.tbl ? s.dauTbl(x, c) : null;
                if (dt) { lop += " sx-tbldoi"; tt = " data-tbl='" + E(dt.id) + "' title='" + E(dt.tt + "\nChuột phải: lịch sử lần đổi thang") + "'"; }
                if (c.tk && x.HoTen && !x._nhom) return "<td class='" + lop + "' data-r='" + i + "' data-j='" + j + "'><button type='button' class='sx-tknut' data-tk='" + i + "' title='Sửa tài khoản ngân hàng nhận lương (ghi vào hồ sơ nhân sự, lưu lịch sử, phục hồi được)'>" +
                    (v ? E(v) : "<i class='chua'>Chưa có — bấm để nhập</i>") + " <i class='fas fa-pen' aria-hidden='true'></i></button>" + (tkCua(x) && tkCua(x).SoLanSua ? "<span class='sx-tkls' title='Đã sửa " + tkCua(x).SoLanSua + " lần'>↺</span>" : "") + "</td>";
                if (s.k === "thoivu" && !x._nhom && x.Id && c.tv === "DuAnId" && !x.MaDuAn && x.GoiYMaDuAn) return "<td class='" + lop + " sx-tvgy' data-r='" + i + "' data-j='" + j + "' title='" + E("💡 Gợi ý: " + x.GoiYMaDuAn + " — " + (x.GoiYLyDo || "") + "\nBấm ✔ để đưa vào dự án này · nhấp đúp để chọn dự án khác · chuột phải: di dời / lịch sử") + "'>💡 " + E(x.GoiYMaDuAn) +
                    " <button type='button' class='sx-qtplus' data-tvgy='" + i + "' title='Đưa vào " + E(x.GoiYMaDuAn) + "'>✔</button></td>";
                if (c.tep && x._nhom && x._tvk != null) return "<td class='" + lop + "'>" + (x.MaDuAn ? "<button type='button' class='sx-qtplus' data-tvtep='" + E(x.DuAnId) + "' data-tvten='" + E(x.MaDuAn) + "' title='Tệp chứng từ chi trả của dự án tháng này'><i class='fas fa-paperclip' aria-hidden='true'></i></button>" : "") +
                    (x.MaDuAn && Math.abs(x._lech) > 1 && !TV.Khoa ? " <button type='button' class='sx-qtplus' data-tvcp='" + E(x.DuAnId) + "' title='Đưa chi phí dự án = tổng chi tiết (lưu vết, phục hồi được)'>⟳</button>" : "") +
                    (x._soGoiY ? " <button type='button' class='sx-qtplus' data-tvgyall='" + x._tvi + "' title='Áp dụng gợi ý dự án cho " + x._soGoiY + " dòng (xem trước rồi xác nhận)'>💡" + x._soGoiY + "</button>" : "") +
                    " <button type='button' class='sx-qtplus' data-tvdd='" + x._tvi + "' title='Di dời cả nhóm sang dự án khác'>⇄</button></td>";
                if (s.k === "thoivu" && x._nhom && c.v === "GhiChu" && Math.abs(x._lech) > 1) lop += " sx-tvlech";
                if (c.tep && !x._nhom) return "<td class='" + lop + (x.TepId ? "" : " sx-thieu") + "' data-r='" + i + "' data-j='" + j + "'" + (x.TepId ? "" : " title='⚠ Chưa gắn tệp minh chứng — bấm 📎 để chọn tệp chứng từ của tháng'") + ">" +
                    (x.TepDriveId ? "<a class='sx-tepl' target='_blank' rel='noopener' href='" + E(urlTep({ DriveId: x.TepDriveId, KieuTep: x.TepKieu })) + "' title='" + E("📎 " + (x.TenTep || "") + " — mở bản gốc trên Drive") + "'><i class='fas fa-paperclip' aria-hidden='true'></i><span class='sl-an'>" + E(x.TenTep || "") + "</span></a> " : x.TepId ? "<i class='fas fa-paperclip' title='" + E(x.TenTep || "") + "'></i> " : "") +
                    (x.Id && !(TV && TV.Khoa) ? "<button type='button' class='sx-qtplus' data-tvgan='" + i + "' title='Gắn / đổi tệp minh chứng'>" + (x.TepId ? "✎" : "📎") + "</button>" : "") + "</td>";
                if (c.phieu && x.HoTen) return "<td class='" + lop + "' data-r='" + i + "' data-j='" + j + "'><button type='button' class='sx-phieunut' data-ph='" + i + "' title='Xem phiếu lương'><i class='far fa-file-alt' aria-hidden='true'></i> " + E(x.HoTen) + "</button>" + nhanNghi(x) + nhanTraHo(x) + "</td>";
                if (s.k === "ns3341" && c.ma === "Q" && btCua(x).length && !xnCua(x)) { lop += " sx-btq"; tt = " title='" + E("⚠ Số bất thường (tự phát hiện): " + btCua(x).map(function (z) { return z.MoTa; }).join("\n") + "\nBấm «⚠» ở cột Ghi chú để xem / xác nhận số thực tế") + "'"; }
                if (c.btCot && x.HoTen && !x._nhom && btCua(x).length) return "<td class='" + lop + "' data-r='" + i + "' data-j='" + j + "'><button type='button' class='sx-tknut " + (xnCua(x) ? "sx-btok" : "sx-bt") + "' data-bt='" + i + "' title='" + E((xnCua(x) ? "✓ Đã xác nhận số thực tế: " + xnCua(x).LyDo + " (" + xnCua(x).Nguoi + ", " + xnCua(x).Ngay + ")\n" : "⚠ Chưa xác nhận\n") + btCua(x).map(function (z) { return z.MoTa; }).join("\n")) + "'>" + (xnCua(x) ? "✓ Số thực tế" : "⚠ Bất thường") + "</button>" + (v && !/^\s*⚠/.test(v) ? " <small>" + E(v) + "</small>" : "") + "</td>";
                var laTen = c.k === "chu" && x.HoTen && !x._nhom && typeof v === "string" && $.trim(v).slice(-String(x.HoTen).trim().length) === String(x.HoTen).trim();
                var cd = c.v === "HoTen" && x.HoTen && !(x._nhom && x._tvk != null) ? "<button type='button' class='sx-cdnut' data-cd='" + i + "' title='Thông tin nhân sự & chế độ lương' aria-label='Thông tin nhân sự và chế độ lương của " + E(x.HoTen) + "'><i class='fas fa-info-circle' aria-hidden='true'></i></button>" : "";
                if (c.nslDc && x.NhanSuId && !x._nhom) return "<td class='" + lop + ((x.DoiChieu || []).length ? " sx-nsdc" : "") + "' data-r='" + i + "' data-j='" + j + "'>" + ((x.DoiChieu || []).length ? (x.DoiChieu || []).map(function (z, q) { return "<div class='sx-nsdcd'>⚠ " + E(z.ThongBao) + " <button type='button' class='sx-qtplus sx-nsdcnut' data-nsdc='" + i + "|" + q + "' title='Đồng bộ (lịch sử, phục hồi được)'>⟳</button></div>"; }).join("") : "<span class='ok'>✓ khớp</span>") + "</td>";
                if (c.nslChip && x.NhanSuId && !x._nhom) return "<td class='" + lop + "' data-r='" + i + "' data-j='" + j + "' title='" + E(v) + "'><span class='sx-nschip sx-nschip" + NSL_MAU[nslNhom(x)] + "'>" + E(nslNhom(x)) + "</span> <small>" + E(v.replace(/^[^·]*·\s*/, "")) + "</small></td>";
                if (c.nsl && x.NhanSuId && !x._nhom) return "<td class='" + lop + "' data-r='" + i + "' data-j='" + j + "'><button type='button' class='sx-tknut' data-nsl='" + c.nsl + "' data-nsr='" + i + "' title='" + (c.nsl === "nhom" ? "Đưa vào Lương chính thức / CTV / Thời vụ / ngoài bảng lương từ ngày" : c.nsl === "tt" ? "Nghỉ việc / làm lại" : "Lịch sử cập nhật · phục hồi") + "'>" + E(v || (c.nsl === "ls" ? "—" : "")) + (c.nsl === "ls" ? "" : " <i class='fas fa-pen' aria-hidden='true'></i>") + "</button></td>";
                if (c.chonCV && x.HoTen && !x._nhom) return "<td class='" + lop + "' data-r='" + i + "' data-j='" + j + "'" + tt + "><button type='button' class='sx-tknut' data-cvdoi='" + i + "' title='Đổi vị trí việc làm / chức vụ (chọn theo chức danh áp dụng của Thang bảng lương) — mức lương tự liên kết thang + quá trình thâm niên; tháng chưa chi tự đồng bộ, tháng đã chi chỉ đánh dấu; lưu lịch sử, phục hồi được'>" + E(v || "— chọn —") + " <i class='fas fa-pen' aria-hidden='true'></i></button></td>";
                var qpLK = s.k === "ctv" && c.v === "HoTen" && !x._nhom && g(x, "Id") && lkCua(x) ? "<button type='button' class='sx-qtplus' data-lkls='" + i + "' title='Lịch sử ghi lương khoán / phục hồi'>↺</button>" : "";
                var qp = c.qtThem && x.DongDau && x.NhanSuId ? "<button type='button' class='sx-qtplus' data-qtplus='" + i + "' title='Thêm dòng quá trình cho " + E(x.HoTen) + "' aria-label='Thêm dòng quá trình cho " + E(x.HoTen) + "'>＋</button>" : "";
                return "<td class='" + lop + "'" + (c.k === "stt" ? "" : " data-r='" + i + "' data-j='" + j + "'") + tt + ">" + cd + dinh(c, v) + (laTen ? nhanNghi(x) + nhanTraHo(x) : "") + qp + qpLK + "</td>";
            }).join(""), lopX, s.nhomDau ? " data-nhomt='" + E(nhomCu) + "'" : "");
        });
        if (s.k === "nhansu") h += hang("<td class='sx-c sx-moi' colspan='" + s.cot.length + "'><button type='button' class='sx-qtthemnut' data-nsl='them'>＋ Bổ sung nhân sự (đưa vào bảng lương từ ngày)</button></td>", "sx-qtmoi");
        if (s.ghi === "tbl") h += hang("<td class='sx-c sx-moi' colspan='" + s.cot.length + "'><button type='button' class='sx-qtthemnut' data-tblthem='1' title='Định nghĩa vị trí việc làm mới: mã, tên, Bậc 1, % tăng từ bậc 2, số bậc, chức danh áp dụng — lưu lịch sử, phục hồi được'>＋ Thêm dòng thang — vị trí việc làm mới</button></td>", "sx-qtmoi");   // [02/12]
        if (s.k === "quatrinh") h += hang("<td class='sx-c sx-moi' colspan='" + s.cot.length + "'><button type='button' class='sx-qtthemnut' data-qtthem='1'>＋ Thêm dòng quá trình — nhân viên có sẵn hoặc nhân viên mới</button></td>", "sx-qtmoi");
        if (s.ghi === "mlcs") h += hang(s.cot.map(function (c, j) { var v = moiNhap[s.truong[j]]; return c.k === "stt" ? "<td class='sx-moi-stt'>＋</td>" : "<td class='" + (c.k === "chu" ? "sx-c" : "sx-n") + " sx-moi' data-r='" + dong.length + "' data-j='" + j + "' title='Gõ để thêm mức mới (cần từ ngày + mức)'>" + (v == null ? "" : E(j === 3 ? (+v).toLocaleString("vi-VN") : j <= 2 ? ngayVN(v) : v)) + "</td>"; }).join(""));
        if (!dong.length && s.ghi !== "mlcs") h += hang("<td colspan='" + soCot + "' class='sx-trong'>Không có dữ liệu tháng " + t + (loc ? " khớp \"" + E(loc) + "\"" : "") + ".</td>");
        else if (s.cot.some(function (c) { return c.tong; })) h += hang(s.cot.map(function (c, j) { if (j === 1) return "<td class='sx-c'><b>TỔNG CỘNG</b></td>"; if (!c.tong) return "<td></td>"; var tg = dong.reduce(function (a, x, i) { return c.tong === 2 && !x._nhom ? a : a + so(giaTriDc(s, c, j, x, i, dong)); }, 0);
                    var t0 = Object.keys(dc).length ? dong.reduce(function (a, x, i) { return c.tong === 2 && !x._nhom ? a : a + so(giaTriGocO(s, c, j, x, i, dong)); }, 0) : tg;
                    return Math.abs(tg - t0) > 0.5 ? "<td class='sx-n sx-lienquan' title='" + E("🔴 Tổng tự tính lại do ô đã sửa: " + n0(t0) + " → " + n0(tg) + " (chênh " + n0(tg - t0) + ")") + "'><b>" + dinh(c, tg) + "</b></td>" : "<td class='sx-n'><b>" + dinh(c, tg) + "</b></td>"; }).join(""), "sx-tong");
        // [01/12] chú thích chân sheet GỘP NHÓM (thu / mở): ƒ Công thức · 🔗 Liên kết · ⚠ Cảnh báo / bất thường · ℹ Ghi chú
        if (s.chuThich) { var nhom = { ct: [], lk: [], cb: [], gc: [] };
            s.chuThich(dong, k).forEach(function (m, i) { var t2 = String(m[0] || ""); if (!t2) return;
                var loai = i === 0 || /^(Công thức|ƒ)/.test(t2) ? "ct" : /^🔗/.test(t2) ? "lk" : (/^⚠/.test(t2) || m[1]) ? "cb" : "gc";
                nhom[loai].push(t2.replace(/^Công thức:\s*/, "").replace(/^🔗\s*/, "").replace(/^⚠\s*/, "")); });
            var ten = { ct: "ƒ Công thức", lk: "🔗 Liên kết", cb: "⚠ Cảnh báo / bất thường", gc: "ℹ Ghi chú" }, khoi = "";
            ["ct", "lk", "cb", "gc"].forEach(function (g2) { if (!nhom[g2].length) return;
                khoi += "<details class='sx-ctn sx-ctn--" + g2 + "'" + (g2 === "cb" ? " open" : "") + "><summary>" + ten[g2] + " <small>(" + nhom[g2].length + ")</small></summary><ul>" + nhom[g2].map(function (z) { return "<li>" + E(z) + "</li>"; }).join("") + "</ul></details>"; });
            if (khoi) h += hang("<td colspan='" + soCot + "' class='sx-ct sx-ct--gop'>" + khoi + "</td>"); }
        return h + "</tbody></table>";
    }
    /* phiếu lương một người theo mẫu sheet PHIEU-IN: I. Lương căn bản · II. Phụ cấp (6.0–6.11) · III. Tổng cộng · IV. Ghi chú — có In */
    /* [01/12] PHIẾU LƯƠNG theo mẫu Excel PHIẾU-IN: đầu (công ty + địa chỉ), PHIẾU LƯƠNG / Tháng, I Lương căn bản · II Phụ cấp · III Tổng chi phí giảm trừ · IV Tổng cộng và truy lãnh */
    function phieuDuLieu(x) {
        var k = ky(), ctv = !!x._ctv, E0 = so(x.LuongCoBan), L = so(x._lmin), bh = ctv ? 0 : so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn);
        var gio = (!ctv && gioCua(x.HoTen, x.MaNhanSu)) || x._gio || { t: 0, c: 0 }, soGio = gio.t + gio.c, ot = ctv ? 0 : Math.round((gio.t * 1.5 + gio.c * 2) * E0 / 176);
        var K = ctv ? 0 : so(x.TienOtBangLuong) + so(x.ThuongKhac); if (ot > K) ot = K;
        var pc = ctv ? [["Ngày nghỉ / tăng thêm", x._tangThem != null ? so(x._tangThem) : so(x._ctv.NgayNghiTangThem)]] : [["Phụ cấp cơm trưa", so(x.PcAnTrua)], ["Phụ cấp Xăng xe", so(x.PcXangXe)], ["Tạm ứng DA", so(x.TamUngDuAn)], ["Tiền thưởng", K - ot]];
        var tongPc = pc.reduce(function (a2, p) { return a2 + p[1]; }, 0) + ot;
        var giam = ctv ? [["- Tạm ứng / nghỉ", so(x.TongCong) - so(x.ThucLanh)]] : [["- Bảo hiểm NLĐ đóng", bh], ["- Thuế TNCN", so(x.ThueTncn)], ["- Tạm ứng lương", so(x.TamUng)], ["- Khấu trừ khác", so(x.KhauTruKhac)]];
        giam = giam.filter(function (z, i) { return i === 0 || z[1]; });
        var dvc = (DV.ds || []).filter(function (v) { return String(v.Id).toLowerCase() === String(DV.chon || "").toLowerCase(); })[0] || (DV.ds || []).filter(function (v) { return v.IsDefault; })[0] || {};
        return { k: k, ctv: ctv, E0: E0, L: L, bh: bh, soGio: soGio, ot: ot, pc: pc, tongPc: tongPc, giam: giam, tongGiam: giam.reduce(function (a2, z) { return a2 + z[1]; }, 0),
                 hs: x._bac && x._bac.HeSoLuong ? +x._bac.HeSoLuong : !ctv && L ? Math.round(E0 / L * 100) / 100 : 1, bac: x._bac ? (x._bac.BacLuongText || (x._bac.BacLuong ? x._bac.BacLuong + (x._bac.TongBac ? "/" + x._bac.TongBac : "") : "")) : "", nlvC: so(x.SoCongChuan) || (ctv ? so(x._ctv.SoNgayLamViecQuyDinh) : 0), nlv: so(x.SoCong) || (ctv ? so(x._ctv.SoNgayCong) : 0), cty: String(dvc.TenGoi || cty()).trim().toUpperCase(), diaChi: dvc.DiaChi || "", ma: x._ma || x._loai || "" };
    }
    function phieuHtml(x) {
        var p = phieuDuLieu(x), f = function (v) { return (Math.round(so(v)) || 0).toLocaleString("vi-VN"); };
        var td = function (v, cls, cs) { return "<td" + (cls ? " class='" + cls + "'" : "") + (cs ? " colspan='" + cs + "'" : "") + ">" + (v == null ? "" : v) + "</td>"; };
        var h = "<div class='pl-giay'><div class='pl-cty'>" + E(p.cty) + "</div>" + (p.diaChi ? "<div class='pl-dc'>Đ/c: " + E(p.diaChi) + "</div>" : "") +
            "<div class='pl-td'>PHIẾU LƯƠNG</div><div class='pl-ky'>Tháng: " + ("0" + p.k.thang).slice(-2) + "/" + p.k.nam + "</div><table class='pl'><colgroup><col style='width:6%'><col style='width:32%'><col style='width:24%'><col style='width:18%'><col style='width:20%'></colgroup><tbody>";
        h += "<tr>" + td(E(p.ma), "c b") + td("Họ và tên:", "b") + td(E(x.HoTen)) + td("Tổng số NLV:", "b") + td(p.nlvC || "", "n b") + "</tr>";
        h += "<tr>" + td("") + td("Vị trí việc làm:", "b") + td(E(x.ChucVu || "")) + td("Số NLV:", "b") + td(p.nlv ? (+p.nlv).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) : "", "n b") + "</tr>";
        h += "<tr class='pl-muc'>" + td("I", "c b") + td(p.ctv ? "Tiền công khoán:" : "Lương căn bản:", "b", 4) + "</tr>";
        h += "<tr>" + td("") + td("Bậc lương") + td(E(p.bac)) + td("Hệ số lương") + td(String(p.hs).replace(".", ","), "n") + "</tr>";
        h += "<tr>" + td("") + td("Mức lương tối thiểu vùng:") + td(f(p.L), "n") + td(p.ctv ? "Mức khoán:" : "Lương cơ bản:") + td(f(p.E0), "n b") + "</tr>";
        if (!p.ctv) {
            h += "<tr>" + td("") + td("- % Bảo hiểm NLĐ đóng:") + td("10,5%", "n") + td("") + td(f(p.bh), "n") + "</tr>";
            h += "<tr>" + td("") + td("% Bảo hiểm công ty đóng:") + td("21,5%", "n") + td("") + td(f(p.E0 * .215), "n") + "</tr>";
            h += "<tr>" + td("") + td("Tổng chi phí Bảo hiểm:", "b") + td("32%", "n b") + td("") + td(f(p.E0 * .32), "n b") + "</tr>";
        }
        h += "<tr class='pl-muc'>" + td("II", "c b") + td("Phụ cấp", "b", 3) + td(f(p.tongPc), "n b") + "</tr>";
        p.pc.forEach(function (z) { h += "<tr>" + td("") + td(z[0]) + td("", "", 2) + td(f(z[1]), "n") + "</tr>"; });
        if (!p.ctv) h += "<tr>" + td("") + td((+p.soGio).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " giờ làm thêm", "", 3) + td(f(p.ot), "n") + "</tr>";
        h += "<tr class='pl-muc'>" + td("III", "c b") + td("Tổng chi phí giảm trừ", "b", 3) + td(f(p.tongGiam), "n b do") + "</tr>";
        p.giam.forEach(function (z) { h += "<tr>" + td("") + td(z[0], "", 3) + td(f(z[1]), "n do") + "</tr>"; });
        h += "<tr class='pl-tong'>" + td("IV", "c b") + td("Tổng cộng và truy lãnh:", "b", 3) + td(f(x.ThucLanh), "n b") + "</tr>";
        h += "<tr>" + td("") + td("<i>(Cá nhân tự quyết toán thuế TNCN)</i>", "", 4) + "</tr>";
        h += "<tr class='pl-tk'>" + td("V", "c b") + td("Tài khoản nhận lương:", "b") + td(E(tkChu(x) || "Chưa có số tài khoản"), "", 2) + td("<button type='button' class='sl-nut' data-tksua><i class='fas fa-pen' aria-hidden='true'></i> Sửa</button>", "c") + "</tr>";
        return h + "</tbody></table></div>";
    }
    /* [02/12] THÊM DÒNG QUÁ TRÌNH THÂM NIÊN ngay trên sheet (nhân viên có sẵn / mới): tên, chức vụ ↔ VTVL lấy từ dữ liệu có sẵn;
       bậc · hệ số · Lmin · mức đóng theo THANG BẢNG LƯƠNG phiên bản tại «từ ngày» (sp_HR_QuaTrinhThamNien_Them XEM — tính phía máy chủ);
       lưu → tự khép dòng trước, ghi Lương CB (E), RÀ SOÁT ÁP DỤNG từng tháng (tháng đã chi: giữ số thực chi, chỉ đánh dấu); lịch sử + phục hồi. */
    var QT_THEM = { qt: {}, lan: [] }, QT_GY = null;
    function napQtThem() {
        return goi("qt-them-goiy", { HanhDong: "DS" }).then(function (d) {
            QT_THEM = { qt: {}, lan: (d && d.Lan) || [] };
            QT_THEM.lan.forEach(function (l) { if (!l.DaPhucHoi && l.QtId) QT_THEM.qt[String(l.QtId).toLowerCase()] = l; });
            if (ve && ve.s.k === "quatrinh") giuCuon(function () { mo("quatrinh"); });
        }, function () { });
    }
    // [04/12] mẫu 18 — phòng ban (nhóm theo đơn vị), tên loại HĐ, đính kèm dòng quá trình (KT_DINHKEM 'QTBL' qua /Luong/QtDinhKem — quyền Lương)
    function qtPbOpt(gy) {
        var nhom = {}, thu = [];
        (gy.PhongBan || []).forEach(function (p) { var k = p.TenDonVi || "(chưa gắn đơn vị)"; if (!nhom[k]) { nhom[k] = []; thu.push(k); } nhom[k].push(p); });
        return thu.map(function (k) { return "<optgroup label='" + E(k) + "'>" + nhom[k].map(function (p) { return "<option value='" + E(p.PhongBanId) + "'>" + E(p.TenGoi) + "</option>"; }).join("") + "</optgroup>"; }).join("");
    }
    function qtTenLhd(gy, id) { var l = (gy.LoaiHopDong || []).filter(function (x) { return +x.Id === +id; })[0]; return l ? l.Ten : ""; }
    function qtDinhKem(qtId, ten) {
        var mo = function () { SBKT.dinhKem("QTBL", qtId, ten || "Dòng quá trình", null, "/Luong/QtDinhKem/"); };
        if (w.SBKT) mo(); else $.ajax({ url: "/js/sb-kt-congcu.js?v=1112m6", dataType: "script", cache: true }).done(mo);
    }
    function moThemQT(x0, opt) {
        opt = opt || {};
        var lay = QT_GY ? $.Deferred().resolve(QT_GY).promise() : goi("qt-them-goiy", { HanhDong: "GOIY" }).then(function (d) { QT_GY = d || { NhanSu: [], ChucVu: [] }; return QT_GY; });
        lay.then(function (gy) {
            var homNay = new Date(), tu0 = opt.tu || (homNay.getFullYear() + "-" + ("0" + (homNay.getMonth() + 1)).slice(-2) + "-01");
            var ns0 = x0 ? (gy.NhanSu || []).filter(function (n) { return String(n.NhanSuId).toLowerCase() === String(x0.NhanSuId || "").toLowerCase(); })[0] : null;
            // [04/12] sheet đang lọc đúng MỘT người (vd nhúng trong hồ sơ nhân sự) → điền sẵn người đó
            if (!ns0) { var tl = $.trim($("#slLoc").val() || ""); if (tl) { var m1 = (gy.NhanSu || []).filter(function (n) { return bo(n.HoTen) === bo(tl); }); if (m1.length === 1) ns0 = m1[0]; } }
            var h = "<div class='tbl-ad'><p>Tên, chức vụ / vị trí lấy từ dữ liệu có sẵn; <b>bậc · hệ số · Lmin · mức đóng</b> tính theo sheet <b>Thang bảng lương</b> (phiên bản hiệu lực tại «từ ngày»). Lưu xong hệ thống tự khép dòng trước, ghi Lương CB (E) và rà soát áp dụng các tháng — <b>tháng đã chi trả giữ nguyên số thực chi, chỉ đánh dấu</b>.</p>" +
                "<div class='tbl-ad__dk'><label class='rong'>Nhân sự (gõ tên — không có trong danh sách = nhân viên mới)<input class='qt-ten' type='text' list='qtDsNs' autocomplete='off' value='" + E(ns0 ? ns0.HoTen : "") + "'></label>" +
                "<label class='qt-moi' hidden>Mã NS (nhân viên mới)<input class='qt-ma' type='text' autocomplete='off'></label>" +
                "<label>Từ ngày<input class='qt-tu' type='date' value='" + tu0 + "'></label>" +
                "<label class='rong'>Chức vụ — theo vị trí việc làm / chức danh áp dụng của Thang bảng lương<span class='qt-cvhang'><select class='qt-cv'>" + qtCvOpt(gy) + "</select>" +
                    "<button type='button' class='sl-nut' data-cvmoi title='Thêm chức danh mới vào một vị trí của thang (lưu lịch sử)'>＋ Chức danh</button><button type='button' class='sl-nut' data-cvsua title='Đổi tên / chuyển thang chức danh đang chọn (lưu lịch sử)'>✎</button></span></label>" +
                "<label>Bậc<select class='qt-bac'><option value=''>tự động</option></select></label>" +
                "<label>Mức đóng (bỏ trống = theo thang)<input class='qt-muc' type='text' inputmode='numeric' autocomplete='off'></label>" +
                // [04/12] mẫu Figma 18: loại hợp đồng + phòng ban trong cùng form (bỏ trống = như hồ sơ; dòng hiện hành → đồng bộ hồ sơ, phục hồi được)
                "<label>Loại hợp đồng<select class='qt-lhd'><option value=''>như hồ sơ</option>" + (gy.LoaiHopDong || []).map(function (l) { return "<option value='" + l.Id + "'>" + E(l.Ten) + "</option>"; }).join("") + "</select></label>" +
                "<label>Phòng ban<select class='qt-pb'><option value=''>như hồ sơ</option>" + qtPbOpt(gy) + "</select></label>" +
                "<label class='qt-chk'><input class='qt-ap' type='checkbox' checked> Ghi Lương CB (E) = mức đóng từ «từ ngày»</label>" +
                "<label class='rong'>Lý do<input class='qt-ly' type='text' autocomplete='off' placeholder='vd: lên bậc 3 · bổ nhiệm trưởng phòng · nhân viên mới'></label></div>" +
                "<datalist id='qtDsNs'>" + (gy.NhanSu || []).map(function (n) { return "<option value='" + E(n.HoTen) + "'>" + E([n.MaNhanSu, n.TenChucVu].filter(Boolean).join(" · ")) + "</option>"; }).join("") + "</datalist>" +
                "<div class='qt-xem'><p class='ghichu'>Chọn nhân sự, từ ngày, chức vụ để xem trước.</p></div>";
            var ls = QT_THEM.lan;
            if (ls.length) h += "<details class='qt-ls'><summary>Lịch sử thêm dòng (" + ls.length + ")</summary><table class='tbl-ad__b'><thead><tr><th>Lúc</th><th>Người</th><th>Nhân sự</th><th>Từ ngày</th><th>Lý do</th><th>Tháng đã chi</th><th></th></tr></thead><tbody>" +
                ls.map(function (l) { return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + E(l.HoTen || "") + "</td><td>" + E(ngayVN(l.TuNgay) || "") + "</td><td>" + E(l.LyDo || "") + "</td><td>" + E(l.ThangDaChi || "—") + "</td><td>" +
                    (l.DaPhucHoi ? "<i>đã phục hồi</i>" : (l.QtId ? "<a href='#' data-qtdk='" + E(l.QtId) + "' data-ten='" + E((l.HoTen || "") + " từ " + (ngayVN(l.TuNgay) || "")) + "' title='Quyết định / hợp đồng kèm dòng này'>📎 Tệp</a> · " : "") + "<a href='#' data-qtph='" + E(l.LanId) + "'>↺ Phục hồi</a>") + "</td></tr>"; }).join("") + "</tbody></table></details>";
            h += "</div>";
            var kq = null, hd;
            var thamSo = function ($w) {
                var ten = $.trim($w.find(".qt-ten").val()), ns = (gy.NhanSu || []).filter(function (n) { return bo(n.HoTen) === bo(ten); })[0], muc = $.trim($w.find(".qt-muc").val()).replace(/[.\s]/g, "");
                $w.find(".qt-moi").prop("hidden", !ten || !!ns);
                var t = { TuNgay: $w.find(".qt-tu").val(), ChucVuId: $w.find(".qt-cv").val() || null, Bac: $w.find(".qt-bac").val() ? +$w.find(".qt-bac").val() : null,
                          MucDong: muc ? +muc : null, ApLuongCB: $w.find(".qt-ap").prop("checked") ? 1 : 0, LyDo: $.trim($w.find(".qt-ly").val()) || null,
                          LoaiHopDongId: $w.find(".qt-lhd").val() ? +$w.find(".qt-lhd").val() : null, PhongBanId: $w.find(".qt-pb").val() || null };
                if (ns) t.NhanSuId = ns.NhanSuId; else if (ten) t.NhanSuMoi = { HoTen: ten, MaNhanSu: $.trim($w.find(".qt-ma").val()) || null, LoaiNhanVienId: 1 };
                return { t: t, ns: ns, ten: ten };
            };
            var veXem = function ($w, d) {
                var n0 = function (v) { return v == null ? "—" : (+v).toLocaleString("vi-VN", { maximumFractionDigits: 4 }); };
                var $b = $w.find(".qt-bac"), bc = $b.val(); $b.html("<option value=''>tự động (" + (d.Bac || 1) + ")</option>" + Array.apply(null, { length: d.SoBac || 9 }).map(function (_, i) { return "<option value='" + (i + 1) + "'>Bậc " + (i + 1) + "</option>"; }).join("")).val(bc);
                var tr = d.DongTruoc, rs = d.RaSoat || [];
                var x = "<table class='tbl-ad__b'><tbody><tr><th>Vị trí (thang)</th><td>" + E((d.TenVTVL || "") + (d.MaVTVL ? " (" + d.MaVTVL + ")" : "")) + (d.PhienBanTu ? " · phiên bản từ " + ngayVN(d.PhienBanTu) : "") + "</td></tr>" +
                    "<tr><th>Bậc đóng × Lmin</th><td><b>" + d.Bac + "/" + d.SoBac + " × " + n0(d.HeSo) + " × " + n0(d.Lmin) + "</b></td></tr>" +
                    "<tr><th>Mức đóng</th><td><b class='do'>" + n0(d.MucDong) + "</b>" + (Math.abs((+d.MucDong) - (+d.MucThang)) >= 1 ? " (theo thang " + n0(d.MucThang) + ")" : "") + (d.ApLuongCB ? " → Lương CB (E) từ " + ngayVN(d.TuNgay) + (d.LuongCBCu != null ? " (đang " + n0(d.LuongCBCu) + ")" : "") : "") + "</td></tr>" +
                    "<tr><th>Hiệu lực</th><td>" + ngayVN(d.TuNgay) + " → " + (d.DenNgay ? ngayVN(d.DenNgay) : "nay") + (tr ? " · dòng trước (từ " + ngayVN(tr.TuNgay) + ", bậc " + (tr.Bac || "") + ", " + n0(tr.MucDong) + ") kết thúc " + ngayVN(tr.DenNgayMoi) : "") + "</td></tr>" +
                    "<tr><th>Hợp đồng · phòng</th><td>" + E(qtTenLhd(gy, d.LoaiHopDongId) || "—") + " · " + E(d.TenPhongBan || "—") + "</td></tr>" +
                    (d.NhanSuMoi ? "<tr><th>Nhân viên mới</th><td>Tạo hồ sơ «" + E(d.HoTen) + "» (chính thức, vào làm " + ngayVN(d.TuNgay) + ")</td></tr>" : "") +
                    (d.CanhBao ? "<tr><th>⚠ Lưu ý</th><td class='do'>" + E(d.CanhBao) + "</td></tr>" : "") + "</tbody></table>";
                if (rs.length) x += "<h4>Rà soát áp dụng <small>(" + rs.length + " tháng)</small></h4><table class='tbl-ad__b'><thead><tr><th>Tháng</th><th>E đang lưu</th><th>E mới</th><th>Kết quả</th></tr></thead><tbody>" +
                    rs.map(function (r) { return "<tr><td>" + r.Thang + "/" + r.Nam + "</td><td class='n'>" + (r.CoBangLuong ? soDep(r.ELuu) : "—") + "</td><td class='n'>" + soDep(r.EMoi) + "</td><td" + (r.DaChiTra && r.CoBangLuong && Math.abs(so(r.ELuu) - so(r.EMoi)) >= 1 ? " class='do'" : "") + ">" + E(r.TrangThai) + "</td></tr>"; }).join("") + "</tbody></table>";
                $w.find(".qt-xem").html(x);
            };
            var hen = null, xem = function ($w) {
                clearTimeout(hen); hen = setTimeout(function () {
                    var p = thamSo($w); kq = null; if (!p.ten || !p.t.TuNgay || (!p.t.ChucVuId && !p.ns)) return;
                    if (p.ns && !$w.find(".qt-cv").val() && (p.ns.QtChucVuId || p.ns.ChucVuId)) $w.find(".qt-cv").val(p.ns.QtChucVuId || p.ns.ChucVuId);
                    goi("qt-them-goiy", $.extend({ HanhDong: "XEM" }, thamSo($w).t)).then(function (d) { kq = d; veXem($w, d); }, function (m) { $w.find(".qt-xem").html("<p class='do'>" + E(m) + "</p>"); });
                }, 300);
            };
            hd = hopThoai(opt.tieuDe || "Thêm dòng Quá trình thâm niên", h, [["<i class='fas fa-save'></i> Lưu & rà soát áp dụng", function ($w) {
                    if (!kq) { showErrorNotify("Chưa có xem trước hợp lệ — kiểm tra nhân sự / từ ngày / chức vụ."); return false; }
                    var p = thamSo($w), daChi = (kq.RaSoat || []).filter(function (r) { return r.DaChiTra; }).map(function (r) { return r.Thang + "/" + r.Nam; });
                    if (!w.confirm("Thêm dòng quá trình cho " + (kq.HoTen || p.ten) + (kq.NhanSuMoi ? " (NHÂN VIÊN MỚI)" : "") + " từ " + ngayVN(kq.TuNgay) + ": bậc " + kq.Bac + "/" + kq.SoBac + ", mức đóng " + soDep(kq.MucDong) + "?" +
                        (daChi.length ? "\nTháng đã chi trả (" + daChi.join(", ") + "): giữ nguyên số thực chi — chỉ đánh dấu." : "") + "\nLưu lịch sử, phục hồi được.")) return false;
                    goi("qt-them", $.extend({ HanhDong: "GHI" }, p.t)).then(function (r) {
                        if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                        hd.win.close(); QT_GY = null; kho = {}; DUKIEN = {}; if (w.showSuccessNotify) w.showSuccessNotify("Đã thêm dòng quá trình (lưu lịch sử) — đã rà soát áp dụng.");
                        if (r && r.QtId && w.confirm("Đính kèm quyết định / hợp đồng cho dòng vừa thêm?")) qtDinhKem(r.QtId, (r.HoTen || "") + " từ " + ngayVN(r.TuNgay));
                        napQtThem().then(function () { mo(dang); });
                        var c = (r.RaSoat || []).filter(function (z) { return z.CoBangLuong; });
                        if (c.length) hopThoai("Rà soát áp dụng — " + (r.HoTen || ""), "<div class='tbl-ad'><p>Đã lưu dòng quá trình và cập nhật dữ liệu liên quan (hồ sơ nhân sự nếu là dòng hiện hành, Lương CB). Bảng lương các tháng:</p><table class='tbl-ad__b'><thead><tr><th>Tháng</th><th>E (sau xử lý)</th><th>E mới</th><th>Kết quả</th></tr></thead><tbody>" +
                            c.map(function (z) { return "<tr><td>" + z.Thang + "/" + z.Nam + "</td><td class='n'>" + soDep(z.ELuu) + "</td><td class='n'>" + soDep(z.EMoi) + "</td><td>" + E(z.TrangThai) + "</td></tr>"; }).join("") + "</tbody></table></div>", [["Đóng"]], 760);
                    }, function (m) { showErrorNotify(m); });
                    return false;
                }, "is-xanhd"], ["Đóng"]], 920);
            hd.$w.on("input change", "input, select", function (e) { if (!$(e.target).is(".qt-ly")) xem(hd.$w); });
            hd.$w.on("click", "[data-qtdk]", function (e) { e.preventDefault(); qtDinhKem(this.getAttribute("data-qtdk"), this.getAttribute("data-ten")); });
            hd.$w.on("click", "[data-qtph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi lần thêm dòng này? (huỷ dòng / Lương CB / nhân viên mới đã tạo, trả lại dòng trước)")) return;
                goi("qt-them", { HanhDong: "PHUCHOI", LanId: this.getAttribute("data-qtph") }).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                    hd.win.close(); QT_GY = null; kho = {}; DUKIEN = {}; if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi lần thêm dòng."); napQtThem().then(function () { mo(dang); }); }, function (m) { showErrorNotify(m); }); });
            if (opt.cv && ns0) hd.$w.find(".qt-cv").val(opt.cv);
            if (opt.muc) hd.$w.find(".qt-muc").val(opt.muc);
            hd.$w.on("click", "[data-cvmoi], [data-cvsua]", function () { var sua = this.hasAttribute("data-cvsua"), id = hd.$w.find(".qt-cv").val();
                if (sua && !id) return showErrorNotify("Chọn chức danh cần sửa.");
                suaChucDanh(gy, sua ? id : null, function (r) { QT_GY = null; goi("qt-them-goiy", { HanhDong: "GOIY" }).then(function (d2) { QT_GY = gy = d2 || gy; hd.$w.find(".qt-cv").html(qtCvOpt(gy)).val(r.ChucVuId); xem(hd.$w); }); }); });
            if (ns0) xem(hd.$w);
            setTimeout(function () { hd.$w.find(opt.muc ? ".qt-muc" : ns0 ? ".qt-tu" : ".qt-ten").trigger("focus").select(); }, 50);
        }, function (m) { showErrorNotify(m); });
    }
    function moDoiViTri(x) {   // từ sheet Lương chính thức: dòng quá trình mới từ ngày đầu tháng đang xem cho người này
        moThemQT({ NhanSuId: g(x, "NhanSuId"), HoTen: x.HoTen }, { tu: ngayKy(), tieuDe: "Đổi vị trí việc làm / chức vụ — " + x.HoTen + " (ghi Quá trình thâm niên)" });
    }
    function qtCvOpt(gy) {   // chức vụ nhóm theo vị trí việc làm (thang) — chức danh áp dụng
        var nhom = {}, thu = [];
        (gy.ChucVu || []).forEach(function (c) { var k2 = c.VTVLId ? (c.MaVTVL || "") + " · " + (c.TenVTVL || "") : "⚠ Chưa gắn thang (không chọn được)"; if (!nhom[k2]) { nhom[k2] = []; thu.push(k2); } nhom[k2].push(c); });
        return "<option value=''>— chọn chức vụ —</option>" + thu.map(function (k2) { return "<optgroup label='" + E(k2) + "'>" + nhom[k2].map(function (c) { return "<option value='" + E(c.ChucVuId) + "'" + (c.VTVLId ? "" : " disabled") + ">" + E(c.TenChucVu) + "</option>"; }).join("") + "</optgroup>"; }).join("");
    }
    function suaChucDanh(gy, cvId, xong) {   // thêm / sửa chức danh (DM_CHUCVU) gắn vị trí thang — tbl-dn CV, lưu lịch sử, phục hồi ở «Lịch sử định nghĩa»
        goi("tbl-dn-goiy", { HanhDong: "GOIY", TuNgay: ngayKy() }).then(function (d) {
            var cv = cvId ? (gy.ChucVu || []).filter(function (c) { return String(c.ChucVuId).toLowerCase() === String(cvId).toLowerCase(); })[0] : null;
            var h = "<div class='tbl-ad'><div class='tbl-ad__dk'><label class='rong'>Tên chức danh<input class='cd-ten' type='text' autocomplete='off' value='" + E(cv ? cv.TenChucVu : "") + "'></label>" +
                "<label class='rong'>Thuộc vị trí việc làm (thang)<select class='cd-vt'>" + ((d && d.VTVL) || []).map(function (v) { return "<option value='" + E(v.VTVLId) + "'" + (cv && String(cv.VTVLId).toLowerCase() === String(v.VTVLId).toLowerCase() ? " selected" : "") + ">" + E(v.MaVTVL + " · " + v.TenVTVL) + "</option>"; }).join("") + "</select></label>" +
                "<label class='rong'>Lý do<input class='cd-ly' type='text' autocomplete='off'></label></div><p class='ghichu'>Lưu lịch sử — phục hồi ở «Lịch sử định nghĩa» (sheet Thang bảng lương).</p></div>";
            hopThoai(cv ? "Sửa chức danh — " + cv.TenChucVu : "Thêm chức danh", h, [["<i class='fas fa-save'></i> Lưu", function ($w) {
                var p = { HanhDong: "CV", ChucVuId: cv ? cv.ChucVuId : null, TenChucVu: $.trim($w.find(".cd-ten").val()), VTVLId: $w.find(".cd-vt").val(), LyDo: $.trim($w.find(".cd-ly").val()) || null };
                if (!p.TenChucVu) { showErrorNotify("Nhập tên chức danh."); return false; }
                goi("tbl-dn", p).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify(cv ? "Đã sửa chức danh (có lịch sử)." : "Đã thêm chức danh (có lịch sử)."); kho = {}; if (xong) xong(r); }, function (m) { showErrorNotify(m); });
            }, "is-xanhd"], ["Đóng"]], 620);
        }, function (m) { showErrorNotify(m); });
    }
    $("#slThan").on("click", "[data-tblthem]", function (e) { e.stopPropagation(); moDinhNghia(null); });
    $("#slThan").on("click", "[data-qtthem]", function (e) { e.stopPropagation(); moThemQT(null); })
        .on("click", "[data-qtplus]", function (e) { e.stopPropagation(); var x = ve && ve.dong[+this.getAttribute("data-qtplus")]; if (x) moThemQT(x); });
    /* [02/12] TÀI KHOẢN NGÂN HÀNG nhận lương — sửa trên sheet / phiếu lương → ghi thẳng ThongTinNhanSu, lưu lịch sử (HR_NHANSU_DONGBO_LOG),
       phục hồi từng lần hoặc về BẢN GỐC. Cầu nối ns-taikhoan-ds (đọc) / ns-taikhoan (ghi). */
    var TK = { id: {}, ma: {}, ten: {}, nh: [], da: false };
    function nsIdCua(x) { return String(g(x, "NhanSuId") || (x._ctv && g(x._ctv, "NhanSuId")) || "").toLowerCase(); }
    function tkCua(x) { var i = nsIdCua(x); return (i && TK.id[i]) || (x.MaNhanSu && TK.ma[String(x.MaNhanSu).toLowerCase()]) || TK.ten[bo(x.HoTen || "")] || null; }
    function tkChu(x) { var t = tkCua(x) || x; return [t.NganHang, t.SoTaiKhoan].filter(Boolean).join(" · "); }
    function napTK() {
        return goi("ns-taikhoan-ds", { HanhDong: "DS" }).then(function (d) {
            TK = { id: {}, ma: {}, ten: {}, nh: (d && d.NganHang) || [], da: true };
            ((d && d.NhanSu) || []).forEach(function (n) { TK.id[String(n.NhanSuId).toLowerCase()] = n; if (n.MaNhanSu) TK.ma[String(n.MaNhanSu).toLowerCase()] = n; TK.ten[bo(n.HoTen || "")] = n; });
            if (ve && ve.s.k === "phieu") giuCuon(function () { mo("phieu"); });
        });
    }
    function moTaiKhoan(x, sau) {
        var t = tkCua(x) || {}, id = t.NhanSuId || nsIdCua(x); if (!id) return showErrorNotify("Không xác định được nhân sự của dòng này.");
        goi("ns-taikhoan-ds", { HanhDong: "LS", NhanSuId: id }).then(function (d) {
            d = d || {}; var tr = { SoTaiKhoan: "Số tài khoản", NganHang: "Ngân hàng", ChiNhanh: "Chi nhánh", ChuTaiKhoan: "Chủ tài khoản" };
            var h = "<div class='tbl-ad'><p>Nhân sự <b>" + E(d.HoTen || x.HoTen) + "</b>" + (d.MaNhanSu ? " · " + E(d.MaNhanSu) : "") + ". Lưu là ghi thẳng vào <b>hồ sơ nhân sự</b> (ThongTinNhanSu) — dùng cho phiếu lương và lô chuyển khoản; số tiền lương không đổi.</p>" +
                "<div class='tbl-ad__dk'><label>Số tài khoản<input class='tk-stk' type='text' inputmode='numeric' autocomplete='off' value='" + E(d.SoTaiKhoan || "") + "'></label>" +
                "<label>Ngân hàng<input class='tk-nh' type='text' list='tkDsNh' autocomplete='off' value='" + E(d.NganHang || "") + "'></label>" +
                "<label>Chi nhánh<input class='tk-cn' type='text' autocomplete='off' value='" + E(d.ChiNhanh || "") + "'></label>" +
                "<label>Chủ tài khoản<input class='tk-chu' type='text' autocomplete='off' value='" + E(d.ChuTaiKhoan || "") + "' placeholder='" + E(String(d.HoTen || x.HoTen || "").toUpperCase()) + "'></label>" +
                "<label class='rong'>Lý do sửa<input class='tk-ly' type='text' autocomplete='off' placeholder='vd: đổi ngân hàng nhận lương'></label></div>" +
                "<datalist id='tkDsNh'>" + TK.nh.map(function (b) { return "<option value='" + E(b.TenVietTat || b.TenGoi) + "'>" + E(b.TenGoi || "") + "</option>"; }).join("") + "</datalist>";
            var ls = d.LichSu || [];
            h += "<h4>Lịch sử sửa <small>(" + ls.length + ")</small></h4>" + (ls.length ? "<table class='tbl-ad__b'><thead><tr><th>Lúc</th><th>Người</th><th>Trường</th><th>Cũ</th><th>Mới</th><th>Nguồn</th><th></th></tr></thead><tbody>" +
                ls.map(function (l) { return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + E(tr[l.Truong] || l.Truong) + "</td><td>" + E(l.GiaTriCu || "—") + "</td><td>" + E(l.GiaTriMoi || "—") + "</td><td>" + E(l.Nguon || "") + "</td><td>" +
                    (l.DaPhucHoi ? "<i>đã phục hồi</i>" : "<a href='#' data-tkph='" + E(l.Id) + "'>↺ Phục hồi</a>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='ghichu'>Chưa sửa lần nào — đang là bản gốc.</p>") + "</div>";
            var xong = function (r, msg) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify(msg); napTK().then(function () { if (sau) sau(); }); };
            var nut = [["<i class='fas fa-save'></i> Lưu vào hồ sơ", function ($w) {
                    var v = { SoTaiKhoan: $.trim($w.find(".tk-stk").val()), NganHang: $.trim($w.find(".tk-nh").val()), ChiNhanh: $.trim($w.find(".tk-cn").val()), ChuTaiKhoan: $.trim($w.find(".tk-chu").val()), LyDo: $.trim($w.find(".tk-ly").val()) };
                    if (v.SoTaiKhoan && !/^[0-9A-Za-z .-]{5,40}$/.test(v.SoTaiKhoan)) { showErrorNotify("Số tài khoản chỉ gồm chữ số / chữ cái."); return false; }
                    if (v.SoTaiKhoan && !v.NganHang) { showErrorNotify("Nhập ngân hàng cho số tài khoản."); return false; }
                    if (!w.confirm("Lưu tài khoản nhận lương của " + (d.HoTen || x.HoTen) + " vào hồ sơ nhân sự?\n" + [v.NganHang, v.SoTaiKhoan].filter(Boolean).join(" · ") + "\n(Lưu lịch sử, phục hồi được bản gốc.)")) return false;
                    goi("ns-taikhoan", $.extend({ HanhDong: "GHI", NhanSuId: id }, v)).then(function (r) { xong(r, "Đã lưu tài khoản vào hồ sơ nhân sự (có lịch sử)."); }, function (m) { showErrorNotify(m); });
                }, "is-xanhd"]];
            if (ls.length) nut.push(["↺ Phục hồi bản gốc", function () {
                if (!w.confirm("Phục hồi tài khoản của " + (d.HoTen || x.HoTen) + " về BẢN GỐC (trước lần sửa đầu tiên)?")) return false;
                goi("ns-taikhoan", { HanhDong: "PHUCHOI", NhanSuId: id, VeGoc: 1 }).then(function (r) { xong(r, "Đã phục hồi tài khoản bản gốc."); }, function (m) { showErrorNotify(m); });
            }, "is-cam"]);
            nut.push(["Đóng"]);
            var hd = hopThoai("Tài khoản ngân hàng nhận lương — " + (d.HoTen || x.HoTen), h, nut, 860);
            hd.$w.on("click", "[data-tkph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi lần sửa này (trả về giá trị cũ)?")) return;
                goi("ns-taikhoan", { HanhDong: "PHUCHOI", LogId: this.getAttribute("data-tkph") }).then(function (r) { hd.win.close(); xong(r, "Đã phục hồi lần sửa tài khoản."); }, function (m) { showErrorNotify(m); }); });
            setTimeout(function () { hd.$w.find(".tk-stk").trigger("focus"); }, 50);
        }, function (m) { showErrorNotify(m); });
    }
    /* xuất phiếu ra Excel đúng bố cục (5 cột, có gộp ô) */
    function phieuExcel(x) { var p = phieuDuLieu(x), rows = phieuRows(x);
        var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "PHIEU-IN", columns: [{ width: 44 }, { width: 230 }, { width: 170 }, { width: 120 }, { width: 130 }], rows: rows }] });
        kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "Phieu luong " + x.HoTen + " T" + ("0" + p.k.thang).slice(-2) + "." + p.k.nam + ".xlsx" });
    }
    function phieuRows(x) {   // [02/12] các dòng phiếu lương 1 người (dùng cho phiếu lẻ và sheet PHIEU-IN của file lương tháng)
        var p = phieuDuLieu(x), rows = [], so0 = function (v) { return Math.round(so(v)) || 0; }, o = function (v, opt) { return $.extend({ value: v, borderTop: { size: 1 }, borderBottom: { size: 1 }, borderLeft: { size: 1 }, borderRight: { size: 1 } }, opt || {}); };
        var nf = { format: "#,##0", textAlign: "right" };
        rows.push({ cells: [{ value: p.cty, bold: true, colSpan: 5 }] }); if (p.diaChi) rows.push({ cells: [{ value: "Đ/c: " + p.diaChi, fontSize: 9, colSpan: 5 }] });
        rows.push({ cells: [{ value: "PHIẾU LƯƠNG", bold: true, fontSize: 16, colSpan: 5, textAlign: "center" }] });
        rows.push({ cells: [{ value: "Tháng: " + ("0" + p.k.thang).slice(-2) + "/" + p.k.nam, bold: true, colSpan: 5, textAlign: "center" }] });
        var r5 = function (a, b, c, d2, e2, st) { rows.push({ cells: [o(a, { bold: true, textAlign: "center" }), o(b, st && st.b), o(c, st && st.c), o(d2, st && st.d), o(e2, $.extend({}, typeof e2 === "number" ? nf : {}, st && st.e))] }); };
        r5(p.ma, "Họ và tên:", x.HoTen, "Tổng số NLV:", p.nlvC, { b: { bold: true }, d: { bold: true }, e: { bold: true } });
        r5("", "Vị trí việc làm:", x.ChucVu || "", "Số NLV:", p.nlv, { b: { bold: true }, d: { bold: true }, e: { bold: true } });
        r5("I", p.ctv ? "Tiền công khoán:" : "Lương căn bản:", "", "", "", { b: { bold: true } });
        r5("", "Bậc lương", p.bac, "Hệ số lương", p.hs);
        r5("", "Mức lương tối thiểu vùng:", so0(p.L), p.ctv ? "Mức khoán:" : "Lương cơ bản:", so0(p.E0), { c: nf, e: { bold: true } });
        if (!p.ctv) { r5("", "- % Bảo hiểm NLĐ đóng:", "10,5%", "", so0(p.bh)); r5("", "% Bảo hiểm công ty đóng:", "21,5%", "", so0(p.E0 * .215)); r5("", "Tổng chi phí Bảo hiểm:", "32%", "", so0(p.E0 * .32), { b: { bold: true }, c: { bold: true }, e: { bold: true } }); }
        r5("II", "Phụ cấp", "", "", so0(p.tongPc), { b: { bold: true }, e: { bold: true } });
        p.pc.forEach(function (z) { r5("", z[0], "", "", so0(z[1])); });
        if (!p.ctv) r5("", p.soGio + " giờ làm thêm", "", "", so0(p.ot));
        r5("III", "Tổng chi phí giảm trừ", "", "", so0(p.tongGiam), { b: { bold: true }, e: { bold: true, color: "#C0392B" } });
        p.giam.forEach(function (z) { r5("", z[0], "", "", so0(z[1]), { e: { color: "#C0392B" } }); });
        r5("IV", "Tổng cộng và truy lãnh:", "", "", so0(x.ThucLanh), { b: { bold: true, color: "#1B7A3A" }, e: { bold: true, color: "#1B7A3A" } });
        r5("", "(Cá nhân tự quyết toán thuế TNCN)", "", "", "", { b: { italic: true } });
        return rows;
    }
    /* [02/12] GỬI PHIẾU LƯƠNG đến từng người — chỉ khi tháng ĐÃ CHỐT (đã chi trả); gửi đúng tài khoản gắn hồ sơ (TAIKHOAN.NhanSuId), bản chụp phiếu lúc gửi;
       người nhận xem ở trang chủ tab «Lương của tôi», thông báo hiện tới khi họ bấm Ẩn. Gửi lại = lần gửi +1. */
    var PL_CHO = false, PL_TU = false;
    function plDuocGui() { var z = kyHienTai(); return (z && +z.TrangThai === 1) || !!(LD.d && LD.d.DaDuyet && LD.key === ky().nam + "-" + ky().thang); }
    $(document).on("click", "[data-plgui]", function () { if (!ve || ve.s.k !== "phieu") { PL_CHO = true; return mo("phieu"); } moGuiPhieu(); });
    function moGuiPhieu(tuDong) {
        var k = ky(); if (!plDuocGui()) return tuDong ? null : showErrorNotify("Tháng " + k.thang + "/" + k.nam + " chưa duyệt / chi trả lương — chưa gửi được phiếu.");
        var ds = ((ve && ve.dong) || []).filter(function (x) { return x.HoTen && !x._nhom; });
        goi("pl-ds", { HanhDong: "DS" }).then(function (d) {
            var tk = {}, da = {}, css = "<style>" + $("#slPhieuCss").text() + "</style>";
            var guiDs = function (chon) { return goi("pl", { HanhDong: "GUI", Dong: chon.map(function (x) { return { NhanSuId: g(x, "NhanSuId") || x.NhanSuId, HoTen: x.HoTen, ThucLanh: Math.round(so(x.ThucLanh)), Html: css + phieuHtml(x), DuLieu: { Loai: x._loai, ThucLanh: Math.round(so(x.ThucLanh)) } }; }) }); };
            (d.TaiKhoan || []).forEach(function (t) { var id = String(t.NhanSuId).toLowerCase(); if (!tk[id]) tk[id] = t.UserName; });
            (d.Dong || []).forEach(function (t) { da[String(t.NhanSuId).toLowerCase()] = t; });
            var id = function (x) { return String(g(x, "NhanSuId") || x.NhanSuId || "").toLowerCase(); }, coTk = ds.filter(function (x) { return tk[id(x)]; }).length;
            if (tuDong) {   // [02/12] TỰ ĐỘNG khi vừa duyệt / xác nhận chi trả: gửi cho mọi người có tài khoản và chưa nhận phiếu tháng này
                var moi = ds.filter(function (x) { return tk[id(x)] && !da[id(x)]; }); if (!moi.length) return;
                return guiDs(moi).then(function (r) { if (r && r.DemoKhongGhi) return; if (w.showSuccessNotify) w.showSuccessNotify("Đã tự gửi phiếu lương tháng " + k.thang + "/" + k.nam + " cho " + (r.SoGui || 0) + " người" + (ds.length - coTk ? " · " + (ds.length - coTk) + " người chưa có tài khoản" : "") + "."); }, function (m) { showErrorNotify("Tự gửi phiếu lương: " + m); });
            }
            var h = "<div class='tbl-ad'><p>Tháng <b>" + k.thang + "/" + k.nam + "</b> đã duyệt / chi trả (phiếu tự gửi lúc duyệt và lúc xác nhận chi trả). Mỗi người chỉ nhận phiếu của mình qua tài khoản gắn hồ sơ; xem ở trang chủ «Lương của tôi». " + coTk + "/" + ds.length + " người có tài khoản.</p>" +
                "<table class='tbl-ad__b'><thead><tr><th><input type='checkbox' class='pl-tatca' checked aria-label='Chọn tất cả'></th><th>Họ và tên</th><th>Loại</th><th>Tài khoản</th><th>Thực lĩnh</th><th>Trạng thái</th></tr></thead><tbody>" +
                ds.map(function (x, i) { var u = tk[id(x)], t = da[id(x)];
                    return "<tr><td>" + (u ? "<input type='checkbox' class='pl-ch' data-i='" + i + "'" + (t ? "" : " checked") + " aria-label='Gửi " + E(x.HoTen) + "'>" : "") + "</td><td>" + E(x.HoTen) + "</td><td>" + E(x._loai || "") + "</td><td>" + (u ? E(u) : "<span class='do'>chưa có tài khoản</span>") + "</td><td class='n'>" + n0(x.ThucLanh) + "</td><td>" +
                        (t ? "Đã gửi" + (t.LanGui > 1 ? " lần " + t.LanGui : "") + " " + E(t.NgayGui || "") + (t.DaXem ? " · đã xem" + (t.NgayXem ? " " + E(t.NgayXem) : "") : " · chưa xem") + (t.DaAn ? " · đã ẩn thông báo" : "") : "<span class='mo'>chưa gửi</span>") + "</td></tr>"; }).join("") + "</tbody></table>" +
                "<p class='ghichu'>Người đã gửi mặc định không chọn — đánh dấu để gửi lại (cập nhật bản phiếu mới, hiện lại thông báo).</p></div>";
            var hd = hopThoai("Gửi phiếu lương tháng " + k.thang + "/" + k.nam, h, [["<i class='fas fa-paper-plane'></i> Gửi", function ($w) {
                var chon = $w.find(".pl-ch:checked").map(function () { return ds[+this.getAttribute("data-i")]; }).get(); if (!chon.length) { showErrorNotify("Chưa chọn người nhận."); return false; }
                if (!w.confirm("Gửi phiếu lương tháng " + k.thang + "/" + k.nam + " cho " + chon.length + " người?")) return false;
                guiDs(chon)
                  .then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                      if (w.showSuccessNotify) w.showSuccessNotify("Đã gửi phiếu lương cho " + (r.SoGui || 0) + " người." + ((r.KhongTaiKhoan || []).length ? " Không có tài khoản: " + r.KhongTaiKhoan.map(function (q) { return q.HoTen; }).join(", ") : "")); }, function (m) { showErrorNotify(m); });
            }, "is-xanhd"], ["Đóng"]], 860);
            hd.$w.on("change", ".pl-tatca", function () { hd.$w.find(".pl-ch").prop("checked", this.checked); });
        }, function (m) { showErrorNotify(m); });
    }
    function moPhieu(x) {
        var ds = (ve && ve.s.k === "phieu" ? ve.dong : [x]).filter(function (z) { return z.HoTen; }), idx = Math.max(0, ds.indexOf(x)), k = ky();
        var thanh = "<div class='pl-thanh'><div class='pl-thanh__td'><i class='fas fa-file-excel' aria-hidden='true'></i> IN PHIẾU LƯƠNG NHÂN SỰ (MẪU EXCEL PHIẾU-IN)</div>" +
            "<label>Chọn nhân sự<select class='pl-chon'>" + ds.map(function (z, i) { return "<option value='" + i + "'" + (i === idx ? " selected" : "") + ">" + E(z.HoTen) + (z._loai && z._loai !== "NV" ? " (" + E(z._loai) + ")" : "") + "</option>"; }).join("") + "</select></label>" +
            "<label>Tháng / Năm<input type='text' readonly value='" + ("0" + k.thang).slice(-2) + "/" + k.nam + "' title='Đổi tháng ở thanh lọc Sổ lương'></label>" +
            "<span class='pl-thanh__nut'><button type='button' class='sl-nut is-xanhd' data-xem><i class='fas fa-sync-alt' aria-hidden='true'></i> Xem phiếu</button><button type='button' class='sl-nut is-xanhd' data-xls><i class='fas fa-file-excel' aria-hidden='true'></i> Xuất Excel</button><button type='button' class='sl-nut' data-in><i class='fas fa-print' aria-hidden='true'></i> In</button><button type='button' class='sl-nut' data-huy>Đóng</button></span></div>";
        var $w = $("<div class='pl-khung'>").html(thanh + "<div class='pl-than'>" + phieuHtml(ds[idx]) + "</div>").appendTo("body");
        var win = $w.kendoWindow({ title: "Phiếu lương", modal: true, width: Math.min(900, Math.max(320, (w.innerWidth || 1000) - 24)), maxHeight: "92vh", scrollable: true, actions: ["Close"], close: function () { setTimeout(function () { win.destroy(); }, 50); } }).data("kendoWindow");
        $w.css({ maxHeight: Math.max(260, (w.innerHeight || 800) * 0.92 - 70) + "px", overflowY: "auto", overflowX: "auto" });   // [01/12] phiếu dài cuộn được
        win.center().open();
        var hien = function () { idx = +$w.find(".pl-chon").val(); $w.find(".pl-than").html(phieuHtml(ds[idx])); };
        $w.on("change", ".pl-chon", hien).on("click", "[data-xem]", hien).on("click", "[data-huy]", function () { win.close(); })
          .on("click", "[data-tksua]", function () { moTaiKhoan(ds[idx], function () { $w.find(".pl-than").html(phieuHtml(ds[idx])); }); })
          .on("click", "[data-xls]", function () { phieuExcel(ds[idx]); })
          .on("click", "[data-in]", function () {
            var pw = w.open("", "_blank", "width=820,height=1000"); if (!pw) return showErrorNotify("Trình duyệt chặn cửa sổ in.");
            pw.document.write("<html><head><meta charset='utf-8'><title>Phiếu lương " + E(ds[idx].HoTen) + "</title><style>" + $("#slPhieuCss").text() + "</style></head><body>" + phieuHtml(ds[idx]) + "</body></html>");
            pw.document.close(); pw.focus(); setTimeout(function () { pw.print(); }, 300);
        });
    }
    function locDong(l) { if (!loc) return l; var q = loc.toLowerCase(); return l.filter(function (x) { return sbCo([x.HoTen, x.MaNhanSu, maNS(x), x.PhongBan, x.TenPhongBan, x.ChucVu, x.nd].join(" "), q); }); }
    function mo(k) {
        var s = SHEET.filter(function (x) { return x.k === k; })[0] || SHEET[0]; dang = s.k;
        try { localStorage.setItem("soLuong:sheet", dang); } catch (e) { }
        history.replaceState(null, "", location.pathname + "?sbph=" + encodeURIComponent($r.attr("data-sbph") || "ketoan") + "&sheet=" + dang);
        var nhomTruoc = "";
        $("#slTabs").html(SHEET.map(function (x) {
            return "<button type='button' class='sl-tab" + (x.k === dang ? " is-on" : "") + "' role='tab' aria-selected='" + (x.k === dang) + "' data-sheet='" + x.k + "'>" + E(x.ten) + "</button>";
        }).join(""));
        napKyChiTra();
        $("#slNhapQT").prop("hidden", !s.nhapQT); $("#slResetMD").prop("hidden", !(s.k === "ns3341" || s.k === "ctv") || daChiKhoa()); $("#slKiemTra").prop("hidden", s.k !== "ns3341"); $("#slKiemBT").prop("hidden", s.k !== "ns3341"); demBT(); $("#slChiSai").prop("hidden", s.k !== "ns3341"); demCS(); $("#slTruyThu").prop("hidden", s.k !== "ns3341"); $("#slRaSoat").prop("hidden", s.k !== "ns3341"); danhDauThang(); $("#slNguonEBox").prop("hidden", s.k !== "ns3341"); $("#slNguonE").val(NGUON_E); $("#slTenSheet").text(s.ten); $("#slMoTa").text(s.tieuDe(("0" + ky().thang).slice(-2) + "/" + ky().nam, ky()));
        var tab = $("#slTabs [data-sheet='" + s.k + "']")[0]; if (tab && tab.scrollIntoView) tab.scrollIntoView({ block: "nearest", inline: "nearest" });
        var $o = $("#slThan").html("<div class='sl-cho'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang truy vấn dữ liệu lương tháng " + ky().thang + "/" + ky().nam + "…</div>");
        damBaoThang().always(function () { if (dang !== s.k) return;
        $.when.apply($, s.nguon.map(nguon).concat([taiDc()])).done(function () {
            if (dang !== s.k) return; var a = arguments, d = {}; s.nguon.forEach(function (m, i) { d[m] = (s.nguon.length > 1 ? a[i] : a[0]) || []; if (THEO_NGUOI.indexOf(m) >= 0) d[m] = locLam(d[m]); });
            var goc = s.dong(d);
            // [01/12] sheet tổng hợp số ngay trong dong (theo phòng, tổng CP, phiếu): tính thêm bản «như chưa sửa ô nào» → _base để tô đỏ ô đã tự tính lại
            if (s.tinhGoc && Object.keys(dc).length) { BO_DC = true; var g0 = []; try { g0 = s.dong(d); } finally { BO_DC = false; } goc.forEach(function (x, ii) { if (x && g0[ii]) x._base = g0[ii]; }); }
            if (s.cauTruc) { var ct = s.cauTruc(goc); s.dau = ct.dau; s.cot = ct.cot; }
            var dong = s.cauTruc ? goc : locDong(goc); s._tat = dong; if (s.locNhanh) dong = dong.filter(function (x) { return x._nhom || s.locNhanh(x); }); du[s.k] = dong;   // [02/12] lọc nhanh riêng sheet (không đổi dữ liệu liên kết)
            ve = s.phieu ? null : { s: s, dong: dong, dRaw: d };
            $o.toggleClass("co-truoc-khung", !!s.truoc).html((s.truoc ? truocBoc(s.truoc(dong)) : "") + "<div class='sx-cuon" + (s.truoc ? " co-truoc" : "") + "'>" + veBang(s, dong) + "</div>");
            $o.find("td.sx-c").each(function () { if (this.scrollWidth > this.clientWidth) this.title = this.textContent; });   // ô bị cắt "…" → rê chuột xem đủ
            capNhatNutKiemTra(); veNutChiTra(); nutNguonDoi(); nutLuuCN(); tomTatLoc(); veThe44();
            if (LUU_CHO && s.k === "ns3341") { LUU_CHO = false; setTimeout(moLuuCN, 50); }
            if (RS_CHO && s.k === "ns3341") { RS_CHO = false; setTimeout(resetMacDinh, 50); }
            if (KIEM_SAU && s.k === "ns3341") { var ksI = KIEM_SAU; KIEM_SAU = null; setTimeout(function () { baoCaoSauImport(ksI); }, 1500); }   // chờ so sánh tháng trước vẽ xong
            if (PL_CHO && s.k === "phieu") { PL_CHO = false; var tu = PL_TU; PL_TU = false; setTimeout(function () { moGuiPhieu(tu); }, 50); }
            if (DUKIEN[ky().nam + "-" + ky().thang] && !/DỰ KIẾN/.test($("#slMoTa").text())) $("#slMoTa").text($("#slMoTa").text() + " · DỰ KIẾN (chưa lưu)");
            datLaiChon(); if (!s.phieu) setTimeout(function () { soSanhThangTruoc(s, dong); }, 300);
        }).fail(function (m) { if (dang === s.k) $o.html("<p class='sx-trong p-3 text-danger'>" + E(typeof m === "string" ? m : "Không đọc được dữ liệu.") + "</p>"); });
        });
    }
    /* [01/12] Chọn tháng nào (kể cả sang năm khác) → tháng chưa có bảng lương thì tự PHÁT SINH dữ liệu lương tháng đó
       (gọi Tính lương: vết hồ sơ → lương khoán / chỉnh lý → công thức → bảng lương), mỗi tháng một lần trong phiên. */
    var daPhatSinh = {};
    function damBaoThang() {
        var k = ky(), khoa = k.nam + "-" + k.thang;
        if (daPhatSinh[khoa]) return $.Deferred().resolve().promise();
        return nguon("bl").then(function (ds) {
            daPhatSinh[khoa] = 1; return;   // [01/12] không tự phát sinh khi chỉ chọn tháng — tháng chưa lưu hiện bảng lương DỰ KIẾN; bấm «Lưu bảng lương tháng» để phát sinh
            if (ds && ds.length) return;
            $("#slThan").html("<div class='sl-cho'><i class='fas fa-calculator' aria-hidden='true'></i>Tháng " + k.thang + "/" + k.nam + " chưa có bảng lương — đang phát sinh theo công thức…</div>");
            return $.ajax({ url: "/Luong/CalculateAll", type: "POST", dataType: "json", global: false, data: { Nam: k.nam, Thang: k.thang } })
                .then(function (r) { kho = {}; dcKy = null; if (r && r.IsSuccess === false) showErrorNotify(r.Message || "Chưa phát sinh được lương tháng " + k.thang + "/" + k.nam + "."); }, function () { kho = {}; });
        }, function () { return $.Deferred().resolve(); });
    }
    // ---------- Xuất Excel: TẤT CẢ sheet của tháng vào một tệp .xlsx (Kendo ooxml) ----------
    // [02/12] ô chữ khi xuất Excel: bỏ HTML / icon / emoji / ký hiệu đánh dấu (ⓘ ⚠ 🆕 ✎ ↺ ▲ ▼ …) — chỉ giữ chữ (vd Họ và tên)
    function chuXuat(v) {
        if (v == null) return ""; var t = String(v); if (/[<&]/.test(t)) t = $("<div>").html(t).text();
        return t.replace(/[\u{1F000}-\u{1FAFF}\u{2190}-\u{21FF}\u{2300}-\u{23FF}\u{2460}-\u{24FF}\u{25A0}-\u{27BF}\u{2900}-\u{297F}\u{2B00}-\u{2BFF}\uFE0F\u200D\uFF0B]/gu, "").replace(/\s{2,}/g, " ").trim();
    }
    function xuatExcel() {
        if (!w.kendo || !kendo.ooxml) return showErrorNotify("Chưa tải được bộ xuất Excel.");
        var k = ky(), t = ("0" + k.thang).slice(-2) + "/" + k.nam, ds = SHEET.filter(function (s) { return !s.phieu; });
        // [02/12] theo MẪU file lương các tháng (Lương HNV T9/T10.2026): thứ tự sheet lương + tên «NS 3341_T{tháng}», «CTV {tháng}.{yy}»; sheet hệ thống xếp sau
        // chỉ các sheet có trong file lương các tháng (không xuất sheet quản trị: thang, quá trình, nhật ký, thời vụ…)
        var THU_TU_MAU = ["ns3341", "bhxh", "ctv", "themgio", "phong", "tongcp", "giocong", "ot", "phieu"];
        ds = THU_TU_MAU.map(function (kk) { return SHEET_K[kk]; }).filter(Boolean);
        var tenMau = function (s) { return s.k === "ns3341" ? "NS 3341_T" + k.thang : s.k === "ctv" ? "CTV " + k.thang + "." + String(k.nam).slice(-2) : (s.ma || s.ten); };
        var giuLoc = { tv: $.extend({}, TVL), bd: $.extend({}, BDL), ns: $.extend({}, NSLL) };   // xuất ĐỦ dữ liệu, không theo bộ lọc nhanh đang chọn
        TVL.loc = "tatca"; TVL.da = ""; BDL.khoi = BDL.nhom = BDL.loc = BDL.tim = BDL.nguoi = ""; NSLL.loc = NSLL.vt = "";
        var traLoc = function () { $.extend(TVL, giuLoc.tv); $.extend(BDL, giuLoc.bd); $.extend(NSLL, giuLoc.ns); };
        var needed = {}; ds.forEach(function (s) { s.nguon.forEach(function (m) { needed[m] = 1; }); });
        var ma = Object.keys(needed);
        $.when.apply($, ma.map(nguon).concat([taiDc()])).done(function () {
            var a = arguments, all = {}; ma.forEach(function (m, i) { all[m] = (ma.length > 1 ? a[i] : a[0]) || []; if (THEO_NGUOI.indexOf(m) >= 0) all[m] = locLam(all[m]); });
            var sheets = ds.map(function (s) {
                var d = {}; s.nguon.forEach(function (m) { d[m] = all[m]; }); var dong = s.dong(d), rows = [];
                if (s.cauTruc) { var ct = s.cauTruc(dong); s.dau = ct.dau; s.cot = ct.cot; }
                if (!s.khongTieuDe) rows.push({ cells: [{ value: cty(), bold: true }] }, { cells: [{ value: s.tieuDe(t, k), bold: true, fontSize: 14 }] });
                if (!s.khongTieuDe && s.mauDau) s.mauDau(dong, k).forEach(function (m) { rows.push({ cells: [{ value: chuXuat(m[0]), bold: m[1] === "sx-muc" }] }); });
                else if (!s.khongTieuDe) rows.push({ cells: [{ value: "Đơn vị: đồng", italic: true }] });
                s.dau.forEach(function (hang) { rows.push({ cells: hang.map(function (o) { return { value: o[0], bold: true, background: "#e2efda", colSpan: o[1] || 1, rowSpan: o[2] || 1, textAlign: "center", verticalAlign: "center", wrap: true }; }) }); });
                dong.forEach(function (x, i) { rows.push({ cells: s.cot.map(function (c, j) { var v = giaTriDc(s, c, j, x, i, dong), vang = undefined; return c.k === "chu" ? { value: chuXuat(v), background: vang } : { value: so(v), background: vang, format: c.k === "pt" ? "0.0%" : c.k === "n1" ? "#,##0.##" : c.k === "hs" ? (so(v) < 100 ? "0.0000" : "#,##0") : "#,##0" }; }) }); });
                if (s.cot.some(function (c) { return c.tong; })) rows.push({ cells: s.cot.map(function (c, j) { if (j === 1) return { value: "TỔNG CỘNG", bold: true }; if (!c.tong) return {}; return { value: dong.reduce(function (a2, x, i) { return c.tong === 2 && !x._nhom ? a2 : a2 + so(giaTriDc(s, c, j, x, i, dong)); }, 0), format: "#,##0", bold: true }; }) });
                // [02/12] file tải về KHÔNG kèm ghi chú / chú thích chân sheet (giống file lương các tháng)
                // [02/12] PHIEU-IN theo MẪU: phiếu lương từng người (biểu mẫu 5 cột) xếp nối tiếp, cách 2 dòng
                if (s.k === "phieu") { rows = []; dong.forEach(function (x) { if (x._nhom || !x.HoTen) return; try { rows = rows.concat(phieuRows(x)); rows.push({ cells: [] }, { cells: [] }); } catch (e) { } });
                    return { title: tenMau(s), columns: [{ width: 44 }, { width: 230 }, { width: 170 }, { width: 120 }, { width: 130 }], rows: rows.map(function (r0) { (r0.cells || []).forEach(function (c0) { c0.fontFamily = "Times New Roman"; c0.fontSize = c0.fontSize || 12; }); return r0; }) }; }
                // [02/12] TONG CP theo MẪU: khối hạch toán BH (lương đóng BH × tỷ lệ, NLĐ / công ty) + phân bổ theo phòng (nhóm chi phí) + bút toán Nợ/Có
                if (s.k === "tongcp") {
                    var dB = {}; SHEET_K.bhxh.nguon.forEach(function (m) { dB[m] = all[m]; }); var dsB = SHEET_K.bhxh.dong(dB).filter(function (x) { return !x._nhom; }), t0 = tl();
                    var luongBH = dsB.reduce(function (a2, x) { return a2 + so(oGT("bhxh", x, "D")); }, 0), pct = function (v) { return { value: v, format: "0.00%" }; }, tien = function (v) { return { value: Math.round(v) }; };
                    var dvT = t0.tong - t0.nld, rB = [];
                    rB.push({ cells: [{ value: "hạch toán lương:", bold: true }] }, { cells: [{ value: "lương", bold: true }] });
                    rB.push({ cells: [{ value: dsB.length + " ns" }, {}, {}, { value: "lương cơ bản" }, tien(luongBH)] });
                    [["BHXH (" + ptTL(t0.xN + t0.xD) + ")", t0.xN, t0.xD], ["BHYT (" + ptTL(t0.yN + t0.yD) + ")", t0.yN, t0.yD], ["BHTN (" + ptTL(t0.tN + t0.tD) + ")", t0.tN, t0.tD]]
                        .forEach(function (q) { rB.push({ cells: [pct(q[1] + q[2]), pct(q[1]), pct(q[2]), { value: q[0] }, tien(luongBH * (q[1] + q[2]))] }); });
                    rB.push({ cells: [pct(t0.tong), pct(t0.nld), pct(dvT), { value: "tổng nộp bh", bold: true }, $.extend(tien(luongBH * t0.tong), { bold: true })] });
                    rB.push({ cells: [{}, {}, {}, { value: "CN" }, tien(luongBH * t0.nld)] }, { cells: [{}, {}, {}, { value: "Cty đóng" }, tien(luongBH * dvT)] }, { cells: [{}, {}, {}, {}, tien(luongBH * t0.tong)] });
                    var dP = {}; SHEET_K.phong.nguon.forEach(function (m) { dP[m] = all[m]; }); var dsP = SHEET_K.phong.dong(dP), tongP = 0, nP = 0, ctvP = 0, nhP = [];
                    dsP.forEach(function (x) { if (x._nhom) { nhP.push({ x: x, n: 0, ctv: 0 }); tongP += so(x.TongChi); } else if (nhP.length) { var gq = nhP[nhP.length - 1]; if (x.LaCtv) gq.ctv++; else gq.n++; } });
                    nhP.forEach(function (gq) { nP += gq.n; ctvP += gq.ctv; });
                    rB.push({ cells: [{ value: "Phòng", bold: true }, { value: "% chi thưởng", bold: true }, { value: "Số NS", bold: true }, { value: "NS tăng thêm", bold: true }, { value: "Chi phí", bold: true }, { value: "% chi phí", bold: true }, { value: "% chênh lệch", bold: true }] });
                    rB.push({ cells: [{ value: "Tổng:" }, pct(1), { value: nP }, { value: ctvP ? "+ " + ctvP + " cộng tác viên" : "" }, tien(tongP)] });
                    nhP.forEach(function (gq) { var x = gq.x; rB.push({ cells: [{ value: chuXuat(String(x.HoTen || "").replace(/^Nhóm\s*/, "")) }, x.PtThuong != null ? pct(so(x.PtThuong) > 1 ? so(x.PtThuong) / 100 : so(x.PtThuong)) : {}, { value: gq.n }, { value: gq.ctv ? "+ " + gq.ctv + " cộng tác viên" : "" }, tien(so(x.TongChi)), pct(so(x.PtChiPhi)), x.PtChenh != null ? pct(so(x.PtChenh) > 1 ? so(x.PtChenh) / 100 : so(x.PtChenh)) : {}] }); });
                    rB.push({ cells: [] }, { cells: [{ value: "Bút toán hạch toán", bold: true }] }, { cells: [{ value: "STT", bold: true }, { value: "Nội dung", bold: true }, { value: "TK Nợ", bold: true }, { value: "TK Có", bold: true }, { value: "Số tiền", bold: true }] });
                    dong.forEach(function (x, i) { rB.push({ cells: [{ value: i + 1 }, { value: chuXuat(x.nd) }, { value: String(x.no || "") }, { value: String(x.co || "") }, tien(so(x.st))] }); });
                    rB.forEach(function (r0) { (r0.cells || []).forEach(function (c0) { c0.fontFamily = "Times New Roman"; c0.fontSize = 12; if (typeof c0.value === "number" && !c0.format) c0.format = '_(* #,##0_);_(* (#,##0);_(* "-"??_);_(@_)'; }); });
                    return { title: tenMau(s), columns: [{ width: 170 }, { width: 70 }, { width: 70 }, { width: 190 }, { width: 120 }, { width: 100 }, { width: 100 }], rows: rB };
                }
                // [02/12] NS 3341 theo MẪU file lương: không dòng công ty/tiêu đề; dòng 1 «Mức lương tối thiểu» (E) + công chuẩn (J); dòng tổng không chữ;
                //         khối bên phải «Mức phụ cấp theo thâm niên»: Họ tên · Mã NS · Ngày vào · Thâm niên · Cơm/ngày · Xăng/ngày · VTVL · % xăng · Mức xăng
                if (s.k === "ns3341") {
                    var bo3 = s.khongTieuDe ? 0 : 3; rows.splice(0, bo3);
                    var lmR = all.min ? lminTai(all.min) : null, lminX = so(lmR ? g(lmR, "MucLuongCoSo") : LMIN_KY.v), j5X = dong.length ? j5Cua(dong[0]) : so(J5_KY.v) || 22, nCot = s.cot.length;
                    var dongDau = { cells: [{}, {}, { value: "Mức lương tối thiểu vùng" }, {}, { value: lminX }, {}, {}, {}, {}, { value: j5X }] };
                    rows.unshift(dongDau);
                    var dauPh = [["Mức Phụ cấp theo thâm niên", 9]], ten2 = ["Họ và tên", "Mã NS", "Ngày vào", "Thâm niên", "Cơm / ngày", "Xăng / ngày", "VTVL", "% xăng", "Mức xăng"];
                    var cot0 = nCot + 1;   // khối phải bắt đầu sau 1 cột trống (đặt theo chỉ số cột — không lệch vì ô gộp)
                    if (rows[1]) rows[1].cells.push({ index: cot0, value: dauPh[0][0], bold: true, colSpan: 9, textAlign: "center" });
                    if (rows[2]) ten2.forEach(function (t2, q) { rows[2].cells.push({ index: cot0 + q, value: t2, bold: true, textAlign: "center", wrap: true }); });
                    dong.forEach(function (x, i) { var r0 = rows[3 + i]; if (!r0 || x._nhom) return; var gd = gdTai(x) || {}, tlx = so(gd.TyLeXang), mucX = Math.round(lminX * (tlx > 1 ? tlx / 100 : tlx));
                        var tn = so(gd.ThamNienThang || x.ThamNienThang), tnChu = tn ? Math.floor(tn / 12) + " năm " + (tn % 12) + " tháng" : "";
                        var dsQ = QTM.m[String(g(x, "NhanSuId") || "").toLowerCase()] || [], vao = dsQ.reduce(function (m0, z) { return !m0 || (z.TuNgay && z.TuNgay < m0) ? z.TuNgay : m0; }, null);
                        [x.HoTen, maNS(x) || x.MaNhanSu, ngayVN(vao), tnChu, so(gd.ComNgay) || "", mucX && j5X ? Math.round(mucX / j5X) : "", gd.MaVTVL || "", tlx ? (tlx > 1 ? tlx / 100 : tlx) : "", mucX || ""]
                            .forEach(function (v, q) { r0.cells.push(typeof v === "number" ? { index: cot0 + q, value: v, format: q === 7 ? "0%" : undefined } : { index: cot0 + q, value: chuXuat(v) }); }); });
                    var rT = rows[rows.length - 1]; if (rT && rT.cells && rT.cells[1] && rT.cells[1].value === "TỔNG CỘNG") rT.cells[1] = {};
                }
                // [02/12] định dạng như file lương các tháng: Times New Roman; công ty đậm 13, tiêu đề đậm 16, dữ liệu 12; số kiểu kế toán (0 → «-»); dòng tiêu đề cột nền #C5E0B3; kẻ khung
                var KE = { color: "#000000", size: 1 }, soDau = s.k === "ns3341" ? 1 : s.khongTieuDe ? 0 : (s.mauDau ? 2 + s.mauDau(dong, k).length : 3), soDauCot = s.dau.length, coTieuDe = !s.khongTieuDe && s.k !== "ns3341";
                rows.forEach(function (r0, ri) { (r0.cells || []).forEach(function (c0) {
                    c0.fontFamily = "Times New Roman"; c0.fontSize = ri === 0 && coTieuDe ? 13 : ri === 1 && coTieuDe ? 16 : 12;
                    if (ri >= soDau && ri < soDau + soDauCot) { c0.background = "#c5e0b3"; c0.bold = true; }
                    if (ri >= soDau) { c0.borderTop = KE; c0.borderBottom = KE; c0.borderLeft = KE; c0.borderRight = KE; }
                    if (typeof c0.value === "number" && (!c0.format || c0.format === "#,##0")) c0.format = '_(* #,##0_);_(* (#,##0);_(* "-"??_);_(@_)'; }); });
                return { title: tenMau(s).replace(/[\\\/?*\[\]:]/g, ".").slice(0, 31), columns: s.cot.map(function (c) { return { width: c.k === "chu" ? 180 : 110 }; }), rows: rows };
            });
            var wb = new kendo.ooxml.Workbook({ sheets: sheets });
            traLoc(); kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "Lương HNV T" + k.thang + "." + k.nam + ".xlsx" });
        }).fail(function (m) { traLoc(); showErrorNotify(typeof m === "string" ? m : "Không xuất được."); });
    }
    function buoc(n) { var i = SHEET.findIndex(function (x) { return x.k === dang; }); mo(SHEET[(i + n + SHEET.length) % SHEET.length].k); }
    $("#slTabs").on("click", "[data-sheet]", function () { mo(this.getAttribute("data-sheet")); });
    $r.on("click", "[data-cuon]", function () { buoc(+this.getAttribute("data-cuon")); });
    goi("ns-donvi", {}).then(function (d) {
        DV.ds = (d && d.DonVi) || []; DV.ns = (d && d.NhanSu) || []; NGHI = null; DOT = null;
        var luu = null; try { luu = localStorage.getItem("soLuong:donvi"); } catch (e) { }
        DV.chon = luu !== null ? luu : (d && d.DonViNguoi) || "";
        $("#slDonVi").html("<option value=''>Tất cả đơn vị</option>" + DV.ds.filter(function (x) { return x.SoNhanSu > 0; }).map(function (x) { return "<option value='" + E(x.Id) + "'>" + E(x.TenGoi) + " (" + x.SoNhanSu + ")</option>"; }).join("")).val(DV.chon);
        if ($("#slDonVi").val() !== DV.chon) DV.chon = $("#slDonVi").val() || "";
        mo(dang);
    });
    $("#slDonVi").on("change", function () { DV.chon = this.value || ""; try { localStorage.setItem("soLuong:donvi", DV.chon); } catch (e) { } mo(dang); });
    $("#slThang, #slNam").on("change", function () { try { localStorage.setItem("soLuong:ky", JSON.stringify(ky())); } catch (e) { } mo(dang); });   // lọc chung theo tháng cho mọi sheet
    $("#slTaiLai").on("click", function () { kho = {}; dcKy = null; mo(dang); });
    var hen; $("#slLoc").on("input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { loc = $.trim(v); mo(dang); }, 300); });
    $("#slIn").on("click", function () { w.print(); });
    $("#slXuat").on("click", xuatExcel);
    // nhấp đúp ô → ô nhập tại chỗ; Enter/rời ô = lưu, Esc = hủy; để trống ô đã sửa = phục hồi
    function docSo(c, t) { t = $.trim(t); if (c.k === "chu") return t; if (t === "") return ""; var n = Number(t.replace(/[\s%]/g, "").replace(/\./g, "").replace(",", ".")); if (!isFinite(n)) return null; return String(c.k === "pt" ? n / 100 : n); }
    /* ===== [01/12] THAO TÁC NHƯ EXCEL: bấm chọn ô · gõ là sửa · F2 / nhấp đúp sửa giữ giá trị · Enter lưu + xuống · Tab lưu + sang phải ·
       mũi tên di chuyển · Esc huỷ · Delete xoá (ô đã sửa → về số gốc). Cách lưu theo sheet: mặc định = sửa có đánh dấu;
       «Mức lương cơ sở» = ghi thẳng CSDL (dòng ＋ cuối để thêm); «Thang bảng lương» = phiên bản mới theo ngày áp dụng. ===== */
    var chon = null, moiNhap = {};
    function tdTai(r, j) { return $("#slThan td[data-r='" + r + "'][data-j='" + j + "']")[0]; }
    function chonO(td) { $("#slThan td.sx-chon").removeClass("sx-chon"); if (!td) { chon = null; return; } td.classList.add("sx-chon"); chon = { r: +td.getAttribute("data-r"), j: +td.getAttribute("data-j") }; if (td.scrollIntoView) td.scrollIntoView({ block: "nearest", inline: "nearest" }); }
    function datLaiChon() { if (!chon) return; var t = tdTai(chon.r, chon.j); if (t) t.classList.add("sx-chon"); }
    function diChuyen(dr, dj) { if (!chon) return; var r = chon.r + dr, j = chon.j + dj, t = tdTai(r, j), k = 0; while (!t && dj && k++ < 40) { j += dj; t = tdTai(r, j); } if (t) chonO(t); }
    function ngayISO(t) { t = $.trim(t || ""); if (!t) return null; var m = t.match(/^(\d{1,2})[\/.-](\d{1,2})[\/.-](\d{4})$/); if (m) return m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2); m = t.match(/^(\d{4})-(\d{2})-(\d{2})/); return m ? m[0] : undefined; }
    function sauLuu(huong) { if (!chon) return; if (huong === "xuong") chon.r += 1; else if (huong === "phai") chon.j += 1; }
    function ghiMlcs(x, truong, gt, huong) {
        var moi = !g(x, "Id"), p = moi ? $.extend({}, moiNhap) : { Id: g(x, "Id"), TuNgay: (g(x, "TuNgay") || "").slice(0, 10), DenNgay: (g(x, "DenNgay") || "").slice(0, 10) || null, MucLuongCoSo: g(x, "MucLuongCoSo"), CanCuPhapLy: g(x, "CanCuPhapLy"), GhiChu: g(x, "GhiChu") };
        p[truong] = gt;
        if (moi) { moiNhap = p; if (!p.TuNgay || !p.MucLuongCoSo) { sauLuu(huong === "xuong" ? "phai" : huong); return veLai(); } }
        goi("mlcs-luu", p).then(function () { if (moi) moiNhap = {}; kho = {}; sauLuu(huong); mo(dang); }, function (m) { showErrorNotify(m); veLai(); });
    }
    /* ===== [01/12] THANG BẢNG LƯƠNG → BẢNG LƯƠNG: dấu ô đổi + xác nhận trước khi lưu + lịch sử lần đổi (tbl-ad / tbl-ls) ===== */
    var TBLLS = {};
    var TEN_O = { E: "Lương CB (E)", F: "Trừ BH NLĐ (F)", H: "Lương thực lĩnh (H)", M: "Tổng / thực nhận (M, O)", Q: "Thực nhận (Q)" };
    function dauTblBL(x, c) {
        var id = String(g(x, "NhanSuId") || "").toLowerCase(); if (!id) return null;
        var o = (TBLLS.Dau || []).filter(function (z) { return String(z.NhanSuId).toLowerCase() === id && z.Truong === c.tbl; })[0]; if (!o) return null;
        return { id: o.LanDoiId, tt: "Đổi theo thang «" + (o.TenVTVL || "") + "» lần " + o.SoLan + " (áp dụng từ " + ngayVN(o.TuNgay) + ")" + (o.GiaTriCu != null ? "\n" + (TEN_O[c.tbl] || c.tbl) + ": " + soDep(o.GiaTriCu) + " → " + soDep(o.GiaTriMoi) : "\nChênh: " + soDep(o.GiaTriMoi)) + "\nLý do: " + (o.GhiChu || "") + "\n" + (o.NguoiTao || "") + " " + (o.NgayTao || "") + (o.SoLanO > 1 ? "\nÔ này đã đổi " + o.SoLanO + " lần" : "") };
    }
    function dauTblThang(x, c) {
        if (!x.VTVLId) return null; var k = ky(), cuoi = new Date(k.nam, k.thang, 0);
        var l = (TBLLS.Lan || []).filter(function (z) { var tu = kendo.parseDate(z.TuNgay), den = z.DenNgay ? kendo.parseDate(z.DenNgay) : null; return !z.DaPhucHoi && String(z.VTVLId).toLowerCase() === String(x.VTVLId).toLowerCase() && tu <= cuoi && (!den || den >= cuoi); })
            .sort(function (a, b) { return a.NgayTao < b.NgayTao ? 1 : -1; })[0];
        if (!l) return null;
        var doiB1 = +l.Bac1Cu !== +l.Bac1Moi, doiT = +l.TangCu !== +l.TangMoi;
        if (c.tbl === "B1" && !doiB1 && x.loai === "Hệ số") return null; if (c.tbl === "Tang" && (!doiT || x.loai !== "Hệ số")) return null;
        return { id: l.Id, tt: "Thang đổi lần " + l.SoLan + " từ " + ngayVN(l.TuNgay) + ": Bậc 1 " + soDep(l.Bac1Cu) + " → " + soDep(l.Bac1Moi) + " · % tăng từ bậc 2 " + (l.TangCu * 100).toLocaleString("vi-VN") + "% → " + (l.TangMoi * 100).toLocaleString("vi-VN") + "%\nLý do: " + (l.GhiChu || "") + "\nĐã lan: " + (l.SoQuaTrinh || 0) + " quá trình bậc · " + (l.SoThamSo || 0) + " tham số · " + (l.SoBangLuong || 0) + " dòng bảng lương\n" + (l.NguoiTao || "") + " " + (l.NgayTao || "") };
    }
    function moLanDoi(id) {
        goi("tbl-ls", { LanDoiId: id, Nam: null, Thang: null }).then(function (d) {
            var l = ((d && d.Lan) || [])[0]; if (!l) return showErrorNotify("Không tìm thấy lần đổi.");
            var ds = (d.ChiTiet || []), ten = { QTBL: "Quá trình bậc · hệ số", THAMSO: "Tham số người · Lương CB", BL: "Bảng lương" };
            var h = "<div class='tbl-ad'><p><b>Lần " + l.SoLan + "</b> · thang «" + E(l.TenVTVL || "") + "» · áp dụng " + ngayVN(l.TuNgay) + (l.DenNgay ? " – " + ngayVN(l.DenNgay) : "") + " · " + E(l.NguoiTao || "") + " " + E(l.NgayTao || "") + "</p>" +
                "<p>Bậc 1: <s>" + soDep(l.Bac1Cu) + "</s> → <b class='do'>" + soDep(l.Bac1Moi) + "</b> · % tăng từ bậc 2: <s>" + (l.TangCu * 100).toLocaleString("vi-VN") + "%</s> → <b class='do'>" + (l.TangMoi * 100).toLocaleString("vi-VN") + "%</b>" + (l.CaHeSoRieng ? " · áp cả hệ số riêng" : "") + "</p><p>💬 " + E(l.GhiChu || "") + "</p>" +
                "<table class='tbl-ad__b'><thead><tr><th>Loại</th><th>Nhân sự</th><th>Kỳ</th><th>Ô</th><th>Cũ</th><th>Mới</th></tr></thead><tbody>" +
                (ds.length ? ds.map(function (z) { return "<tr><td>" + E(ten[z.Loai] || z.Loai) + "</td><td>" + E(z.HoTen || "") + "</td><td>" + (z.Thang ? z.Thang + "/" + z.Nam : "") + "</td><td>" + E(TEN_O[z.Truong] || z.Truong) + "</td><td class='n'>" + soDep(z.GiaTriCu) + "</td><td class='n do'>" + soDep(z.GiaTriMoi) + "</td></tr>"; }).join("") : "<tr><td colspan='6'>Lần này không làm đổi số nào của quá trình / bảng lương.</td></tr>") + "</tbody></table></div>";
            h = h.replace("<div class='tbl-ad'>", "<div class='tbl-ad'>" + (l.DaPhucHoi ? "<p class='tbl-ph'>↺ Đã phục hồi dữ liệu ban đầu — người phục hồi: <b>" + E(l.NguoiPhucHoi || "") + "</b>, ngày: <b>" + E(l.NgayPhucHoi || "") + "</b>" + (l.GhiChuPhucHoi ? " · " + E(l.GhiChuPhucHoi) : "") + "</p>" : ""));
            var nut = [["Đóng"]]; if (!l.DaPhucHoi && l.LaMoiNhat) nut.unshift(["<i class='fas fa-undo' aria-hidden='true'></i> Phục hồi dữ liệu ban đầu", function () { phucHoiLan(l); return false; }, "is-cam"]);
            hopThoai("Lịch sử đổi thang bảng lương — lần " + l.SoLan + " · người sửa " + (l.NguoiTao || "") + " · " + (l.NgayTao || ""), h, nut);
        }, function (m) { showErrorNotify(m); });
    }
    function phucHoiLan(l) {
        var ly = w.prompt("Phục hồi lần " + l.SoLan + " (thang «" + (l.TenVTVL || "") + "», " + ngayVN(l.TuNgay) + "): trả thang, quá trình bậc, tham số và bảng lương về số trước lần đổi này.\nLý do phục hồi:", "");
        if (ly === null) return; if (!$.trim(ly)) return showErrorNotify("Nhập lý do phục hồi (để lưu vết).");
        goi("tbl-ph", { LanDoiId: l.Id, GhiChu: ly }).then(function (d) {
            $(".tbl-khung").each(function () { var k = $(this).data("kendoWindow"); if (k) k.close(); });
            if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
            if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi dữ liệu ban đầu của lần " + l.SoLan + (d && d.SoBangLuongGiu ? " (" + d.SoBangLuongGiu + " dòng bảng lương đã duyệt giữ nguyên)" : "") + ".");
            kho = {}; mo(dang);
        }, function (m) { showErrorNotify(m); });
    }
    /* mọi lần đổi của một thang (chuột phải ô nhập «Bậc 1» / «% tăng từ bậc 2»): người sửa, ngày sửa, cũ → mới, trạng thái phục hồi */
    function moLichSuThang(x) {
        goi("tbl-ls", { VTVLId: x.VTVLId, Nam: null, Thang: null }).then(function (d) {
            var ds = (d && d.Lan) || [], pt = function (v) { return (so(v) * 100).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + "%"; };
            var h = "<div class='tbl-ad'><p>Thang «<b>" + E(x.ten || "") + "</b>» — " + ds.length + " lần đổi (mới nhất trên cùng).</p><table class='tbl-ad__b'><thead><tr><th>Lần</th><th>Áp dụng từ</th><th>Bậc 1</th><th>% tăng từ bậc 2</th><th>Lý do</th><th>Người sửa</th><th>Ngày sửa</th><th>Đã lan</th><th>Trạng thái</th><th></th></tr></thead><tbody>" +
                (ds.length ? ds.map(function (l, i) { return "<tr><td>" + l.SoLan + "</td><td>" + ngayVN(l.TuNgay) + "</td><td class='n'>" + soDep(l.Bac1Cu) + " → <b class='do'>" + soDep(l.Bac1Moi) + "</b></td><td class='n'>" + pt(l.TangCu) + " → <b class='do'>" + pt(l.TangMoi) + "</b></td><td>" + E(l.GhiChu || "") + "</td><td>" + E(l.NguoiTao || "") + "</td><td>" + E(l.NgayTao || "") + "</td><td>" + (l.SoQuaTrinh || 0) + " QT · " + (l.SoThamSo || 0) + " TS · " + (l.SoBangLuong || 0) + " BL</td><td>" + (l.DaPhucHoi ? "↺ phục hồi " + E(l.NguoiPhucHoi || "") + " " + E(l.NgayPhucHoi || "") : "đang áp dụng") + "</td><td><button type='button' class='sl-nut' data-lan='" + i + "'>Chi tiết</button></td></tr>"; }).join("") : "<tr><td colspan='10'>Chưa có lần đổi nào.</td></tr>") + "</tbody></table></div>";
            var hd = hopThoai("Lịch sử thang bảng lương", h, [["Đóng"]]);
            hd.$w.on("click", "[data-lan]", function () { hd.win.close(); moLanDoi(ds[+this.getAttribute("data-lan")].Id); });
        }, function (m) { showErrorNotify(m); });
    }
    // [04/12] Sổ lương NHÚNG trong khung con (iframe — vd tab «Bậc lương & đãi ngộ» của hồ sơ nhân sự): hộp thoại bị nhốt trong khung →
    // khi mở hộp thoại, tạm cho khung con phủ toàn cửa sổ cha (popup cha vẫn cắt phần tiêu đề của nó → hộp thoại đặt ngay dưới mép đó);
    // đóng hộp thoại thì trả khung về như cũ. Không nhúng: không đổi gì.
    var phuKhung = { so: 0, cu: "" };
    function moRongKhung() {
        var f = null; try { f = w.frameElement; } catch (e) { }
        var khong = function () { }; khong.tren = 0;
        if (!f) return khong;
        if (phuKhung.so++ === 0) {
            phuKhung.cu = f.style.cssText;
            f.style.cssText = phuKhung.cu + ";position:fixed!important;top:0!important;left:0!important;width:100vw!important;height:100vh!important;max-height:none!important;min-height:0!important;z-index:20050!important;background:transparent!important";
            // popup cha có thể làm mốc định vị (transform) → bù lệch để khung phủ đúng từ góc trên-trái màn hình
            try { var r = f.getBoundingClientRect(); if (Math.abs(r.top) > 0.5) f.style.setProperty("top", (-r.top) + "px", "important"); if (Math.abs(r.left) > 0.5) f.style.setProperty("left", (-r.left) + "px", "important"); } catch (e) { }
        }
        // phần trên của khung con bị popup cha cắt (vùng tiêu đề popup cha)
        var tren = 0; try {
            var ft = f.getBoundingClientRect().top, kc = f.closest(".k-window-content"), kw = f.closest(".k-window"), tb = kw && kw.querySelector(".k-window-titlebar");
            if (kc) tren = Math.max(tren, kc.getBoundingClientRect().top - ft);
            if (tb) tren = Math.max(tren, tb.getBoundingClientRect().bottom - ft);
            tren = Math.max(0, Math.round(tren));
        } catch (e) { }
        var xong = false, tra = function () { if (xong) return; xong = true; if (--phuKhung.so <= 0) { phuKhung.so = 0; f.style.cssText = phuKhung.cu; try { $(w).trigger("resize"); } catch (e) { } } };
        tra.tren = tren; return tra;
    }
    function hopThoai(tieu, html, nut, rong) {
        var traKhung = moRongKhung(), tren = traKhung.tren || 0, cao = (w.innerHeight || 800) - tren;
        var $w = $("<div class='tbl-khung'>").html(html + "<div class='tbl-ad__nut'>" + nut.map(function (b, i) { return "<button type='button' class='sl-nut" + (b[2] ? " " + b[2] : "") + "' data-i='" + i + "'>" + b[0] + "</button>"; }).join("") + "</div>").appendTo("body");
        var win = $w.kendoWindow({ title: tieu, modal: true, width: Math.min(rong || 980, Math.max(320, (w.innerWidth || 1000) - 24)), maxHeight: "90vh", actions: ["Close"], close: function () { traKhung(); setTimeout(function () { win.destroy(); }, 50); } }).data("kendoWindow");
        $w.css({ maxHeight: Math.max(240, (w.innerHeight || 800) * 0.9 - 70) + "px", overflowY: "auto", overflowX: "auto" });   // [01/12] popup dài cuộn được
        win.center().open();
        if ((w.innerWidth || 1000) < 768) {   // [04/12] điện thoại: hộp thoại phủ toàn màn (dưới phần bị che), thân cuộn
            // theme / Kendo đặt lại vị trí sau khi mở (và theme điện thoại dùng !important) → đặt bằng !important, lặp lại sau hiệu ứng mở
            var datViTri = function () { var ws = win.wrapper[0].style;
                [["position", "fixed"], ["top", tren + "px"], ["left", "0"], ["margin", "0"], ["width", "100vw"], ["max-width", "100vw"], ["height", cao + "px"], ["max-height", cao + "px"], ["border-radius", "0"], ["transform", "none"]].forEach(function (k) { ws.setProperty(k[0], k[1], "important"); }); };
            datViTri(); win.bind("activate", datViTri); setTimeout(datViTri, 0); setTimeout(datViTri, 350);
            $w.css({ maxHeight: Math.max(240, cao - 64) + "px", width: "100%", boxSizing: "border-box" });
        } else if (tren) {
            win.wrapper.css({ maxHeight: (cao - 16) + "px" }); $w.css({ maxHeight: Math.max(240, cao - 16 - 70) + "px" });
            if ((parseFloat(win.wrapper.css("top")) || 0) < tren + 8) win.wrapper.css({ top: tren + 8 });
        }
        $w.on("click", ".tbl-ad__nut [data-i]", function () { var f = nut[+this.getAttribute("data-i")][1]; if (!f || f($w, win) !== false) win.close(); }); return { $w: $w, win: win };
    }
    function bangXemTruoc(d) {
        var pt = function (v) { return (so(v) * 100).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + "%"; }, cu = d.Cu || {}, moi = d.Moi || {};
        var q = (d.QuaTrinh || []), apq = q.filter(function (z) { return z.ApDung; }), rieng = q.filter(function (z) { return !z.TheoThang; }), bl = (d.BangLuong || []);
        var blDoi = bl.filter(function (z) { return z.TrangThai === "doi"; }), blGiu = bl.filter(function (z) { return z.TrangThai !== "doi"; });
        var lyDo = { khoa: "đã duyệt / chốt", tay: "E đã chỉnh tay / theo file — giữ", loai: "không thuộc NS 3341 tại tháng (CTV / khoán)" };
        var h = "<p>Thang «<b>" + E(d.TenVTVL) + "</b>» áp dụng từ <b>" + ngayVN(d.TuNgay) + "</b>" + (d.DenNgay ? " đến " + ngayVN(d.DenNgay) + " (sau đó là phiên bản đã có)" : "") + ".</p>" +
            "<p>Bậc 1: " + soDep(cu.Bac1) + " → <b class='do'>" + soDep(moi.Bac1) + "</b> · % tăng từ bậc 2: " + pt(cu.MucTangMoiBac) + " → <b class='do'>" + pt(moi.MucTangMoiBac) + "</b></p>" +
            "<table class='tbl-ad__b'><thead><tr><th>Bậc</th>" + (d.Bac || []).map(function (b) { return "<th>" + b.Bac + "</th>"; }).join("") + "</tr></thead><tbody>" +
            "<tr><td>Hệ số cũ</td>" + (d.Bac || []).map(function (b) { return "<td class='n'>" + soDep(b.HsCu) + "</td>"; }).join("") + "</tr>" +
            "<tr><td>Hệ số mới</td>" + (d.Bac || []).map(function (b) { return "<td class='n" + (+b.HsCu !== +b.HsMoi ? " do" : "") + "'>" + soDep(b.HsMoi) + "</td>"; }).join("") + "</tr>" +
            "<tr><td>Mức mới</td>" + (d.Bac || []).map(function (b) { return "<td class='n'>" + soDep(b.MucMoi) + "</td>"; }).join("") + "</tr></tbody></table>";
        h += "<h6>Quá trình bậc lương đổi theo (" + apq.length + ")</h6>" + (apq.length ? "<table class='tbl-ad__b'><thead><tr><th>Nhân sự</th><th>Từ</th><th>Đến</th><th>Bậc</th><th>Hệ số cũ</th><th>Hệ số mới</th><th>Mức áp dụng mới</th><th></th></tr></thead><tbody>" +
            apq.map(function (z) { return "<tr><td>" + E(z.HoTen) + "</td><td>" + ngayVN(z.TuNgay) + "</td><td>" + (z.DenNgay ? ngayVN(z.DenNgay) : "…") + "</td><td>" + z.BacSo + "</td><td class='n'>" + soDep(z.HsCu) + "</td><td class='n do'>" + soDep(z.HsMoi) + "</td><td class='n do'>" + soDep(z.MucMoi) + "</td><td>" + (z.Tach ? "tách từ " + ngayVN(d.TuNgay) : "") + (z.TheoThang ? "" : " · hệ số riêng") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Không có dòng nào đang theo đúng thang cũ.</p>");
        if (rieng.length) h += "<p class='mo'>Hệ số riêng (thoả thuận, khác thang cũ) " + (d.CaHeSoRieng ? "— ĐANG ÁP cả nhóm này" : "— giữ nguyên") + ": " + rieng.map(function (z) { return E(z.HoTen) + " bậc " + z.BacSo + " (" + soDep(z.HsCu) + ")"; }).join(", ") + "</p>";
        h += "<h6>Tham số lương người (E) đổi (" + (d.ThamSo || []).length + ")</h6>" + ((d.ThamSo || []).length ? "<table class='tbl-ad__b'><thead><tr><th>Nhân sự</th><th>Từ ngày</th><th>Lương CB cũ</th><th>Lương CB mới</th></tr></thead><tbody>" +
            d.ThamSo.map(function (z) { return "<tr><td>" + E(z.HoTen) + "</td><td>" + ngayVN(z.TuNgay) + (z.Moi ? " (thêm)" : "") + "</td><td class='n'>" + soDep(z.LuongCBCu) + "</td><td class='n do'>" + soDep(z.LuongCBMoi) + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Không có.</p>");
        h += "<h6>Bảng lương tháng tính lại (" + blDoi.length + ")</h6>" + (blDoi.length ? "<table class='tbl-ad__b'><thead><tr><th>Nhân sự</th><th>Kỳ</th><th>E cũ → mới</th><th>F cũ → mới</th><th>H cũ → mới</th><th>Thực nhận cũ → mới</th></tr></thead><tbody>" +
            blDoi.map(function (z) { return "<tr><td>" + E(z.HoTen) + "</td><td>" + z.Thang + "/" + z.Nam + "</td><td class='n'>" + soDep(z.ECu) + " → <b class='do'>" + soDep(z.EMoi) + "</b></td><td class='n'>" + soDep(z.FCu) + " → <b class='do'>" + soDep(z.FMoi) + "</b></td><td class='n'>" + soDep(z.HCu) + " → <b class='do'>" + soDep(z.HMoi) + "</b></td><td class='n'>" + soDep(z.TLCu) + " → <b class='do'>" + soDep(z.TLMoi) + "</b></td></tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Không có tháng nào đã lưu bị đổi.</p>");
        if (blGiu.length) h += "<p class='mo'>Giữ nguyên (không tự đổi): " + blGiu.map(function (z) { return E(z.HoTen) + " " + z.Thang + "/" + z.Nam + " — " + (lyDo[z.TrangThai] || z.TrangThai); }).join("; ") + "</p>";
        return h;
    }
    /* ===== [01/12] QUẢN LÝ THANG BẢNG LƯƠNG THEO GIAI ĐOẠN: chọn giai đoạn · sao chép giai đoạn sang ngày áp dụng mới · gỡ giai đoạn vừa sao chép ===== */
    var GD_DS = [];
    function ngayKy() { var k = ky(); return k.nam + "-" + ("0" + k.thang).slice(-2) + "-01"; }
    function gdDangXem() { var d = ngayKy(); return GD_DS.filter(function (g) { return g.TuNgay <= d && (!g.DenNgay || g.DenNgay >= d); }).sort(function (a, b) { return a.TuNgay < b.TuNgay ? 1 : -1; })[0] || null; }
    function veGiaiDoan() {
        var g0 = gdDangXem(), opt = GD_DS.map(function (g, i) { return "<option value='" + i + "'" + (g0 && g.TuNgay === g0.TuNgay ? " selected" : "") + ">" + ngayVN(g.TuNgay) + " – " + (g.DenNgay ? ngayVN(g.DenNgay) : "nay") + " · Lmin " + n0(g.Lmin) + (g.SoLanSua ? " · đã sửa " + g.SoLanSua + " lần" : "") + "</option>"; }).join("");
        return "<div class='sl-gd' role='group' aria-label='Giai đoạn thang bảng lương'><label><i class='fas fa-layer-group' aria-hidden='true'></i> Giai đoạn thang <select class='sl-gd__chon'>" + (opt || "<option>— chưa có —</option>") + "</select></label>" +
            "<button type='button' class='sl-nut is-xanhd' data-gd='saochep'" + (KY_CT.laCeo ? "" : " hidden") + " title='Chỉ ceo · Phát sinh thang mới áp dụng thời điểm khác: sao chép giai đoạn đang xem sang ngày mới rồi sửa'><i class='fas fa-copy' aria-hidden='true'></i><span>Sao chép sang giai đoạn mới</span></button>" +
            (g0 && g0.SaoChep && !g0.SoLanSua ? "<button type='button' class='sl-nut' data-gd='go' title='Gỡ giai đoạn đã sao chép (chưa sửa lần nào)'><i class='fas fa-trash-alt' aria-hidden='true'></i><span>Gỡ giai đoạn</span></button>" : "") +
            "<button type='button' class='sl-nut' data-gd='ls'><i class='fas fa-history' aria-hidden='true'></i><span>Lịch sử</span></button>" +
            "<button type='button' class='sl-nut is-xanhd' data-gd='themvt' title='Định nghĩa thêm vị trí việc làm (dòng thang): mã, tên (gợi ý từ danh mục chức danh), Bậc 1, % tăng từ bậc 2, số bậc, chức danh áp dụng (danh mục chức vụ)'><i class='fas fa-plus' aria-hidden='true'></i><span>Thêm vị trí</span></button>" +
            "<button type='button' class='sl-nut' data-gd='lsdn' title='Lịch sử thêm / sửa định nghĩa thang (vị trí, chức danh) — phục hồi theo lần'><i class='fas fa-history' aria-hidden='true'></i><span>Lịch sử định nghĩa</span></button>" +
            (g0 ? "<small class='mo'>Đang xem giai đoạn " + ngayVN(g0.TuNgay) + " – " + (g0.DenNgay ? ngayVN(g0.DenNgay) : "nay") + (g0.GhiChu ? " · " + E(g0.GhiChu) : "") + ". Sửa Bậc 1 / % tăng = sửa giai đoạn này.</small>" : "") + "</div>";
    }
    /* [02/12] ẨN / HIỆN VÙNG LỌC của mọi sheet (nhớ theo máy): khi ẩn còn 1 dòng «Đang lọc: …» tóm tắt nút / tháng / dự án / ô tìm đang chọn */
    var LOC_AN = (function () { try { return localStorage.getItem("sb_sl_locan") === "1"; } catch (e) { return false; } })();
    function truocBoc(h) { return "<div class='sl-truoc-boc" + (LOC_AN ? " is-an" : "") + "'><div class='sl-truoc-than'>" + h + "</div><div class='sl-truoc-tom' aria-live='polite'></div>" +
        "<button type='button' class='sl-nut sl-locan' data-locan aria-expanded='" + !LOC_AN + "' title='" + (LOC_AN ? "Hiện vùng lọc" : "Ẩn vùng lọc (còn dòng tóm tắt đang lọc gì)") + "'><i class='fas fa-filter' aria-hidden='true'></i><i class='fas fa-chevron-" + (LOC_AN ? "down" : "up") + "' aria-hidden='true'></i><span class='sl-an'>" + (LOC_AN ? "Hiện vùng lọc" : "Ẩn vùng lọc") + "</span></button></div>"; }
    function tomTatLoc() {
        var $b = $("#slThan .sl-truoc-boc"); if (!$b.length) return; var $t = $b.find(".sl-truoc-than"), ds = [], thuong = /^(tất cả|mọi dự án)/i;
        $t.find(".sl-nut.is-xanhd, .sl-nut.is-dang").not("[data-gd],[data-nsl],[data-tv],[data-tl],[data-locan],[data-ct]").each(function () { var x = $.trim($(this).text().replace(/\s+/g, " ")) || this.title; if (x && !thuong.test(x)) ds.push(x); });
        $t.find("select").each(function () { if (this.value && this.selectedIndex > 0) ds.push($.trim($(this).find("option:selected").text())); else if ($(this).hasClass("sl-gd__chon")) ds.push("Giai đoạn " + $.trim($(this).find("option:selected").text()).split(" · ")[0]); });
        $t.find("input[type=search], input[type=text]").each(function () { if ($.trim(this.value)) ds.push("tìm «" + $.trim(this.value) + "»"); });
        $t.find("input[type=checkbox]:checked").each(function () { var x = $.trim($(this).parent("label").text()); if (x) ds.push(x); });
        $b.find(".sl-truoc-tom").html("<i class='fas fa-filter' aria-hidden='true'></i> " + (ds.length ? "Đang lọc: " + ds.map(function (x) { return "<span class='sl-tomchip'>" + E(x) + "</span>"; }).join(" ") : "<span class='mo'>Không lọc — đang xem tất cả</span>"));
    }
    $(document).on("click", "#slThan [data-locan]", function () { LOC_AN = !LOC_AN; try { localStorage.setItem("sb_sl_locan", LOC_AN ? "1" : "0"); } catch (e) { }
        var $b = $(this).closest(".sl-truoc-boc").toggleClass("is-an", LOC_AN); $(this).attr({ "aria-expanded": String(!LOC_AN), title: LOC_AN ? "Hiện vùng lọc" : "Ẩn vùng lọc (còn dòng tóm tắt đang lọc gì)" })
            .find(".fa-chevron-up, .fa-chevron-down").toggleClass("fa-chevron-up", !LOC_AN).toggleClass("fa-chevron-down", LOC_AN); $(this).find(".sl-an").text(LOC_AN ? "Hiện vùng lọc" : "Ẩn vùng lọc"); tomTatLoc(); });
    /* ---------- [02/12] SHEET NHÂN SỰ ---------- */
    var NSL = { loai: [], daChi: false, loc: "trongky" };
    var NSL_MAU = { "Lương chính thức": "1", "Lương CTV": "2", "Thời vụ": "3", "Thời vụ có trả tiền": "3", "Thời vụ không trả tiền": "5", "Ngoài bảng lương": "4" };
    /* [02/12] nhóm TẠI KỲ theo dữ liệu chi trả (SP NhomKy): CTV = có lương khoán tháng (như sheet CTV các tháng); thời vụ tách «có trả tiền» (chi trong sheet Thời vụ) / «không trả tiền» */
    function nslNhom(x) { return x.NhomKy || x.NhomLuong || "Ngoài bảng lương"; }
    function nslGhiChu(x) {   // [02/12] nhân sự thuộc bảng lương nào + ghi chú trạng thái trong tháng
        var n = nslNhom(x), g, hs = x.NhomLuong && x.NhomLuong !== n && n.indexOf(x.NhomLuong) !== 0 ? " · hồ sơ ghi " + (x.TenLoai || x.NhomLuong) : "";
        if (n === "Thời vụ có trả tiền") g = (x.SoDongThoiVu ? x.SoDongThoiVu + " lần chi · " + n0(x.TienThoiVu) + " (sheet Thời vụ)" : "có lương khoán tháng") + hs;
        else if (n === "Thời vụ không trả tiền") g = "không có khoản chi trong tháng" + hs + (x.CoLam ? "" : " · không làm trong tháng");
        else if (!x.CoLam) g = "không làm trong tháng" + (x.NgayNghi ? " (nghỉ " + ngayVN(x.NgayNghi) + ")" : "");
        else if (n === "Lương chính thức") g = x.CoBangLuong ? "có dòng sheet Lương chính thức" : "chưa có dòng bảng lương (dự kiến / cần lưu bảng lương tháng)";
        else if (n === "Lương CTV") g = x.CoKhoan ? "có dòng lương khoán (sheet Lương CTV)" : "chưa có lương khoán tháng (có trong 3 tháng gần đây)";
        else g = "không tính lương (ngoài bảng lương)";
        if (x.NgayNghi && x.CoLam) g += " · nghỉ từ " + ngayVN(x.NgayNghi);
        return n + " · " + g;
    }
    function nslHien(x) { if (NSL.tim && bo([x.HoTen, x.MaNhanSu, x.PhongBan, x.TenDonVi, x.ChucVu, nslNhom(x)].join(" ")).indexOf(NSL.tim) < 0) return false; return nslLoc(x, NSL.loc); }
    function nslLoc(x, l) { if (l === "tatca") return true; if (l === "lech") return (x.DoiChieu || []).length > 0; if (l === "nghi") return !!x.NgayNghi; var n = nslNhom(x); if (l === "trongky") return n === "Lương CTV" || (n === "Lương chính thức" && (x.CoBangLuong || x.CoLam)); return n === l; }
    function veNhanSuLoc() {
        var nut = [["lech", "⚠ Lệch hồ sơ"], ["trongky", "Có lương trong tháng"], ["Lương chính thức", "Lương chính thức"], ["Lương CTV", "Lương CTV"], ["Thời vụ có trả tiền", "Thời vụ có trả tiền"], ["Thời vụ không trả tiền", "Thời vụ không trả tiền"], ["Ngoài bảng lương", "Ngoài bảng lương"], ["nghi", "Có ngày nghỉ"], ["tatca", "Tất cả"]];
        var tat = NSL.tat || [], dem = function (l) { return tat.filter(function (x) { return nslLoc(x, l); }).length; };
        return "<div class='sl-gd' role='group' aria-label='Lọc nhân sự'><label class='sl-loc__tim mb-0'><i class='fas fa-search' aria-hidden='true'></i><input type='search' data-nstim placeholder='Lọc nhanh: tên, mã NS, phòng, chức vụ…' value='" + E(NSL.timGoc || "") + "' aria-label='Lọc nhanh nhân sự'></label>" +
            nut.map(function (n) { return "<button type='button' class='sl-nut" + (NSL.loc === n[0] ? " is-xanhd" : "") + "' data-nsloc='" + E(n[0]) + "'>" + E(n[1]) + " (" + dem(n[0]) + ")</button>"; }).join("") +
            (NSL.an ? "<small class='do'>Đang hiện 400 dòng đầu — còn " + NSL.an + " dòng, gõ ô lọc nhanh để thu hẹp.</small>" : "") +
            (dem("lech") ? "<button type='button' class='sl-nut is-cam' data-nsl='dcall' title='Đồng bộ mọi chỗ lệch: loại / chấm công / nghỉ / làm lại theo hồ sơ; mức lương / chức vụ của hồ sơ theo Quá trình thâm niên — từng người một lần, có lịch sử, phục hồi được'><i class='fas fa-sync-alt' aria-hidden='true'></i><span>Đồng bộ tất cả (" + dem("lech") + " người)</span></button>" : "") +
            "<button type='button' class='sl-nut' data-nsl='lsall'><i class='fas fa-history' aria-hidden='true'></i><span>Lịch sử cập nhật</span></button>" +
            "<small class='mo'>Chỉ nội dung liên quan lương. Cập nhật ghi thẳng ThongTinNhanSu + diễn biến loại + đợt làm việc, có lịch sử và phục hồi." + (NSL.daChi ? " Tháng đang xem ĐÃ CHI TRẢ: bảng lương đã chi giữ nguyên." : "") + "</small></div>";
    }
    function nslGhi(p, xong) {
        goi("ns-luong", p).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
            if (w.showSuccessNotify) w.showSuccessNotify("Đã cập nhật nhân sự (" + (r.SoThayDoi || 0) + " thay đổi, có lịch sử)." + (r.CanhBao ? " " + r.CanhBao : ""));
            if (r.CanhBao) showErrorNotify(r.CanhBao); kho = {}; DUKIEN = {}; if (xong) xong(); mo(dang); }, function (m) { showErrorNotify(m); });
    }
    function moNSL(x, loai) {
        var k = ky(), dau = k.nam + "-" + ("0" + k.thang).slice(-2) + "-01", optLoai = NSL.loai.map(function (l) { return "<option value='" + l.Id + "'>" + E(l.Nhom + " — " + l.Ten) + "</option>"; }).join("");
        var h, nut, tieu;
        if (loai === "them") {
            tieu = "Bổ sung nhân sự vào bảng lương";
            h = "<div class='tbl-ad'><div class='tbl-ad__dk'><label class='rong'>Họ và tên<input class='ns-ten' type='text' autocomplete='off'></label><label>Mã NS<input class='ns-ma' type='text' autocomplete='off'></label>" +
                "<label>Ngày vào<input class='ns-tu' type='date' value='" + dau + "'></label><label class='rong'>Nhóm lương / loại<select class='ns-loai'>" + optLoai + "</select></label>" +
                "<label class='qt-chk'><input class='ns-cc' type='checkbox' checked> Chấm công</label><label class='rong'>Lý do<input class='ns-ly' type='text' autocomplete='off'></label></div>" +
                "<p class='ghichu'>Nhân viên chính thức: sau khi thêm, ghi Mức lương ở sheet Quá trình thâm niên (＋ cạnh tên) — chức vụ, bậc, mức theo Thang bảng lương.</p></div>";
            nut = [["<i class='fas fa-save'></i> Thêm", function ($w) { var p = { HanhDong: "THEM", HoTen: $.trim($w.find(".ns-ten").val()), MaNhanSu: $.trim($w.find(".ns-ma").val()) || null, TuNgay: $w.find(".ns-tu").val(), LoaiNhanVienId: +$w.find(".ns-loai").val(), IsChamCong: $w.find(".ns-cc").prop("checked") ? 1 : 0, LyDo: $.trim($w.find(".ns-ly").val()) || null };
                if (!p.HoTen) { showErrorNotify("Nhập họ tên."); return false; } if (!w.confirm("Bổ sung «" + p.HoTen + "» vào bảng lương từ " + ngayVN(p.TuNgay) + "?")) return false; nslGhi(p); }, "is-xanhd"], ["Đóng"]];
        } else if (loai === "nhom") {
            tieu = "Nhóm lương — " + x.HoTen;
            h = "<div class='tbl-ad'><p>Hiện tại tháng " + k.thang + "/" + k.nam + ": <b>" + E(x.NhomLuong || "—") + "</b> (" + E(x.TenLoai || "—") + (x.LoaiTu ? ", từ " + ngayVN(x.LoaiTu) : "") + "), chấm công: " + (x.IsChamCong ? "có" : "không") + ".</p>" +
                "<div class='tbl-ad__dk'><label>Áp dụng từ ngày<input class='ns-tu' type='date' value='" + dau + "'></label><label class='rong'>Đưa vào<select class='ns-loai'>" + optLoai + "</select></label>" +
                "<label class='qt-chk'><input class='ns-cc' type='checkbox'" + (x.IsChamCong ? " checked" : "") + "> Chấm công (bỏ = đủ công)</label><label class='rong'>Lý do<input class='ns-ly' type='text' autocomplete='off'></label></div>" +
                "<p class='ghichu'>Ghi diễn biến loại từ ngày (tháng sau ngày này tính theo nhóm mới), đợt làm việc đang mở và hồ sơ ThongTinNhanSu (nếu là hiện hành). Tháng đã chi: bảng lương giữ nguyên.</p></div>";
            nut = [["<i class='fas fa-save'></i> Lưu", function ($w) { var p = { HanhDong: "NHOM", NhanSuId: x.NhanSuId, TuNgay: $w.find(".ns-tu").val(), LoaiNhanVienId: +$w.find(".ns-loai").val(), IsChamCong: $w.find(".ns-cc").prop("checked") ? 1 : 0, LyDo: $.trim($w.find(".ns-ly").val()) || null };
                if (!w.confirm("Đưa " + x.HoTen + " vào «" + $w.find(".ns-loai option:selected").text() + "» từ " + ngayVN(p.TuNgay) + "?")) return false; nslGhi(p); }, "is-xanhd"], ["Đóng"]];
        } else {
            var daNghi = !!x.NgayNghi && x.DaNghi;
            tieu = (daNghi ? "Làm lại" : "Nghỉ việc") + " — " + x.HoTen;
            h = "<div class='tbl-ad'><p>" + (x.NgayNghi ? "Ngày nghỉ hiện ghi: <b>" + ngayVN(x.NgayNghi) + "</b>" + (x.LyDoNghi ? " (" + E(x.LyDoNghi) + ")" : "") : "Đang làm" + (x.DotTu ? " từ " + ngayVN(x.DotTu) : "")) + ".</p><div class='tbl-ad__dk'>" +
                (daNghi ? "<label>Làm lại từ ngày<input class='ns-tu' type='date' value='" + dau + "'></label><label class='rong'>Nhóm lương (tuỳ chọn)<select class='ns-loai'><option value=''>giữ như cũ</option>" + optLoai + "</select></label>"
                        : "<label>Ngày nghỉ (ngày làm cuối)<input class='ns-nghi' type='date' value='" + (x.NgayNghi || new Date(k.nam, k.thang, 0).getFullYear() + "-" + ("0" + k.thang).slice(-2) + "-" + new Date(k.nam, k.thang, 0).getDate()) + "'></label>") +
                "<label class='rong'>Lý do<input class='ns-ly' type='text' autocomplete='off'></label></div><p class='ghichu'>Cập nhật đợt làm việc + ThongTinNhanSu (ngày kết thúc, đang làm). Tháng sau ngày nghỉ không tính lương; tháng đã chi giữ nguyên.</p></div>";
            nut = [[daNghi ? "<i class='fas fa-undo'></i> Làm lại" : "<i class='fas fa-user-slash'></i> Ghi nghỉ việc", function ($w) {
                var p = daNghi ? { HanhDong: "LAMLAI", NhanSuId: x.NhanSuId, TuNgay: $w.find(".ns-tu").val(), LoaiNhanVienId: $w.find(".ns-loai").val() ? +$w.find(".ns-loai").val() : null, LyDo: $.trim($w.find(".ns-ly").val()) || null }
                               : { HanhDong: "NGHI", NhanSuId: x.NhanSuId, NgayNghi: $w.find(".ns-nghi").val(), LyDo: $.trim($w.find(".ns-ly").val()) || null };
                if (!w.confirm((daNghi ? "Ghi " + x.HoTen + " làm lại từ " + ngayVN(p.TuNgay) : "Ghi " + x.HoTen + " nghỉ việc từ sau " + ngayVN(p.NgayNghi)) + "?")) return false; nslGhi(p); }, daNghi ? "is-xanhd" : "is-cam"]];
            if (!daNghi && x.NgayNghi) nut.push(["Làm lại / mở đợt mới", function () { moNSL($.extend({}, x, { DaNghi: true }), "tt"); }]);
            nut.push(["Đóng"]);
        }
        var hd = hopThoai(tieu, h, nut, 760);
        if (x && loai === "nhom") hd.$w.find(".ns-loai").val(String(x.LoaiTaiKy || 1));
    }
    function nslDcThamSo(x, z) {   // [02/12] mục đối chiếu → tham số đồng bộ
        if (z.HanhDong === "NHOM") return { HanhDong: "NHOM", NhanSuId: x.NhanSuId, TuNgay: z.Ngay, LoaiNhanVienId: z.Loai, IsChamCong: z.Ma === "CHAMCONG" ? (x.ChamCongHoSo ? 1 : 0) : null, LyDo: "Đồng bộ theo hồ sơ: " + z.ThongBao };
        if (z.HanhDong === "NGHI") return { HanhDong: "NGHI", NhanSuId: x.NhanSuId, NgayNghi: z.Ngay, LyDo: "Đồng bộ theo hồ sơ: " + z.ThongBao };
        if (z.HanhDong === "LAMLAI") return { HanhDong: "LAMLAI", NhanSuId: x.NhanSuId, TuNgay: z.Ngay, LyDo: "Đồng bộ theo hồ sơ: " + z.ThongBao };
        return { HanhDong: "HOSOQT", NhanSuId: x.NhanSuId, LyDo: "Hồ sơ theo Quá trình thâm niên: " + z.ThongBao };
    }
    function nslDongBoTatCa() {
        var ds = []; (NSL.tat || []).forEach(function (x) { var daQT = false; (x.DoiChieu || []).forEach(function (z) { if (z.HanhDong === "HOSOQT") { if (daQT) return; daQT = true; } ds.push([x, z]); }); });
        if (!ds.length || !w.confirm("Đồng bộ " + ds.length + " chỗ lệch giữa hồ sơ ThongTinNhanSu và dữ liệu lương?\n• Loại / chấm công / nghỉ / làm lại → theo hồ sơ\n• Mức lương / chức vụ của hồ sơ → theo Quá trình thâm niên\nMỗi thay đổi lưu lịch sử, phục hồi được.")) return;
        var ok = 0, loi = [], chay = function (i) {
            if (i >= ds.length) { kho = {}; DUKIEN = {}; mo(dang); if (w.showSuccessNotify) w.showSuccessNotify("Đã đồng bộ " + ok + "/" + ds.length + " chỗ lệch."); if (loi.length) showErrorNotify(loi.slice(0, 5).join(" · ")); return; }
            goi("ns-luong", nslDcThamSo(ds[i][0], ds[i][1])).then(function (r) { if (r && r.DemoKhongGhi) { loi.push("Bản demo: không ghi"); return chay(ds.length); } ok++; chay(i + 1); }, function (m) { loi.push(ds[i][0].HoTen + ": " + m); chay(i + 1); });
        }; chay(0);
    }
    function moLsNSL(x) {
        goi("ns-luong-ds", { HanhDong: "LS", NhanSuId: x ? x.NhanSuId : null }).then(function (d) {
            var ls = (d && d.Lan) || [], ten = { NHOM: "Nhóm lương", NGHI: "Nghỉ việc", LAMLAI: "Làm lại", THEM: "Bổ sung" };
            var h = "<div class='tbl-ad'><p>" + (x ? E(x.HoTen) : "Tất cả nhân sự") + " — " + ls.length + " lần cập nhật (mới nhất trên cùng; phục hồi lần mới nhất trước).</p>" + (ls.length ? "<table class='tbl-ad__b'><thead><tr><th>Lúc</th><th>Người</th><th>Nhân sự</th><th>Thao tác</th><th>Chi tiết</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                ls.map(function (l) { return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + E(l.HoTen || "") + "</td><td>" + E(ten[l.HanhDong] || l.HanhDong) + "</td><td>" + E(l.ChiTiet || "") + "</td><td>" + E(l.LyDo || "") + "</td><td>" +
                    (l.DaPhucHoi ? "<i>đã phục hồi</i>" : "<a href='#' data-nsph='" + E(l.LanId) + "'>↺ Phục hồi</a>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='ghichu'>Chưa cập nhật lần nào.</p>") + "</div>";
            var hd = hopThoai("Lịch sử cập nhật nhân sự", h, [["Đóng"]], 1000);
            hd.$w.on("click", "[data-nsph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi lần cập nhật này (trả hồ sơ, diễn biến loại, đợt làm việc về như cũ)?")) return;
                goi("ns-luong", { HanhDong: "PHUCHOI", LanId: this.getAttribute("data-nsph") }).then(function (r) { hd.win.close(); if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi."); kho = {}; DUKIEN = {}; mo(dang); }, function (m) { showErrorNotify(m); }); });
        }, function (m) { showErrorNotify(m); });
    }
    $("#slThan").on("click", "[data-nsdc]", function (e) { e.stopPropagation(); var p = this.getAttribute("data-nsdc").split("|"), x = ve && ve.dong[+p[0]], z = x && (x.DoiChieu || [])[+p[1]]; if (!z) return;
        if (!w.confirm("Đồng bộ cho " + x.HoTen + ":\n" + z.ThongBao + "\n→ " + (z.HanhDong === "HOSOQT" ? "cập nhật hồ sơ theo Quá trình thâm niên" : "cập nhật dữ liệu lương theo hồ sơ") + " (lịch sử, phục hồi được)?")) return; nslGhi(nslDcThamSo(x, z)); });
    var hNsTim = 0;
    $("#slThan").on("input", "[data-nstim]", function () { var v = this.value; clearTimeout(hNsTim); hNsTim = setTimeout(function () { NSL.timGoc = v; NSL.tim = bo(v); giuCuon(function () { mo("nhansu"); });
            setTimeout(function () { var $i = $("#slThan [data-nstim]"); $i.trigger("focus"); var el = $i[0]; if (el && el.setSelectionRange) el.setSelectionRange(v.length, v.length); }, 0); }, 250); });
    $("#slThan").on("click", "[data-nsloc]", function () { NSL.loc = this.getAttribute("data-nsloc"); giuCuon(function () { mo("nhansu"); }); })
        .on("click", "[data-nsl]", function (e) { e.stopPropagation(); var a2 = this.getAttribute("data-nsl"), x = ve && ve.dong[+this.getAttribute("data-nsr")];
            if (a2 === "them") return moNSL(null, "them"); if (a2 === "lsall") return moLsNSL(null); if (a2 === "dcall") return nslDongBoTatCa(); if (!x) return; if (a2 === "ls") return moLsNSL(x); moNSL(x, a2); });
    /* ---------- [02/12] TỶ LỆ TRÍCH NỘP BẢO HIỂM theo giai đoạn (HR_CAUHINH_BAOHIEM) — dùng cho sheet Trích nộp BH + F (Lương chính thức) ---------- */
    var TLBH = { gd: [], rs: [], nam: null };
    function napTLBH(imLang) { return goi("tlbh-ds", { HanhDong: "DS", Nam: ky().nam }).then(function (d) { TLBH = { gd: (d && d.GiaiDoan) || [], rs: (d && d.RaSoat) || [], nam: ky().nam }; if (ve && !imLang) veLai(); return TLBH; }, function () { }); }
    function tl(ngay) {   // tỷ lệ (dạng thập phân) hiệu lực tại ngày (mặc định: cuối tháng đang xem)
        var k = ky(), d = ngay || (k.nam + "-" + ("0" + k.thang).slice(-2) + "-" + ("0" + new Date(k.nam, k.thang, 0).getDate()).slice(-2));
        var g0 = TLBH.gd.filter(function (z) { return z.TuNgay <= d && (!z.DenNgay || z.DenNgay >= d); }).sort(function (a2, b2) { return a2.TuNgay < b2.TuNgay ? 1 : -1; })[0];
        var f = function (v, md) { return (v == null ? md : +v) / 100; };
        var o = g0 ? { xN: f(g0.BhxhNld, 8), xD: f(g0.BhxhDv, 17.5), yN: f(g0.BhytNld, 1.5), yD: f(g0.BhytDv, 3), tN: f(g0.BhtnNld, 1), tD: f(g0.BhtnDv, 1), k: f(g0.KpcdDv, 0), tu: g0.TuNgay }
                   : { xN: .08, xD: .175, yN: .015, yD: .03, tN: .01, tD: .01, k: 0, tu: null };
        o.nld = o.xN + o.yN + o.tN; o.dv = o.xD + o.yD + o.tD; o.tong = o.nld + o.dv; return o;
    }
    function ptTL(v) { return (Math.round(v * 10000) / 100).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + "%"; }
    function moTLBH(g0) {
        var la = !g0, x = g0 || {}, k = ky(), pt = function (v, md) { return String(v == null ? md : +v).replace(".", ","); };
        var o = function (cls, nhan, v) { return "<label>" + nhan + "<input class='" + cls + "' type='text' inputmode='decimal' value='" + E(v) + "'></label>"; };
        var h = "<div class='tbl-ad'><p>" + (la ? "Thêm <b>giai đoạn tỷ lệ mới</b> — giai đoạn trước tự khép đến ngày trước «từ ngày»." : "Sửa giai đoạn từ <b>" + ngayVN(x.TuNgay) + "</b>.") +
            " Tỷ lệ nhập theo % (8 = 8%). Sheet Trích nộp bảo hiểm và cột F (Lương chính thức) tính theo tỷ lệ hiệu lực cuối từng tháng; tháng đã chi giữ nguyên, ô khác tỷ lệ tô đỏ.</p>" +
            "<div class='tbl-ad__dk'><label>Từ ngày<input class='tl-tu' type='date' value='" + E(x.TuNgay || (k.nam + 1) + "-01-01") + "'></label><label>Đến ngày (trống = nay)<input class='tl-den' type='date' value='" + E(x.DenNgay || "") + "'></label></div>" +
            "<table class='tbl-ad__b tl-bang'><thead><tr><th></th><th>BHXH</th><th>BHYT</th><th>BHTN</th><th>KPCĐ</th></tr></thead><tbody>" +
            "<tr><th>Người lao động</th><td>" + o("tl-xn", "", pt(x.BhxhNld, 8)) + "</td><td>" + o("tl-yn", "", pt(x.BhytNld, 1.5)) + "</td><td>" + o("tl-tn", "", pt(x.BhtnNld, 1)) + "</td><td>—</td></tr>" +
            "<tr><th>Đơn vị đóng</th><td>" + o("tl-xd", "", pt(x.BhxhDv, 17.5)) + "</td><td>" + o("tl-yd", "", pt(x.BhytDv, 3)) + "</td><td>" + o("tl-td", "", pt(x.BhtnDv, 1)) + "</td><td>" + o("tl-kd", "", x.KpcdDv == null ? "" : pt(x.KpcdDv, 0)) + "</td></tr></tbody></table>" +
            "<div class='tbl-ad__dk'><label class='rong'>Ghi chú / căn cứ<input class='tl-gc' type='text' value='" + E(x.GhiChu || "") + "'></label><label class='rong'>Lý do sửa<input class='tl-ly' type='text'></label></div></div>";
        var so2 = function ($w, c) { var t = $.trim($w.find(c).val()).replace(",", "."); return t === "" ? null : +t; };
        var nut = [["<i class='fas fa-save'></i> Lưu", function ($w) {
            var p = { HanhDong: "LUU", Id: la ? null : x.Id, TuNgay: $w.find(".tl-tu").val(), DenNgay: $w.find(".tl-den").val() || null, BhxhNld: so2($w, ".tl-xn"), BhxhDv: so2($w, ".tl-xd"), BhytNld: so2($w, ".tl-yn"), BhytDv: so2($w, ".tl-yd"),
                      BhtnNld: so2($w, ".tl-tn"), BhtnDv: so2($w, ".tl-td"), KpcdDv: so2($w, ".tl-kd"), GhiChu: $.trim($w.find(".tl-gc").val()) || null, LyDo: $.trim($w.find(".tl-ly").val()) || null };
            if ([p.BhxhNld, p.BhxhDv, p.BhytNld, p.BhytDv, p.BhtnNld, p.BhtnDv].some(function (v) { return v == null || isNaN(v); })) { showErrorNotify("Nhập đủ 6 tỷ lệ."); return false; }
            if (!w.confirm((la ? "Thêm giai đoạn tỷ lệ từ " : "Lưu giai đoạn tỷ lệ từ ") + ngayVN(p.TuNgay) + ": NLĐ " + (p.BhxhNld + p.BhytNld + p.BhtnNld) + "% · ĐV " + (p.BhxhDv + p.BhytDv + p.BhtnDv) + "%?\nLưu lịch sử — phục hồi được.")) return false;
            goi("tlbh", p).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify("Đã lưu tỷ lệ trích nộp bảo hiểm (có lịch sử)."); if (r.CanhBao) showErrorNotify(r.CanhBao); kho = {}; napTLBH().then(function () { mo(dang); }); }, function (m) { showErrorNotify(m); });
        }, "is-xanhd"]];
        if (!la) nut.push(["Ẩn giai đoạn", function ($w) { if (!w.confirm("Ẩn giai đoạn từ " + ngayVN(x.TuNgay) + "? (giai đoạn trước kéo dài thay thế; phục hồi được)")) return false;
            goi("tlbh", { HanhDong: "XOA", Id: x.Id, LyDo: $.trim($w.find(".tl-ly").val()) || null }).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); kho = {}; napTLBH().then(function () { mo(dang); }); }, function (m) { showErrorNotify(m); }); }, "is-cam"]);
        nut.push(["Đóng"]);
        hopThoai(la ? "Thêm giai đoạn tỷ lệ trích nộp BH" : "Sửa tỷ lệ trích nộp BH", h, nut, 760);
    }
    function moLsTLBH() {
        goi("tlbh-ds", { HanhDong: "LS" }).then(function (d) {
            var ls = (d && d.Lan) || [];
            var h = "<div class='tbl-ad'>" + (ls.length ? "<table class='tbl-ad__b'><thead><tr><th>Lúc</th><th>Người</th><th>Thao tác</th><th>Chi tiết</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                ls.map(function (l) { return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + E(l.ThaoTac) + "</td><td>" + E(l.ChiTiet || "") + "</td><td>" + E(l.LyDo || "") + "</td><td>" +
                    (l.DaPhucHoi ? "<i>đã phục hồi</i>" : "<a href='#' data-tlph='" + E(l.LanId) + "'>↺ Phục hồi</a>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='ghichu'>Chưa sửa lần nào — đang là bản gốc.</p>") + "</div>";
            var hd = hopThoai("Lịch sử tỷ lệ trích nộp BH", h, [["Đóng"]], 900);
            hd.$w.on("click", "[data-tlph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi lần sửa này?")) return;
                goi("tlbh", { HanhDong: "PHUCHOI", LanId: this.getAttribute("data-tlph") }).then(function (r) { hd.win.close(); if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); kho = {}; napTLBH().then(function () { mo(dang); }); }, function (m) { showErrorNotify(m); }); });
        }, function (m) { showErrorNotify(m); });
    }
    /* [03/12] Cấu hình lương tháng: nút thêm + mở hộp thoại sửa của màn cũ (PayrollConfigDialog — tự lưu /PayrollConfig/SaveConfig) */
    function veCHLTren() {
        return "<div class='sl-gd' role='group' aria-label='Cấu hình lương tháng'><button type='button' class='sl-nut' data-chl='them'><i class='fas fa-plus' aria-hidden='true'></i><span>Thêm cấu hình</span></button>" +
            "<small class='mo'>Lương cơ sở / LTTV / ngày công chuẩn / tỷ lệ BH / hệ số OT theo tháng — nguồn tính lương. Nhấp đúp một dòng để sửa.</small></div>";
    }
    function moCHL(id, nam, thang) {
        var k = ky(), $w = $("<div class='sl-chl-win'></div>").appendTo("body");
        var win = $w.kendoWindow({ title: id ? "Sửa cấu hình lương" : "Thêm cấu hình lương", modal: true, width: "min(920px, 96vw)", visible: false, actions: ["Close"],
            close: function () { setTimeout(function () { win.destroy(); $w.remove(); kho = {}; mo(dang); }, 0); } }).data("kendoWindow");
        win.refresh({ url: "/PayrollConfig/PayrollConfigDialog", type: "GET", data: { id: id || "", nam: nam || k.nam, thang: thang == null ? k.thang : thang } });
        win.center().open();
    }
    $("#slThan").on("click", "[data-chl]", function () { moCHL(null); });
    function veTLBHTren() {
        var rs = TLBH.rs || [];
        return "<div class='sl-gd' role='group' aria-label='Tỷ lệ trích nộp BH'><button type='button' class='sl-nut' data-tl='them'><i class='fas fa-plus' aria-hidden='true'></i><span>Giai đoạn mới</span></button>" +
            "<button type='button' class='sl-nut' data-tl='ls'><i class='fas fa-history' aria-hidden='true'></i><span>Lịch sử</span></button>" +
            "<small class='mo'>Rà soát số thực tế " + (TLBH.nam || "") + ": " + (rs.length ? rs.map(function (r) { var ok = r.DungTach === r.SoDong && r.DungTong === r.SoDong; return "T" + r.Thang + " " + (ok ? "✓" : "⚠ " + (r.SoDong - Math.min(r.DungTach, r.DungTong)) + " lệch") + (r.DaChi ? "🔒" : ""); }).join(" · ") : "chưa có số liệu") +
            ". Nhấp đúp một giai đoạn để sửa.</small>" + (rs.some(function (r) { return r.Lech; }) ? "<small class='do'>Lệch: " + E(rs.filter(function (r) { return r.Lech; }).map(function (r) { return "T" + r.Thang + ": " + r.Lech; }).join(" | ")) + "</small>" : "") + "</div>";
    }
    $("#slThan").on("click", "[data-tl]", function () { if (this.getAttribute("data-tl") === "them") moTLBH(null); else moLsTLBH(); });
    var NK = { th: [], tong: 0, loc: "", caNam: false };    var NK = { th: [], tong: 0, loc: "", caNam: false };
    var NK_TEN = { SL_O: "Sửa ô Sổ lương", BL_KP: "Khắc phục ghi bảng lương", LK: "Lương khoán (sheet CTV)", QT_THEM: "Thêm dòng / đổi vị trí — Quá trình thâm niên", QT_CB: "Lương CB — Quá trình thâm niên",
        QT_BAC: "Xếp bậc", QT_HL: "Đổi hiệu lực diễn biến lương", DONGBO: "Đồng bộ quá trình ↔ khoán ↔ hồ sơ", TBL: "Lan đổi Thang bảng lương", TBL_DN: "Định nghĩa thang / chức danh",
        TBL_GD: "Giai đoạn thang", HOSO: "Hồ sơ nhân sự", KY: "Kỳ chi trả", TTDUYET: "Trạng thái dòng bảng lương", DC: "Điều chỉnh bảng lương", NGOAI: "⚠ Sửa NGOÀI nhật ký (job / tính lương — không có bản gốc)" };
    /* [06/12] Lương → chi phí dự án: dải 12 tháng (trạng thái ghi nhận) + tóm tắt tháng + nút Ghi nhận / Đối chiếu nội suy / Lịch sử / Tự động */
    var CPDA = { ct: {}, ds: {} }, CPDA_TT = { UOCTINH: ["Ước tính", "is-cam"], TAMTINH: ["Tạm tính", ""], DACHI: ["Đã chi 🔒", "is-xanhd"] };
    function veCPDATren() {
        var k = ky(), tt = (CPDA.ct && CPDA.ct.TomTat) || {}, ds = (CPDA.ds && CPDA.ds.Dong) || [], ch = (CPDA.ds && CPDA.ds.CauHinh) || {}, n0c = function (v) { return Math.round(so(v)).toLocaleString("vi-VN"); };
        var dai = "<span class='tv-thang' role='group' aria-label='Trạng thái ghi nhận theo tháng'>" + ds.map(function (z) { var t = CPDA_TT[z.TrangThai];
            return "<button type='button' class='sl-nut tv-th" + (z.Thang === k.thang ? " is-xanhd" : "") + (t ? "" : " is-rong") + "' data-cpthang='" + z.Thang + "' title='" + E("Tháng " + z.Thang + " · bảng lương: " + z.BangLuong +
                (t ? " · ghi nhận: " + t[0] + (z.CoNoiSuy && z.TrangThai !== "UOCTINH" ? " (có nội suy)" : "") + " · vào dự án " + n0c(z.TongDuAn) + " đ" + (z.SoLan ? " · " + z.SoLan + " lần ghi" : "") : z.DaQua ? " · chưa ghi nhận" : " · tháng chưa qua")) + "'>T" + z.Thang + (t ? "<b>" + E(t[0].charAt(0)) + (z.CoNoiSuy && z.TrangThai !== "UOCTINH" ? "*" : "") + "</b>" : "") + "</button>"; }).join("") + "</span>";
        var dq = new Date(k.nam, k.thang, 0) < new Date(new Date().getFullYear(), new Date().getMonth(), new Date().getDate()), cu = CPDA_TT[tt.TrangThaiCu];
        var tom = "<span class='mo'>Tháng " + k.thang + "/" + k.nam + ": tính lại <b>" + n0c(tt.TongDuAn) + " đ</b> vào dự án" + (tt.TrangThai ? " (" + E((CPDA_TT[tt.TrangThai] || [tt.TrangThai])[0]) + (tt.ThangDonGia ? ", đơn giá giờ " + E(tt.ThangDonGia) : "") + ")" : "") +
            " · đang ghi nhận: " + (cu ? "<b>" + n0c(tt.TongDuAnCu) + " đ</b> — " + E(cu[0]) : "chưa ghi") + " · không vào dự án (bench) " + n0c(tt.TongBench) + " đ</span>";
        var khoa = tt.TrangThaiCu === "DACHI";
        return "<div class='sl-gd' role='group' aria-label='Lương → chi phí dự án'>" + dai +
            "<button type='button' class='sl-nut is-xanhd' data-cpda='ghi'" + (!dq || khoa ? " disabled" : "") + " title='" + E(khoa ? "Tháng đã chi — đã khoá, không đổi số" : !dq ? "Tháng chưa kết thúc — xem số ước tính ở Chi phí dự án" : "Ghi số tính lại vào chi phí dự án (lưu lịch sử bản cũ)") + "'><i class='fas fa-file-import' aria-hidden='true'></i><span>Ghi nhận tháng</span></button>" +
            "<button type='button' class='sl-nut' data-cpda='thu' title='Ước tính (giờ × đơn giá giờ tháng trước) so với số thật của tháng — kiểm độ chính xác nội suy'><i class='fas fa-balance-scale' aria-hidden='true'></i><span>Đối chiếu nội suy</span></button>" +
            "<button type='button' class='sl-nut' data-cpda='ls'><i class='fas fa-history' aria-hidden='true'></i><span>Lịch sử · phục hồi</span></button>" +
            "<button type='button' class='sl-nut' data-cpda='td' title='Tự ghi nhận các tháng đã qua mỗi ngày (ước tính khi chưa có bảng lương, khoá khi đã chi)'><i class='fas fa-robot' aria-hidden='true'></i><span>Tự động: " + (ch.Bat ? "bật" : "tắt") + (ch.TuThang ? " · từ " + E(ch.TuThang) : "") + "</span></button>" +
            "<button type='button' class='sl-nut' data-cpda='ng' title='Chi tiết theo người (giờ, đơn giá giờ, chi phí, nguồn)'><i class='fas fa-users' aria-hidden='true'></i><span>Theo người</span></button>" +
            "<small class='mo'>" + tom + " Số đang ghi nhận là số Chi phí dự án / P&L / Điều hành dùng. Ước tính chỉ tính nhân viên bảng lương chính thức (CTV / khoán / thời vụ đã vào chi phí ở nguồn riêng).</small></div>";
    }
    function cpdaTai() { kho = {}; giuCuon(function () { mo("cpda"); }); }
    $(document).on("click", "#slThan [data-cpthang]", function () { var m = +this.getAttribute("data-cpthang"); if (m !== ky().thang) $("#slThang").val(m).trigger("change"); });
    $("#slThan").on("click", "[data-cpda]", function () {
        var lenh = this.getAttribute("data-cpda"), k = ky(), n0c = function (v) { return v == null ? "" : Math.round(so(v)).toLocaleString("vi-VN"); };
        if (lenh === "ghi") {
            var ly = w.prompt("Ghi nhận lương vào chi phí dự án tháng " + k.thang + "/" + k.nam + ".\nLý do (không bắt buộc):", ""); if (ly === null) return;
            return goi("cpda", { HanhDong: "GHI", LyDo: ly }).then(function (r) { var t = (r && r.TomTat) || {};
                showSuccessNotify({ GHI: "Đã ghi nhận", KHOA: "Đã khoá (tháng đã chi)", KHONGDOI: "Không có thay đổi", DAKHOA: "Tháng đã khoá — giữ nguyên" }[t.KetQua] || "Xong"); cpdaTai(); }, function (m) { showErrorNotify(m); });
        }
        if (lenh === "thu") return goi("cpda-ds", { HanhDong: "THU" }).then(function (d) {
            var t = (d && d.TomTat) || {}, ds = (d && d.DuAn) || [], uoc = so(t.TongUocTinh), thuc = so(t.TongThucBangLuong);
            var h = "<p class='ghichu'>Ước tính = giờ công dự án tháng " + k.thang + " × đơn giá giờ tháng " + E(t.ThangDonGia || "trước") + " (nhân viên bảng lương chính thức). Số thật = phân bổ bảng lương tháng " + k.thang +
                " (phần lương, chưa gồm tạm ứng dự án N). Tổng: ước tính <b>" + n0c(uoc) + " đ</b> · thật <b>" + n0c(thuc) + " đ</b>" + (thuc ? " · lệch <b>" + (Math.round((uoc - thuc) / thuc * 1000) / 10).toLocaleString("vi-VN") + "%</b>" : "") + ".</p>" +
                "<table class='tbl-ad__b'><thead><tr><th>Dự án</th><th>Giờ (ước)</th><th>Ước tính</th><th>Giờ (thật)</th><th>Thật</th><th>Lệch</th></tr></thead><tbody>" +
                ds.map(function (x) { return "<tr><td>" + E((x.MaDuAn || "—") + " — " + (x.TenDuAn || "")) + "</td><td>" + n0c(x.GioUoc) + "</td><td>" + n0c(x.UocTinh) + "</td><td>" + n0c(x.GioThuc) + "</td><td>" + n0c(x.Thuc) + "</td><td>" + n0c(so(x.UocTinh) - so(x.Thuc)) + "</td></tr>"; }).join("") +
                "</tbody></table>";
            hopThoai("Đối chiếu nội suy — tháng " + k.thang + "/" + k.nam, h, [["Đóng"]], 980);
        }, function (m) { showErrorNotify(m); });
        if (lenh === "ls") return goi("cpda-ds", { HanhDong: "LS", Thang: null }).then(function (d) {
            var ls = (d && d.Dong) || [], ten = function (v) { return v ? (CPDA_TT[v] || [v])[0] : "chưa ghi"; };
            var h = "<div class='tbl-ad'>" + (ls.length ? "<table class='tbl-ad__b'><thead><tr><th>Tháng</th><th>Lần</th><th>Lúc</th><th>Người</th><th>Thao tác</th><th>Trạng thái</th><th>Vào dự án (cũ → mới)</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                ls.map(function (l) { return "<tr><td>" + l.Thang + "/" + l.Nam + "</td><td>" + l.LanGhi + "</td><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + E(l.HanhDong) + "</td><td>" + E(ten(l.TrangThaiCu) + " → " + ten(l.TrangThai)) +
                    "</td><td>" + n0c(l.TongDuAnCu) + " → " + n0c(l.TongDuAn) + "</td><td>" + E(l.LyDo || "") + "</td><td>" + (l.CoBanCu ? "<a href='#' data-cpph='" + l.Id + "' title='Trả về số trước lần ghi này'>↺ Phục hồi</a>" : "") + "</td></tr>"; }).join("") +
                "</tbody></table>" : "<p class='ghichu'>Năm " + k.nam + " chưa ghi nhận lần nào.</p>") + "</div>";
            var hd = hopThoai("Lịch sử ghi nhận lương → chi phí dự án năm " + k.nam, h, [["Đóng"]], 1100);
            hd.$w.on("click", "[data-cpph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi số TRƯỚC lần ghi này? (tháng đã chi không phục hồi được)")) return;
                goi("cpda", { HanhDong: "PHUCHOI", Id: +this.getAttribute("data-cpph") }).then(function () { hd.win.close(); showSuccessNotify("Đã phục hồi"); cpdaTai(); }, function (m) { showErrorNotify(m); }); });
        }, function (m) { showErrorNotify(m); });
        if (lenh === "ng") {
            var ng = (CPDA.ct && CPDA.ct.Nguoi) || [], NG = { BANGLUONG: "Bảng lương", KHOAN: "Lương khoán", UOCTINH: "Ước tính", TAMUNG_DA: "Tạm ứng dự án (N)", CHINHLY: "Chỉnh lý gắn dự án", KHOAN_DUAN: "Khoán gắn dự án", KHONG_CO: "Chưa có lương" };
            var h = "<table class='tbl-ad__b'><thead><tr><th>Họ tên</th><th>Dự án</th><th>Loại</th><th>Giờ</th><th>Đơn giá giờ</th><th>Chi phí</th><th>Nguồn</th></tr></thead><tbody>" +
                ng.map(function (x) { return "<tr><td>" + E(x.HoTen || "") + "</td><td>" + E(x.MaDuAn || (x.Loai === "DUAN" ? "" : "—")) + "</td><td>" + E(x.Loai === "DUAN" ? "Dự án" : "Không vào dự án") + "</td><td>" + n0c(x.SoGio) + "</td><td>" + n0c(x.DonGiaGio) + "</td><td>" + n0c(x.ChiPhi) + "</td><td>" + E(NG[x.Nguon] || x.Nguon || "") + "</td></tr>"; }).join("") +
                "</tbody></table>";
            return hopThoai("Theo người — tháng " + k.thang + "/" + k.nam + " (số tính lại)", h, [["Đóng"]], 1000);
        }
        if (lenh === "td") {
            var ch = (CPDA.ds && CPDA.ds.CauHinh) || {};
            var h2 = "<div class='tbl-ad'><p class='ghichu'>Mỗi ngày hệ thống tự ghi nhận các tháng đã qua (từ tháng chọn dưới đây): chưa có bảng lương → ước tính; có bảng lương chưa chi → tạm tính, tự cập nhật; đã chi → số thật và khoá. Mọi lần đổi số có lịch sử.</p>" +
                "<label class='d-flex align-items-center' style='gap:8px;min-height:41px'><input type='checkbox' id='cpdaBat'" + (ch.Bat ? " checked" : "") + "> Bật tự động</label>" +
                "<label class='d-flex align-items-center' style='gap:8px;min-height:41px'>Từ tháng <input type='month' id='cpdaTu' class='form-control' style='max-width:220px' value='" + E(ch.TuThang || "") + "'></label>" +
                (ch.NgayChay ? "<p class='ghichu'>Lần tự chạy gần nhất: " + E(ch.NgayChay) + "</p>" : "") + "</div>";
            return hopThoai("Tự động ghi nhận lương → chi phí dự án", h2, [["Lưu", function ($w) {
                goi("cpda", { HanhDong: "CAUHINH", Bat: $w.find("#cpdaBat").is(":checked") ? 1 : 0, TuThang: ($w.find("#cpdaTu").val() || "").slice(0, 7) || null }).then(function () { showSuccessNotify("Đã lưu"); cpdaTai(); }, function (m) { showErrorNotify(m); });
            }, "is-xanhd"], ["Lưu + chạy ngay", function ($w) {
                goi("cpda", { HanhDong: "CAUHINH", Bat: $w.find("#cpdaBat").is(":checked") ? 1 : 0, TuThang: ($w.find("#cpdaTu").val() || "").slice(0, 7) || null })
                    .then(function () { return goi("cpda", { HanhDong: "TUDONG", Ep: 1 }); })
                    .then(function (r) { var l = (r && r.Dong) || [], doi = l.filter(function (x) { return x.KetQua === "GHI" || x.KetQua === "KHOA"; }).length, loi = l.filter(function (x) { return x.KetQua === "LOI"; });
                        if (loi.length) showErrorNotify("Lỗi tháng " + loi.map(function (x) { return x.Thang + "/" + x.Nam + ": " + x.Loi; }).join("; "));
                        showSuccessNotify("Đã chạy " + l.length + " tháng, " + doi + " tháng đổi số / khoá"); cpdaTai(); }, function (m) { showErrorNotify(m); });
            }], ["Đóng"]], 620);
        }
    });
    function veNhatKyLoc() {
        var tong = NK.th.reduce(function (a2, z) { return a2 + (+z.SoDong || 0); }, 0);
        return "<div class='sl-gd' role='group' aria-label='Lọc nhật ký'><label><input type='checkbox' data-nk='canam'" + (NK.caNam ? " checked" : "") + "> Cả năm " + ky().nam + "</label>" +
            "<button type='button' class='sl-nut" + (!NK.loc ? " is-xanhd" : "") + "' data-nkloc=''>Tất cả (" + tong + ")</button>" +
            NK.th.map(function (z) { return "<button type='button' class='sl-nut" + (NK.loc === z.Nguon ? " is-xanhd" : "") + (z.Nguon === "NGOAI" ? " is-cam" : "") + "' data-nkloc='" + E(z.Nguon) + "' title='" + E((z.ChuaPhucHoi || 0) + " lần còn hiệu lực" + (z.KhongBanGoc ? " · " + z.KhongBanGoc + " nhóm không có bản gốc" : "")) + "'>" + E(NK_TEN[z.Nguon] || z.Nguon) + " (" + z.SoDong + ")</button>"; }).join("") +
            "<small class='mo'>Gom mọi lịch sử thay đổi dữ liệu lương. Dòng đỏ = sửa ngoài nhật ký (không có bản gốc) → cần soát với bản sao lưu / file đã chi. Phục hồi tại chức năng ghi ở cột «Phục hồi ở».</small></div>";
    }
    $("#slThan").on("click", "[data-nkloc]", function () { NK.loc = this.getAttribute("data-nkloc"); giuCuon(function () { mo("nhatky"); }); })
        .on("change", "[data-nk='canam']", function () { NK.caNam = this.checked; NK.loc = ""; kho = {}; mo("nhatky"); });
    /* [02/12] ĐỊNH NGHĨA THANG trên sheet: thêm vị trí việc làm / sửa mã, tên, thứ tự, số bậc, % tăng từ bậc 3, chức danh áp dụng — tên gợi ý từ
       danh mục chức danh (DM_CHUCDANH), chức danh áp dụng = danh mục chức vụ (DM_CHUCVU); lưu lịch sử từng trường, phục hồi theo lần.
       % TĂNG TỪ BẬC 2: bậc 2 = Bậc 1 × (1 + %); bậc n = bậc n−1 × (1 + %) (trừ thang có % tăng riêng từ bậc 3). Sửa Bậc 1 / % tăng của dòng có sẵn: sửa ô trên sheet (lan đổi bảng lương). */
    function moDinhNghia(x, tieuDiem) {
        var g0 = gdDangXem(), ngay = g0 ? g0.TuNgay : ngayKy();
        goi("tbl-dn-goiy", { HanhDong: "GOIY", TuNgay: ngay }).then(function (gy) {
            gy = gy || {}; var id = x ? String(x.VTVLId || "").toLowerCase() : "", v = (gy.VTVL || []).filter(function (z) { return String(z.VTVLId).toLowerCase() === id; })[0] || null, moi = !v;
            var pt = function (n) { return n == null || n === "" ? "" : String(Math.round(+n * 10000) / 100).replace(".", ","); };
            var h = "<div class='tbl-ad'><p>" + (moi ? "Định nghĩa <b>vị trí việc làm mới</b> trong thang bảng lương — áp dụng từ ngày (giai đoạn đang xem: " + ngayVN(ngay) + ")." : "Cập nhật vị trí <b>" + E(v.TenVTVL) + "</b> (" + E(v.MaVTVL) + ") — " + (v.SoQuaTrinh || 0) + " dòng quá trình đang dùng.") +
                " Tên gợi ý từ <b>danh mục chức danh</b>; chức danh áp dụng chọn từ <b>danh mục chức vụ</b>. Mọi thay đổi lưu lịch sử, phục hồi được.</p>" +
                "<div class='tbl-ad__dk'><label>Mã vị trí<input class='dn-ma' type='text' maxlength='50' autocomplete='off' value='" + E(v ? v.MaVTVL : "") + "'></label>" +
                "<label class='rong'>Vị trí việc làm<input class='dn-ten' type='text' list='dnDsCd' autocomplete='off' value='" + E(v ? v.TenVTVL : "") + "'></label>" +
                "<label>Thứ tự<input class='dn-tt' type='text' inputmode='numeric' value='" + E(v ? v.ThuTu : ((gy.VTVL || []).length + 1)) + "'></label>" +
                (moi ? "<label>Áp dụng từ ngày<input class='dn-ngay' type='date' value='" + E(String(ngay).slice(0, 10)) + "'></label>" +
                       "<label>Hệ số Bậc 1<input class='dn-b1' type='text' inputmode='decimal' placeholder='vd 1,05'></label>" +
                       "<label>% tăng từ bậc 2<input class='dn-tang' type='text' inputmode='decimal' placeholder='vd 5'></label>"
                     : "<label>Hệ số Bậc 1<input type='text' readonly value='" + E(String(v.Bac1 == null ? "" : +v.Bac1).replace(".", ",")) + "' title='Sửa ô «Bậc 1» trên sheet (lan đổi sang bảng lương)'></label>" +
                       "<label>% tăng từ bậc 2<input type='text' readonly value='" + pt(v.MucTangMoiBac) + "%' title='Sửa ô «% tăng từ bậc 2» trên sheet (lan đổi sang bảng lương)'></label>") +
                "<label>% tăng từ bậc 3 (nếu khác)<input class='dn-t3' type='text' inputmode='decimal' value='" + (v ? pt(v.MucTangTuBac3) : "") + "' placeholder='để trống = như bậc 2'></label>" +
                "<label>Số bậc<input class='dn-sobac' type='text' inputmode='numeric' value='" + E(v ? v.SoBacLuong : 9) + "'></label>" +
                "<label>Số năm xét nâng bậc<input class='dn-nam' type='text' inputmode='numeric' value='" + E(v && v.SoNamXetNangBac != null ? v.SoNamXetNangBac : 3) + "'></label>" +
                "<label class='rong'>Ghi chú<input class='dn-gc' type='text' autocomplete='off' value='" + E(v && v.GhiChu || "") + "'></label>" +
                "<label class='rong'>Lý do / căn cứ<input class='dn-ly' type='text' autocomplete='off' placeholder='vd: bổ sung vị trí kế toán theo quyết định …'></label></div>" +
                "<datalist id='dnDsCd'>" + (function () { var co = {}, o = [];   // gợi ý tên: danh mục chức danh → chức vụ → vị trí đã có
                    (gy.ChucDanh || []).map(function (d) { return [d.TenGoi, "chức danh" + (d.Ma ? " · " + d.Ma : "")]; }).concat((gy.ChucVu || []).map(function (c) { return [c.TenChucVu, "chức vụ"]; }))
                        .forEach(function (z) { var k2 = bo(z[0]); if (!z[0] || co[k2]) return; co[k2] = 1; o.push("<option value='" + E(z[0]) + "'>" + E(z[1]) + "</option>"); }); return o.join(""); })() + "</datalist>" +
                "<h4>Bảng hệ số theo bậc <small>(xem trước — cùng công thức máy chủ fn_HR_HeSoThang)</small></h4><div class='dn-xem'></div>" +   /* [03/12] mẫu Figma 19 */
                "<h4>Chức danh áp dụng <small>(danh mục chức vụ — mỗi chức danh thuộc một thang; chọn chức danh đang ở thang khác sẽ chuyển sang thang này) · <a href='/ViTriViecLam' target='_blank' rel='noopener' title='Màn Vị trí việc làm & nhân sự — tab «Thang lương» cùng dữ liệu'>Xem ở Vị trí việc làm ↗</a></small></h4>" +
                "<label class='sl-cdmap__tim'><i class='fas fa-search' aria-hidden='true'></i><input type='search' class='dn-loc' placeholder='Lọc chức danh…' aria-label='Lọc chức danh'></label><div class='sl-cdmap__ds dn-cv'>" +
                (gy.ChucVu || []).map(function (c) { var cua = id && String(c.VTVLId || "").toLowerCase() === id;
                    return "<label class='sl-cdmap__dong' data-ten='" + E(bo(c.TenChucVu)) + "'><input type='checkbox' value='" + E(c.ChucVuId) + "'" + (cua ? " checked" : "") + "><span>" + E(c.TenChucVu) + "</span><small>" + (c.SoNhanSu ? c.SoNhanSu + " nhân sự · " : "") + (cua ? "thang này" : c.TenVTVL ? "đang ở: " + E(c.TenVTVL) : "chưa gắn") + "</small></label>"; }).join("") + "</div></div>";
            var so = function (t, laPt) { t = $.trim(t || "").replace("%", "").replace(",", "."); if (t === "") return null; var n = Number(t); return isFinite(n) ? (laPt ? n / 100 : n) : NaN; };
            var nut = [["<i class='fas fa-save'></i> " + (moi ? "Thêm vị trí" : "Lưu thay đổi"), function ($w) {
                var p = { HanhDong: "LUU", VTVLId: moi ? null : v.VTVLId, MaVTVL: $.trim($w.find(".dn-ma").val()), TenVTVL: $.trim($w.find(".dn-ten").val()), ThuTu: +$w.find(".dn-tt").val() || null,
                          SoBacLuong: +$w.find(".dn-sobac").val() || null, SoNamXetNangBac: +$w.find(".dn-nam").val() || null, GhiChu: $.trim($w.find(".dn-gc").val()) || null,
                          MucTangTuBac3: so($w.find(".dn-t3").val(), 1), TuNgay: moi ? $w.find(".dn-ngay").val() : String(ngay).slice(0, 10), LyDo: $.trim($w.find(".dn-ly").val()) || null,
                          ChucVuIds: $w.find(".dn-cv input:checked").map(function () { return this.value; }).get() };
                if (moi) { p.Bac1 = so($w.find(".dn-b1").val()); p.MucTangMoiBac = so($w.find(".dn-tang").val(), 1); }
                if (!p.MaVTVL || !p.TenVTVL) { showErrorNotify("Nhập mã và tên vị trí việc làm."); return false; }
                if ([p.MucTangTuBac3, p.Bac1, p.MucTangMoiBac].some(function (n) { return typeof n === "number" && isNaN(n); })) { showErrorNotify("Giá trị số không hợp lệ."); return false; }
                if (moi && (!p.Bac1 || p.MucTangMoiBac == null)) { showErrorNotify("Vị trí mới cần hệ số Bậc 1 và % tăng từ bậc 2."); return false; }
                if (!w.confirm((moi ? "Thêm vị trí «" + p.TenVTVL + "» vào thang bảng lương" : "Lưu thay đổi định nghĩa thang «" + p.TenVTVL + "»") + " (" + p.ChucVuIds.length + " chức danh áp dụng)?\nLưu lịch sử — phục hồi được.")) return false;
                goi("tbl-dn", p).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                    hd.win.close(); kho = {}; GD_DS = []; if (w.showSuccessNotify) w.showSuccessNotify((moi ? "Đã thêm vị trí vào thang" : "Đã lưu định nghĩa thang") + " (" + (r.SoThayDoi || 0) + " thay đổi, có lịch sử)."); mo(dang); }, function (m) { showErrorNotify(m); });
                return false;
            }, "is-xanhd"]];
            if (!moi) { nut.push(["<i class='fas fa-history'></i> Lịch sử", function () { lichSuDinhNghia(v); return false; }]);
                nut.push(["Ẩn vị trí", function ($w) { if (!w.confirm("Ẩn vị trí «" + v.TenVTVL + "» khỏi thang? (chỉ được khi không còn chức danh gắn và không có quá trình đang dùng)")) return false;
                    goi("tbl-dn", { HanhDong: "XOA", VTVLId: v.VTVLId, LyDo: $.trim($w.find(".dn-ly").val()) || null }).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                        hd.win.close(); kho = {}; GD_DS = []; if (w.showSuccessNotify) w.showSuccessNotify("Đã ẩn vị trí (phục hồi được ở Lịch sử định nghĩa)."); mo(dang); }, function (m) { showErrorNotify(m); }); return false; }, "is-cam"]); }
            nut.push(["Đóng"]);
            var hd = hopThoai(moi ? "Thêm vị trí việc làm — Thang bảng lương" : "Định nghĩa thang — " + v.TenVTVL, h, nut, 900);
            // [03/12] mẫu 19: xem trước hệ số bậc 1…n theo Bậc 1, % tăng từ bậc 2, % từ bậc 3 (nếu khác), số bậc — cập nhật khi gõ
            var xemHs = function () {
                var $w = hd.$w, lay = function (sel, laPt) { var t = $.trim(($w.find(sel).val() || "").replace("%", "").replace(",", ".")); if (t === "") return null; var n = Number(t); return isFinite(n) ? (laPt ? n / 100 : n) : null; };
                var b1 = moi ? lay(".dn-b1") : (v && v.Bac1 != null ? +v.Bac1 : null), t2 = moi ? lay(".dn-tang", true) : (v ? +v.MucTangMoiBac : null), t3 = lay(".dn-t3", true), sb = Math.max(1, Math.min(30, Math.round(lay(".dn-sobac") || 9)));
                if (b1 == null || t2 == null) { $w.find(".dn-xem").html("<p class='ghichu'>Nhập hệ số Bậc 1 và % tăng từ bậc 2 để xem bảng hệ số.</p>"); return; }
                var hs = function (b) { return b <= 2 || t3 == null ? b1 * Math.pow(1 + t2, b - 1) : b1 * (1 + t2) * Math.pow(1 + t3, b - 2); };
                var cot = []; for (var i = 1; i <= sb; i++) cot.push(i);
                $w.find(".dn-xem").html("<div class='dn-xem__cuon' style='overflow-x:auto;max-width:100%'><table class='tbl-ad__b dn-xem__b'><thead><tr><th>Bậc</th>" + cot.map(function (i) { return "<th>" + i + "</th>"; }).join("") + "</tr></thead><tbody><tr><td>Hệ số</td>" +
                    cot.map(function (i) { return "<td class='n'>" + (Math.round(hs(i) * 10000) / 10000).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 4 }) + "</td>"; }).join("") + "</tr></tbody></table></div>");
            };
            if (!document.getElementById("dnXemCss")) $("<style id='dnXemCss'>.dn-xem__b,.dn-xem__b thead,.dn-xem__b tr,.dn-xem__b th,.dn-xem__b td{position:static!important;top:auto!important;transform:none!important}.dn-xem__b{width:auto;min-width:100%}.dn-xem__b th,.dn-xem__b td{white-space:nowrap}</style>").appendTo("head");   // bảng xem trước không ghim (sticky) đè chữ khi cuộn hộp
            hd.$w.on("input", ".dn-b1, .dn-tang, .dn-t3, .dn-sobac", xemHs); xemHs();
            hd.$w.on("input", ".dn-loc", function () { var q = bo(this.value); hd.$w.find(".dn-cv .sl-cdmap__dong").each(function () { this.hidden = q && this.getAttribute("data-ten").indexOf(q) < 0; }); });
            setTimeout(function () { hd.$w.find(tieuDiem === "cv" ? ".dn-loc" : moi ? ".dn-ma" : ".dn-ten").trigger("focus"); }, 50);
        }, function (m) { showErrorNotify(m); });
    }
    function lichSuDinhNghia(v) {
        goi("tbl-dn-goiy", { HanhDong: "DS", VTVLId: v ? v.VTVLId : null }).then(function (d) {
            var ds = (d && d.Lan) || [];
            var h = "<div class='tbl-ad'><p>" + (v ? "Vị trí «<b>" + E(v.TenVTVL) + "</b>»" : "Toàn bộ thang") + " — " + ds.length + " lần thêm / sửa định nghĩa (mới nhất trên cùng).</p>" + (ds.length ? "<table class='tbl-ad__b'><thead><tr><th>Lúc</th><th>Người</th><th>Vị trí</th><th>Thay đổi</th><th>Lý do</th><th></th></tr></thead><tbody>" +
                ds.map(function (l) { return "<tr" + (l.DaPhucHoi ? " class='mo'" : "") + "><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + E((l.MaVTVL || "") + (l.TenVTVL ? " — " + l.TenVTVL : "")) + "</td><td>" + E(l.ChiTiet || "") + "</td><td>" + E(l.LyDo || "") + "</td><td>" +
                    (l.DaPhucHoi ? "<i>đã phục hồi</i>" : "<a href='#' data-dnph='" + E(l.LanId) + "'>↺ Phục hồi</a>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='ghichu'>Chưa có lần nào.</p>") + "</div>";
            var hd = hopThoai("Lịch sử định nghĩa thang bảng lương", h, [["Đóng"]], 980);
            hd.$w.on("click", "[data-dnph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi lần này (trả mọi trường / chức danh / thêm / ẩn về như cũ)?")) return;
                goi("tbl-dn", { HanhDong: "PHUCHOI", LanId: this.getAttribute("data-dnph") }).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                    hd.win.close(); kho = {}; GD_DS = []; if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi."); mo(dang); }, function (m) { showErrorNotify(m); }); });
        }, function (m) { showErrorNotify(m); });
    }
    function denKy(ngay) { var d = String(ngay).slice(0, 10).split("-"); $("#slNam").val(+d[0]); $("#slThang").val(+d[1]).trigger("change"); }
    function saoChepGiaiDoan() {
        var g0 = gdDangXem(), k = ky(), macDinh = "01/01/" + (k.nam + 1);
        var h = "<div class='tbl-ad'><p>Sao chép thang bảng lương của giai đoạn <b>" + (g0 ? ngayVN(g0.TuNgay) + " – " + (g0.DenNgay ? ngayVN(g0.DenNgay) : "nay") : "—") + "</b> (mọi vị trí việc làm: Bậc 1, % tăng từ bậc 2, % tăng từ bậc 3, số bậc) sang giai đoạn mới. Giai đoạn trước tự khép ngày; sau đó sửa Bậc 1 / % tăng trên sheet tại tháng thuộc giai đoạn mới.</p>" +
            "<div class='tbl-ad__dk'><label>Áp dụng từ ngày<input type='text' class='gd-ngay' value='" + macDinh + "'></label><label class='tbl-ad__ly'>Căn cứ / lý do (bắt buộc)<input type='text' class='gd-ly' maxlength='450' placeholder='VD: Nghị định … về lương tối thiểu vùng; quyết định … ban hành thang lương'></label></div>" +
            "<p class='mo'>Mức lương tối thiểu của giai đoạn mới lấy theo sheet «Mức lương cơ sở» tại ngày áp dụng — cập nhật ở đó nếu Nhà nước thay đổi.</p></div>";
        hopThoai("Sao chép thang bảng lương sang giai đoạn mới", h, [["<i class='fas fa-copy' aria-hidden='true'></i> Sao chép", function ($w, win) {
            var iso = ngayISO($w.find(".gd-ngay").val()), ly = $.trim($w.find(".gd-ly").val());
            if (!iso) { showErrorNotify("Ngày áp dụng không hợp lệ (dd/mm/yyyy)."); return false; } if (!ly) { showErrorNotify("Nhập căn cứ / lý do."); return false; }
            if (g0 && iso <= g0.TuNgay) { showErrorNotify("Ngày áp dụng mới phải sau ngày bắt đầu giai đoạn nguồn."); return false; }
            goi("tbl-gd-luu", { HanhDong: "SAOCHEP", TuNguon: g0 ? g0.TuNgay : null, TuNgayMoi: iso, GhiChu: ly }).then(function (d) {
                win.close(); if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                if (w.showSuccessNotify) w.showSuccessNotify("Đã tạo giai đoạn thang từ " + ngayVN(iso) + " — sửa Bậc 1 / % tăng cho thang mới.");
                kho = {}; denKy(iso);
            }, function (m) { showErrorNotify(m); });
            return false;
        }, "is-xanhd"], ["Huỷ"]], 760);
    }
    function lichSuGiaiDoan() {
        goi("tbl-gd", { HanhDong: "DS" }).then(function (d) {
            var ds = (d && d.LichSu) || [], gd = (d && d.GiaiDoan) || [];
            var h = "<div class='tbl-ad'><h6>Các giai đoạn thang</h6><table class='tbl-ad__b'><thead><tr><th>Từ</th><th>Đến</th><th>Lmin</th><th>Số VTVL</th><th>Lần sửa</th><th>Ghi chú</th></tr></thead><tbody>" +
                gd.map(function (g) { return "<tr><td>" + ngayVN(g.TuNgay) + "</td><td>" + (g.DenNgay ? ngayVN(g.DenNgay) : "nay") + "</td><td class='n'>" + n0(g.Lmin) + "</td><td class='n'>" + g.SoVTVL + "</td><td class='n'>" + (g.SoLanSua || 0) + "</td><td>" + E(g.GhiChu || "") + "</td></tr>"; }).join("") + "</tbody></table>" +
                "<h6>Lịch sử sao chép / gỡ</h6><table class='tbl-ad__b'><thead><tr><th>Thao tác</th><th>Nguồn</th><th>Giai đoạn</th><th>Số VTVL</th><th>Căn cứ</th><th>Người</th><th>Ngày</th></tr></thead><tbody>" +
                (ds.length ? ds.map(function (l) { return "<tr><td>" + (l.HanhDong === "XOA" ? "Gỡ" : "Sao chép") + "</td><td>" + (l.TuNguon ? ngayVN(l.TuNguon) : "") + "</td><td>" + ngayVN(l.TuNgayMoi) + "</td><td class='n'>" + (l.SoVTVL || "") + "</td><td>" + E(l.GhiChu || "") + "</td><td>" + E(l.Nguoi || "") + "</td><td>" + E(l.Ngay || "") + "</td></tr>"; }).join("") : "<tr><td colspan='7'>Chưa có.</td></tr>") + "</tbody></table></div>";
            hopThoai("Lịch sử giai đoạn thang bảng lương", h, [["Đóng"]]);
        }, function (m) { showErrorNotify(m); });
    }
    $("#slThan").on("change", ".sl-gd__chon", function () { var g = GD_DS[+this.value]; if (g) denKy(g.TuNgay); })
        .on("click", ".sl-gd [data-gd]", function () {
            var a = this.getAttribute("data-gd"), g0 = gdDangXem();
            if (a === "saochep") return saoChepGiaiDoan();
            if (a === "ls") return lichSuGiaiDoan();
            if (a === "themvt") return moDinhNghia(null);
            if (a === "lsdn") return lichSuDinhNghia(null);
            if (a === "go" && g0) { if (!w.confirm("Gỡ giai đoạn thang từ " + ngayVN(g0.TuNgay) + "? Giai đoạn trước sẽ kéo dài như cũ.")) return;
                goi("tbl-gd-luu", { HanhDong: "XOA", TuNgayMoi: g0.TuNgay, GhiChu: "Gỡ giai đoạn" }).then(function (d) { if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); kho = {}; if (w.showSuccessNotify) w.showSuccessNotify("Đã gỡ giai đoạn."); mo(dang); }, function (m) { showErrorNotify(m); }); }
        });
    function ghiThang(x, truong, gt, huong) {
        var k = ky(), gdx = gdDangXem(), mac = gdx ? gdx.TuNgay : k.nam + "-" + ("0" + k.thang).slice(-2) + "-01";   // [01/12] mặc định sửa đúng giai đoạn đang xem
        var p = { VTVLId: x.VTVLId, TuNgay: mac, Bac1: +x.B1, MucTangMoiBac: +x.Tang, SoBacLuong: +x.SoBac || 9, CaHeSoRieng: 0 }; p[truong === "B1" ? "Bac1" : "MucTangMoiBac"] = +gt;
        var dau = "<div class='tbl-ad'><div class='tbl-ad__dk'><label>Áp dụng từ ngày<input type='text' class='tbl-ngay' value='" + ngayVN(mac) + "'></label>" +
            "<label class='tbl-ad__ck'><input type='checkbox' class='tbl-rieng'> Áp cả người có hệ số riêng (đưa về đúng thang)</label>" +
            "<label class='tbl-ad__ly'>Lý do thay đổi (bắt buộc, lưu vết)<input type='text' class='tbl-ly' maxlength='450' placeholder='VD: Điều chỉnh thang theo quyết định số …'></label>" +
            "<button type='button' class='sl-nut tbl-xem'><i class='fas fa-sync-alt' aria-hidden='true'></i> Xem lại ảnh hưởng</button></div><div class='tbl-ad__kq'><p>Đang tính ảnh hưởng…</p></div></div>";
        var xem = function ($w) {
            var iso = ngayISO($w.find(".tbl-ngay").val()); if (!iso) { showErrorNotify("Ngày áp dụng không hợp lệ (dd/mm/yyyy)."); return $.Deferred().reject().promise(); }
            p.TuNgay = iso; p.CaHeSoRieng = $w.find(".tbl-rieng").prop("checked") ? 1 : 0;
            $w.find(".tbl-ad__kq").html("<p>Đang tính ảnh hưởng…</p>");
            return goi("tbl-ad", $.extend({}, p, { Ghi: 0 })).then(function (d) { d.CaHeSoRieng = p.CaHeSoRieng; $w.find(".tbl-ad__kq").html(bangXemTruoc(d)); }, function (m) { $w.find(".tbl-ad__kq").html("<p class='do'>" + E(m) + "</p>"); });
        };
        var hd = hopThoai("Xác nhận thay đổi thang bảng lương", dau, [["<i class='fas fa-check' aria-hidden='true'></i> Xác nhận lưu", function ($w, win) {
            var ly = $.trim($w.find(".tbl-ly").val()); if (!ly) { showErrorNotify("Nhập lý do thay đổi (để lưu vết)."); $w.find(".tbl-ly").trigger("focus"); return false; }
            if (!w.confirm("Lưu thang mới và tính lại các số liệu liên quan như bảng xem trước? Mọi ô đổi sẽ được đánh dấu đỏ và lưu lịch sử.")) return false;
            p.GhiChu = ly; var $b = $w.find(".tbl-ad__nut button").prop("disabled", true);
            goi("tbl-ad", $.extend({}, p, { Ghi: 1 })).then(function (d) {
                win.close(); kho = {}; sauLuu(huong);
                if (d && d.DemoKhongGhi) showErrorNotify("Bản demo: chỉ xem trước, không ghi dữ liệu thật.");
                else if (w.showSuccessNotify) w.showSuccessNotify("Đã lưu thang lần " + (d && d.SoLan) + " — " + ((d.QuaTrinh || []).filter(function (z) { return z.ApDung; }).length) + " quá trình bậc, " + (d.ThamSo || []).length + " tham số, " + ((d.BangLuong || []).filter(function (z) { return z.TrangThai === "doi"; }).length) + " dòng bảng lương được tính lại.");
                mo(dang);
            }, function (m) { $b.prop("disabled", false); showErrorNotify(m); });
            return false;
        }, "is-xanhd"], ["Huỷ", function () { veLai(); }]]);
        hd.$w.on("click", ".tbl-xem", function () { xem(hd.$w); }).on("change", ".tbl-rieng", function () { xem(hd.$w); });
        xem(hd.$w);
    }
    function ghiThangCu(x, truong, gt, huong) {
        var k = ky(), mac = k.nam + "-" + ("0" + k.thang).slice(-2) + "-01", tu = window.prompt("Thang «" + (x.ten || "") + "»: áp dụng giá trị mới từ ngày (dd/mm/yyyy). Các kỳ trước vẫn giữ thang cũ:", ngayVN(mac));
        if (tu === null) return veLai(); var iso = ngayISO(tu); if (!iso) { showErrorNotify("Ngày áp dụng không hợp lệ."); return veLai(); }
        var p = { VTVLId: x.VTVLId, TuNgay: iso, Bac1: +x.B1, MucTangMoiBac: +x.Tang, SoBacLuong: +x.SoBac || 9 }; p[truong === "B1" ? "Bac1" : "MucTangMoiBac"] = +gt;
        goi("tbl-luu", p).then(function () { kho = {}; sauLuu(huong); if (w.showSuccessNotify) w.showSuccessNotify("Đã lưu thang mới áp dụng từ " + ngayVN(iso) + "."); mo(dang); }, function (m) { showErrorNotify(m); veLai(); });
    }
    /* [01/12] ô TÍNH THEO CÔNG THỨC (hoặc phụ thuộc ô khác) không cho sửa: cột có c.ct (công thức), cột số tính bằng hàm (trừ c.sua), hoặc sheet khoaHet */
    function laOKhoa(s, c) { if (!s || !c || s.ghi) return false; if (c.k === "stt") return true; if (c.ct) return true; if (s.khoaHet) return true; return typeof c.v === "function" && c.k !== "chu" && !c.sua; }
    var DA_CANH_BAO = {};
    function canhBaoSua(s, c, x, i, j) {
        var k = s.k + "|" + khoaDong(x, i) + "|" + khoaCot(c, j); if (DA_CANH_BAO[k]) return true;
        var ok = w.confirm("⚠ CẢNH BÁO — " + lyDoKhoa(s, c) + "\n\nVẫn sửa tay ô này?\n• Số theo công thức hiện tại được lưu làm SỐ GỐC, ghi người sửa, ngày sửa, lý do (bắt buộc).\n• Các ô liên quan ở sheet này và các sheet khác tự tính lại theo số mới và được TÔ ĐỎ.\n• Phục hồi: chuột phải ô → lịch sử / phục hồi, hoặc chọn ô và bấm Delete.");
        if (ok) DA_CANH_BAO[k] = 1; return ok;
    }
    function lyDoKhoa(s, c) { return c.ct ? "Ô tính theo công thức: " + c.ct + " — sửa ô đầu vào, số này tự tính lại." : s.khoaHet ? s.khoaHet + "." : "Ô tính tự động từ các ô khác — không sửa trực tiếp."; }
    function suaO(td, khoiTao, huongMacDinh) {
        if (!ve || !td || td.classList.contains("sx-dangsua")) return;
        var i = +td.getAttribute("data-r"), j = +td.getAttribute("data-j"), x = ve.dong[i] || {}, c = ve.s.cot[j]; if (!c) return;
        if (c.tk) { if (x.HoTen) moTaiKhoan(x); return; }
        if (ve.s.k === "tlbh") { if (x.Id) moTLBH(x); return; }
        if (ve.s.k === "chl") { moCHL(g(x, "Id"), g(x, "Nam"), g(x, "Thang")); return; }   // [03/12] cấu hình lương tháng
        if (c.suaQT) { if (daChiKhoa()) return showErrorNotify(MSG_KHOA); if (khoaLuu(x)) return showErrorNotify("Dòng bảng lương đã duyệt / chốt — không sửa Mức lương.");
            if (x.HoTen && g(x, "NhanSuId")) moThemQT({ NhanSuId: g(x, "NhanSuId"), HoTen: x.HoTen }, { tu: ngayKy(), muc: Math.round(ns(x, "E")), tieuDe: "Sửa Mức lương — " + x.HoTen + " (ghi Quá trình thâm niên từ " + ngayVN(ngayKy()) + ")" }); return; }
        if (c.khongSua) return showErrorNotify("Ô «" + (c.ma || "") + "» liên kết tự động: " + (c.ct || "") + " — không sửa trực tiếp" + (c.ma === "F" ? "; đổi Mức lương (E) / ngày công thì bảng trích bảo hiểm và F tự tính lại." : ".") + (daChiKhoa() ? " Tháng đã chi trả: giữ số thực chi, chỉ đánh dấu nếu tính sai." : ""));
        if (c.chonCV) { if (x.HoTen && g(x, "NhanSuId")) moDoiViTri(x); return; }   // [02/12] đổi vị trí việc làm / chức vụ → Quá trình thâm niên + đồng bộ lương
        var loai = ve.s.ghi, truong = loai === "mlcs" ? ve.s.truong[j] : loai === "tbl" ? c.truong : null;
        if (!loai && daChiKhoa()) return showErrorNotify(MSG_KHOA);
        // [01/12] ô công thức / phụ thuộc: CẢNH BÁO nhưng vẫn cho sửa — lưu số gốc (theo công thức) + người, ngày, lý do; phục hồi được
        if (laOKhoa(ve.s, c)) { if (c.k === "stt" || x._nhom || !canhBaoSua(ve.s, c, x, i, j)) return; }
        if (loai === "phieu") return moPhieu(x);
        if (loai === "tv") return suaTV(td, x, c, khoiTao);
        if (loai === "qt" && c.truong === "LuongCB") return suaLuongCBQT(x);
        if (loai === "qt" && c.truong === "LuongThang") return layTheoThang(x);
        if (loai === "qt") return c.truong === "ChucVuId" ? suaChucVu(td, x) : showErrorNotify("Ô này lấy từ quá trình bậc lương — thêm dòng mới bằng «＋» (cạnh tên) hoặc dòng «＋ Thêm dòng quá trình» cuối sheet, hoặc nút «Nhập ÁP THÂM NIÊN»; ô «Chức vụ» chọn trực tiếp từ danh mục.");
        if (loai === "tbl" && (truong === "ChucVu" || c.v === "ma" || c.v === "ten")) return x.VTVLId ? moDinhNghia(x, truong === "ChucVu" ? "cv" : null) : undefined;   // [02/12] định nghĩa thang + lịch sử
        if (loai === "tbl" && (!truong || x.loai !== "Hệ số")) return showErrorNotify("Ô này tính theo công thức: hệ số bậc n = hệ số bậc 1 × (1 + % tăng từ bậc 2)^(n−1). Sửa «Bậc 1» hoặc «% tăng từ bậc 2» của dòng Hệ số.");
        if (loai === "mlcs" && !truong) return;
        var o = loai ? null : oDc(ve.s, c, j, x, i), goc = loai ? null : giaTri(c, x, i, ve.dong), xong = false;
        var dau = loai === "mlcs" && !g(x, "Id") ? (moiNhap[truong] == null ? "" : (j <= 2 ? ngayVN(moiNhap[truong]) : String(moiNhap[truong]))) : $("<div>").html(dinh(c, loai ? giaTri(c, x, i, ve.dong) : giaTriDc(ve.s, c, j, x, i, ve.dong))).text();
        var $i = $("<input class='sx-nhap' type='text'>").val(khoiTao != null ? khoiTao : dau);
        $(td).addClass("sx-dangsua").empty().append($i); $i.trigger("focus"); if (khoiTao == null) $i.trigger("select"); else { var el = $i[0]; el.setSelectionRange(el.value.length, el.value.length); }
        function huy() { if (xong) return; xong = true; veLai(); }
        function luu(huong) {
            if (xong) return; var t = $i.val();
            if (t === dau && khoiTao == null) { xong = true; sauLuu(huong); return veLai(); }
            if (loai === "mlcs") {
                var gt = j <= 2 ? ngayISO(t) : j === 3 ? docSo({ k: "so" }, t) : $.trim(t) || null;
                if (gt === undefined) { showErrorNotify("Ngày không hợp lệ (dd/mm/yyyy)."); return; } if (gt === null && j === 3) { showErrorNotify("Mức phải là số."); return; }
                if (j === 1 && !gt && g(x, "Id")) { showErrorNotify("Không để trống «từ ngày»."); return; }
                xong = true; return ghiMlcs(x, truong, j === 3 ? (gt === "" ? null : +gt) : gt, huong);
            }
            if (loai === "tbl") { var sotb = docSo(c, t); if (sotb === null || sotb === "") { showErrorNotify("Giá trị không phải số."); return; } xong = true; return ghiThang(x, truong, sotb, huong); }
            var moi = docSo(c, t); if (moi === null) { showErrorNotify("Giá trị không phải số."); $i.trigger("focus"); return; }
            var gocChu = goc == null ? "" : String(goc);
            if (moi === "" && !o && c.k !== "chu") return huy();
            if (moi === "" && o) { xong = true; sauLuu(huong); return phucHoi({ Sheet: ve.s.k, KhoaDong: khoaDong(x, i), Cot: khoaCot(c, j) }); }
            if (moi === (o ? o.GiaTriMoi : gocChu) || (!o && c.k !== "chu" && so(moi) === so(gocChu))) { xong = true; sauLuu(huong); return veLai(); }
            xong = true;
            // [01/12] mỗi lần sửa phải có ghi chú (comment tại ô) — lưu vết từng lần, sửa được nhiều lần
            // [01/12] E (Mức lương) liên kết Quá trình thâm niên: hỏi ghi vào quá trình từ đầu tháng (các tháng sau tự theo) hay chỉ sửa tháng này
            if (ve.s.k === "ns3341" && c.ma === "E" && moi !== "" && g(x, "NhanSuId")) {
                var k2 = ky(), tu2 = k2.nam + "-" + ("0" + k2.thang).slice(-2) + "-01";
                if (w.confirm("Ghi Mức lương " + n0(so(moi)) + " vào QUÁ TRÌNH THÂM NIÊN từ " + ngayVN(tu2) + "?\n• OK: ghi Lương CB (E) từ đầu tháng này — tháng này và các tháng sau tự lấy theo, lưu vết, phục hồi được.\n• Huỷ: chỉ sửa tay riêng tháng này (ô đánh dấu sửa).")) {
                    var ly2 = w.prompt("Lý do (bắt buộc — lưu vết):", ""); if (ly2 === null || !$.trim(ly2)) { if (ly2 !== null) showErrorNotify("Cần ghi lý do."); return veLai(); }
                    return ghiLuongCBQT(g(x, "NhanSuId"), tu2, so(moi), $.trim(ly2)).then(function (d) { kho = {}; sauLuu(huong); if (d && d.DemoKhongGhi) showErrorNotify("Bản demo: không ghi dữ liệu thật."); else if (w.showSuccessNotify) w.showSuccessNotify("Đã ghi vào Quá trình thâm niên từ " + ngayVN(tu2) + "."); mo(dang); }, function (m) { showErrorNotify(m); veLai(); });
                }
            }
            var veGoc = moi === (o ? o.GiaTriGoc : gocChu), gc = veGoc ? "Về số theo công thức" : w.prompt("Ghi chú cho lần sửa này (bắt buộc — hiện như comment tại ô):", o && o.LyDo ? o.LyDo : "");
            if (gc === null || !$.trim(gc)) { if (gc !== null) showErrorNotify("Cần ghi chú (lý do / căn cứ) để lưu lần sửa."); return veLai(); }
            goi("sl-dc-luu", { Sheet: ve.s.k, KhoaDong: khoaDong(x, i), Cot: khoaCot(c, j), TenCot: [x.HoTen || x.ten || x.nd || "", tenCot(ve.s, j)].filter(Boolean).join(" — "), GiaTriGoc: o ? o.GiaTriGoc : gocChu, GiaTriMoi: moi, LyDo: $.trim(gc) })
                .then(function (d) { napDc(d); sauLuu(huong); veLai(); if (ve && ve.s.k === "ctv") ghiLK(x, $.trim(gc)); }, function (m) { showErrorNotify(m); veLai(); });
        }
        $i.on("keydown", function (e) {
            if (e.key === "Enter") { e.preventDefault(); luu("xuong"); }
            else if (e.key === "Tab") { e.preventDefault(); luu("phai"); }
            else if (e.key === "Escape") { e.preventDefault(); huy(); }
            e.stopPropagation();
        }).on("blur", function () { luu(huongMacDinh || null); });
    }
    /* ô «Chức vụ» sheet Quá trình thâm niên: chọn từ danh mục chức vụ hệ thống (DM_CHUCVU) → HR_QUATRINH_BACLUONG.ChucVuId (+ thang VTVL) */
    function suaChucVu(td, x) {
        if (!x.Id) return;
        var $s = $("<select class='sx-nhap'></select>").append("<option value=''>— chưa gắn —</option>")
            .append(QT_CV.map(function (c) { return "<option value='" + E(c.Id) + "'>" + E(c.TenChucVu) + (c.CoThang ? "" : " (chưa có thang)") + "</option>"; }).join(""))
            .val(x.ChucVuId || ""), xong = false;
        $(td).addClass("sx-dangsua").empty().append($s); $s.trigger("focus");
        function luu(huong) {
            if (xong) return; xong = true; var v = $s.val() || null;
            if (String(v || "").toLowerCase() === String(x.ChucVuId || "").toLowerCase()) { sauLuu(huong); return veLai(); }
            goi("qt-chucvu", { Id: x.Id, ChucVuId: v }).then(function () { kho = {}; sauLuu(huong); mo(dang); if (w.showSuccessNotify) w.showSuccessNotify("Đã gắn chức vụ theo danh mục."); }, function (m) { showErrorNotify(m); veLai(); });
        }
        $s.on("keydown", function (e) { if (e.key === "Enter") { e.preventDefault(); luu("xuong"); } else if (e.key === "Tab") { e.preventDefault(); luu("phai"); } else if (e.key === "Escape") { e.preventDefault(); xong = true; veLai(); } e.stopPropagation(); })
          .on("change", function () { luu(null); }).on("blur", function () { if (!xong) { xong = true; veLai(); } });
    }
    /* ô «Chức danh áp dụng» sheet Thang bảng lương: một dòng thang gắn NHIỀU chức vụ (DM_CHUCVU = vị trí việc làm của hệ thống) */
    function chonChucDanh(x) {
        goi("tbl-cv", {}).then(function (d) {
            var ds = (d && d.ChucVu) || [], id = String(x.VTVLId || "").toLowerCase();
            var html = "<div class='sl-cdmap'><p>Chọn các chức vụ (vị trí việc làm trong danh mục hệ thống) áp dụng thang <b>" + E(x.ten || x.ma || "") + "</b>. Mỗi chức vụ thuộc một thang — chọn chức vụ đang ở thang khác sẽ chuyển sang thang này.</p>" +
                "<label class='sl-cdmap__tim'><i class='fas fa-search' aria-hidden='true'></i><input type='search' placeholder='Lọc chức vụ…' aria-label='Lọc chức vụ'></label><div class='sl-cdmap__ds'>" +
                ds.map(function (c) { var cua = String(c.VTVLId || "").toLowerCase() === id;
                    return "<label class='sl-cdmap__dong' data-ten='" + E(bo(c.TenChucVu)) + "'><input type='checkbox' value='" + E(c.Id) + "'" + (cua ? " checked" : "") + "><span>" + E(c.TenChucVu) + "</span><small>" + (c.SoNhanSu ? c.SoNhanSu + " nhân sự · " : "") + (cua ? "thang này" : c.TenVTVL ? "đang ở: " + E(c.TenVTVL) : "chưa gắn thang") + "</small></label>"; }).join("") +
                "</div><div class='sl-qtnhap__chan'><button type='button' class='sl-nut' data-huy>Đóng</button><button type='button' class='sl-nut is-xanh' data-luu><i class='fas fa-check' aria-hidden='true'></i> Lưu</button></div></div>";
            var $w = $("<div>").html(html).appendTo("body"), win = $w.kendoWindow({ title: "Chức danh áp dụng — " + (x.ten || ""), modal: true, width: 560, maxHeight: "86vh", actions: ["Close"], close: function () { setTimeout(function () { win.destroy(); }, 50); } }).data("kendoWindow");
            win.center().open();
            $w.on("input", "input[type=search]", function () { var q = bo(this.value); $w.find(".sl-cdmap__dong").each(function () { this.hidden = q && this.getAttribute("data-ten").indexOf(q) < 0; }); });
            $w.on("click", "[data-huy]", function () { win.close(); });
            $w.on("click", "[data-luu]", function () {
                var chon = $w.find(".sl-cdmap__ds input:checked").map(function () { return this.value; }).get(), $b = $(this).prop("disabled", true);
                goi("tbl-cv-luu", { VTVLId: x.VTVLId, ChucVuIds: chon, Luu: 1 }).then(function () { win.close(); kho = {}; mo(dang); if (w.showSuccessNotify) w.showSuccessNotify("Đã gắn " + chon.length + " chức vụ vào thang."); }, function (m) { $b.prop("disabled", false); showErrorNotify(m); });
            });
        }, function (m) { showErrorNotify(m); });
    }
    function xoaO(td) {
        if (ve && ve.s.cot[+td.getAttribute("data-j")] && ve.s.cot[+td.getAttribute("data-j")].khongSua) return;
        if (ve && !ve.s.ghi && daChiKhoa()) return showErrorNotify(MSG_KHOA);
        if (ve.s.ghi === "qt") return;
        var i = +td.getAttribute("data-r"), j = +td.getAttribute("data-j"), x = ve.dong[i] || {}, c = ve.s.cot[j];
        if (ve.s.ghi === "mlcs") { if (!g(x, "Id")) { moiNhap[ve.s.truong[j]] = null; return veLai(); }
            if (j === 1 || j === 3) { if (confirm("Ẩn mức lương cơ sở " + ngayVN(g(x, "TuNgay")) + " (giữ lại trong sao lưu)?")) goi("mlcs-luu", { Id: g(x, "Id"), Xoa: true }).then(function () { kho = {}; mo(dang); }, function (m) { showErrorNotify(m); }); return; }
            return ghiMlcs(x, ve.s.truong[j], null); }
        if (ve.s.ghi === "tbl") return;
        var o = oDc(ve.s, c, j, x, i); if (o) phucHoi({ Sheet: ve.s.k, KhoaDong: khoaDong(x, i), Cot: khoaCot(c, j) });
    }
    $("#slThan").on("click", "[data-lkls]", function (e) { e.stopPropagation(); var x = ve && ve.dong[+this.getAttribute("data-lkls")]; if (x) moLsLK(x); });
    $("#slThan").on("click", "[data-cvdoi]", function (e) { e.stopPropagation(); e.stopImmediatePropagation(); var x = ve && ve.dong[+this.getAttribute("data-cvdoi")]; if (x) moDoiViTri(x); });
    $("#slThan").on("click", ".sx-tknut[data-tk]", function (e) { e.stopPropagation(); var x = ve && ve.dong[+this.getAttribute("data-tk")]; if (x) moTaiKhoan(x); });
    $("#slThan").on("click", ".sx-phieunut", function (e) { e.stopPropagation(); var x = ve && ve.dong[+this.getAttribute("data-ph")]; if (x) moPhieu(x); });
    $("#slThan").on("mousedown", "td[data-j]", function (e) { if (e.target.tagName !== "INPUT" && !$(e.target).closest("button").length) chonO(this); })
        .on("dblclick", "td[data-j]", function () { chonO(this); suaO(this); });
    $(document).on("keydown", function (e) {
        if (!chon || !ve || $(e.target).is("input, textarea, select, [contenteditable]") || $(".k-window:visible, .swal2-container").length || !$("#slThan").is(":visible")) return;
        var td = tdTai(chon.r, chon.j); if (!td) return;
        var map = { ArrowDown: [1, 0], ArrowUp: [-1, 0], ArrowRight: [0, 1], ArrowLeft: [0, -1] };
        if (map[e.key]) { e.preventDefault(); return diChuyen(map[e.key][0], map[e.key][1]); }
        if (e.key === "Tab") { e.preventDefault(); return diChuyen(0, e.shiftKey ? -1 : 1); }
        if (e.key === "Enter" || e.key === "F2") { e.preventDefault(); return suaO(td, null, e.key === "Enter" ? "xuong" : null); }
        if (e.key === "Delete" || e.key === "Backspace") { e.preventDefault(); return xoaO(td); }
        if (e.key.length === 1 && !e.ctrlKey && !e.metaKey && !e.altKey) { e.preventDefault(); return suaO(td, e.key); }
    });
    $("#slKiemTra").on("click", function () { moKiemTra(); });
    $("#slChiTra").on("click", "[data-ct]", function () {
        var hd = this.getAttribute("data-ct"), k = ky(), gc = null, $nut = $(this);
        if (hd === "LUUBL") return luuBLThang($nut);
        if (hd === "XACNHAN") { if (!w.confirm("Xác nhận ĐÃ CHI TRẢ lương tháng " + k.thang + "/" + k.nam + "?\nSau khi xác nhận: số liệu tháng bị khoá (không sửa / phục hồi / khắc phục), cảnh báo vẫn hiện. Chỉ ceo mở khoá được.")) return; gc = w.prompt("Ghi chú (tuỳ chọn — vd số lô chuyển khoản):", "") || null; }
        if (hd === "MOSUA") { gc = w.prompt("Lý do MỞ KHOÁ SỬA tháng " + k.thang + "/" + k.nam + " đã chi trả (bắt buộc — lưu vết):", ""); if (gc === null) return; if (!$.trim(gc)) return showErrorNotify("Cần ghi lý do mở khoá."); }
        if (hd === "KHOALAI" && !w.confirm("Khoá lại tháng " + k.thang + "/" + k.nam + " (trở về trạng thái đã chi trả)?")) return;
        goi("sl-chitra", { HanhDong: hd, Nam: k.nam, Thang: k.thang, GhiChu: gc }).then(function (d) {
            if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
            if (w.showSuccessNotify) w.showSuccessNotify(hd === "XACNHAN" ? "Đã xác nhận chi trả — tháng đã khoá." : hd === "MOSUA" ? "Đã mở khoá sửa (ghi lịch sử)." : "Đã khoá lại tháng.");
            if (hd === "XACNHAN") PL_TU = true;   // [02/12] đã chi → tự gửi phiếu lương (người chưa nhận)
            napKyChiTra(true).then(function () { if (PL_TU) { PL_CHO = true; kho = {}; return mo("phieu"); } veLai(); });
        }, function (m) { showErrorNotify(m); });
    });
    /* [01/12] ĐỒNG BỘ QUÁ TRÌNH THÂM NIÊN: Lương CB (chính thức) và mức khoán (CTV) lấy từ Quá trình thâm niên; chưa có → tự phát sinh
       (tháng gần nhất: Lương CB bảng lương / mức khoán → ThongTinNhanSu.MucLuong), dòng khoán tháng chưa chi tự phát sinh theo quá trình,
       hồ sơ trống điền theo quá trình; lệch chỉ báo (khắc phục khi bấm). Lưu vết HR_LUONG_DONGBO_LS, phục hồi theo lần. */
    var DB_QT = {};
    function kiemDongBo() {
        var k = ky(), key = k.nam + "-" + k.thang, $b = $("#slDongBoQT .sl-dbso");
        return goi("qt-dongbo", { Nam: k.nam, Thang: k.thang, Ghi: 0 }).then(function (d) {
            DB_QT[key] = d; dbSo(d); return d;
        }, function () { $b.prop("hidden", true); });
    }
    function dbSo(d) { var n = d && typeof d === "object" ? (d.LichSuKhoan || []).length + (d.QuaTrinhThem || []).filter(function (x) { return x.MucMoi; }).length + (d.DaChiTra ? 0 : (d.KhoanThem || []).length) + (d.HoSoDien || []).length : 0;
        $("#slDongBoQT .sl-dbso").text(n).prop("hidden", !n).attr("title", n + " mục cần đồng bộ"); }
    function moDongBo() {
        var k = ky(); kiemDongBo().then(function (d) {
            if (!d) return showErrorNotify("Không đọc được dữ liệu đồng bộ.");
            var bang = function (tieu, ds, cot, ghi) {
                if (!ds || !ds.length) return "";
                return "<h4>" + tieu + " <small>(" + ds.length + ")</small></h4>" + (ghi ? "<p class='ghichu'>" + ghi + "</p>" : "") + "<table class='tbl-ad__b'><thead><tr><th>#</th>" + cot.map(function (c) { return "<th>" + c[0] + "</th>"; }).join("") + "</tr></thead><tbody>" +
                    ds.map(function (x, i) { return "<tr><td class='n'>" + (i + 1) + "</td>" + cot.map(function (c) { var v = x[c[1]]; return "<td" + (c[2] ? " class='n'" : "") + ">" + (c[2] ? (v == null ? "—" : soDep(v)) : E(v == null ? "—" : v)) + "</td>"; }).join("") + "</tr>"; }).join("") + "</tbody></table>";
            };
            var loai = function (ds) { return (ds || []).map(function (x) { return $.extend({}, x, { LoaiTen: +x.Loai === 3 || +x.Loai === 8 ? "CTV / khoán" : "Nhân viên" }); }); };
            var h = "<div class='tbl-ad'><p>Kỳ <b>" + k.thang + "/" + k.nam + "</b>" + (d.DaChiTra ? " — <b class='do'>🔒 đã chi trả</b>: chỉ bổ sung Quá trình thâm niên / hồ sơ, không phát sinh hay sửa dòng khoán." : " — chưa chi trả.") +
                " Nguồn chung: <b>Quá trình thâm niên</b> (Lương CB nhân viên · mức khoán CTV). Phạm vi: người thuộc 2 sheet Lương chính thức + Lương CTV.</p>" +
                bang("⓪ Tự bổ sung lịch sử mức khoán CTV vào Quá trình thâm niên (từ lương khoán đã lưu; số lẻ chia ngày công giữ mức trước; khoán theo việc bỏ qua)", d.LichSuKhoan, [["Họ tên", "HoTen"], ["Tháng khoán", "Thang"], ["Từ ngày", "TuNgay"], ["Mức cũ", "MucCu", 1], ["Mức mới", "MucMoi", 1], ["Thao tác", "ThaoTac"]]) +
                bang("① Chưa có trong Quá trình thâm niên → tự phát sinh dòng Lương CB / mức khoán", loai(d.QuaTrinhThem), [["Họ tên", "HoTen"], ["Loại", "LoaiTen"], ["Từ ngày", "TuNgay"], ["Giá trị", "MucMoi", 1], ["Lấy từ", "NguonMoi"]]) +
                (d.DaChiTra ? "" : bang("② CTV chưa có dòng lương khoán tháng → tự phát sinh theo quá trình (đủ mức; ngày công / tạm ứng nhập sau)", d.KhoanThem, [["Họ tên", "HoTen"], ["Mức khoán", "MucQT", 1]])) +
                bang("③ Hồ sơ nhân sự chưa có mức lương → điền theo quá trình", d.HoSoDien, [["Họ tên", "HoTen"], ["Mức lương", "MucQT", 1]]) +
                bang("⚠ Dòng khoán đã nhập khác Quá trình thâm niên (chỉ báo — khoán theo việc / theo ngày có thể khác)", d.KhoanLech, [["Họ tên", "HoTen"], ["Mức đã nhập", "MucCu", 1], ["Quá trình", "MucQT", 1], ["Thành tiền", "ThanhTienCu", 1]], d.DaChiTra ? "" : "Bấm «Khắc phục khoán lệch» để đưa về mức quá trình (thành tiền giữ tỉ lệ ngày công)." ) +
                bang("③b Hồ sơ nhân sự khác Quá trình thâm niên (kỳ hiện hành → đồng bộ đưa hồ sơ về mức quá trình)", d.HoSoLech, [["Họ tên", "HoTen"], ["Hồ sơ", "MucHoSo", 1], ["Quá trình", "MucQT", 1]]) +
                bang("✖ Thiếu nguồn (không có tháng nào và hồ sơ trống) — nhập tay ở Quá trình thâm niên", loai(d.ThieuNguon), [["Họ tên", "HoTen"], ["Loại", "LoaiTen"]]);
            var lan = d.LanTruoc || [];
            if (lan.length) h += "<h4>Các lần đồng bộ kỳ này</h4><table class='tbl-ad__b'><thead><tr><th>Lúc</th><th>Người</th><th>Số thay đổi</th><th></th></tr></thead><tbody>" +
                lan.map(function (l) { return "<tr><td>" + E(l.Ngay) + "</td><td>" + E(l.Nguoi) + "</td><td class='n'>" + l.SoDong + "</td><td>" + (l.DaPhucHoi ? "<i>đã phục hồi</i>" : "<a href='#' data-dbph='" + E(l.LanId) + "'>↺ Phục hồi</a>") + "</td></tr>"; }).join("") + "</tbody></table>";
            var co = (d.LichSuKhoan || []).length + (d.QuaTrinhThem || []).filter(function (x) { return x.MucMoi; }).length + (d.DaChiTra ? 0 : (d.KhoanThem || []).length) + (d.HoSoDien || []).length + (d.HoSoLech || []).length;
            if (!co && !(d.KhoanLech || []).length && !(d.HoSoLech || []).length && !(d.ThieuNguon || []).length) h += "<p class='ok'>✓ Quá trình thâm niên, lương khoán và hồ sơ đã đồng bộ.</p>";
            var ghi = function (sua) {
                if (!w.confirm(sua ? "Đưa " + (d.KhoanLech || []).length + " dòng khoán đã nhập về mức Quá trình thâm niên (kèm đồng bộ phần còn thiếu)?" : "Ghi đồng bộ " + co + " mục cho kỳ " + k.thang + "/" + k.nam + "? Mọi thay đổi lưu vết và phục hồi được.")) return false;
                goi("qt-dongbo", { Nam: k.nam, Thang: k.thang, Ghi: 1, SuaKhoan: sua ? 1 : 0 }).then(function (r) {
                    if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                    if (w.showSuccessNotify) w.showSuccessNotify("Đã đồng bộ Quá trình thâm niên ↔ lương khoán ↔ hồ sơ (lưu vết)."); kho = {}; DUKIEN = {}; mo(dang); kiemDongBo();
                }, function (m) { showErrorNotify(m); });
            };
            var nut = [];
            if (co) nut.push(["<i class='fas fa-sync-alt'></i> Đồng bộ " + co + " mục", function () { return ghi(false); }, "is-xanhd"]);
            if (!d.DaChiTra && (d.KhoanLech || []).length) nut.push(["Khắc phục khoán lệch", function () { return ghi(true); }, "is-cam"]);
            nut.push(["Đóng"]);
            var hd = hopThoai("Đồng bộ Quá trình thâm niên — " + k.thang + "/" + k.nam, h + "</div>", nut, 900);
            hd.$w.on("click", "[data-dbph]", function (e) { e.preventDefault(); if (!w.confirm("Phục hồi lần đồng bộ này (huỷ dòng tự phát sinh, trả giá trị cũ)?")) return;
                goi("qt-dongbo", { PhucHoi: this.getAttribute("data-dbph") }).then(function (r) { hd.win.close(); if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi lần đồng bộ."); kho = {}; DUKIEN = {}; mo(dang); kiemDongBo(); }, function (m) { showErrorNotify(m); }); });
        });
    }
    // [02/12] một nút: tải lại dữ liệu tháng + kiểm đồng bộ quá trình; có mục cần đồng bộ → mở bảng xem trước để xác nhận ghi
    $("#slDongBoQT").on("click", function () {
        var k = ky(), key = k.nam + "-" + k.thang, $i = $(this).find("i").addClass("fa-spin"); kho = {}; dcKy = null; delete DB_QT[key];
        mo(dang); kiemDongBo().then(function (d) { $i.removeClass("fa-spin"); if (+($("#slDongBoQT .sl-dbso").text() || 0) > 0) moDongBo(); else if (w.showSuccessNotify) w.showSuccessNotify("Đã tải lại — dữ liệu đã đồng bộ, không có mục nào cần ghi."); }, function () { $i.removeClass("fa-spin"); });
    });
    /* [01/12] RÀ SOÁT CẢ NĂM: lần lượt mở sheet Lương chính thức từng tháng ĐÃ CÓ bảng lương (không phát sinh tháng mới), đánh dấu ⚠ tháng chưa đúng */
    $("#slRaSoat").on("click", function () {
        var k0 = ky(), nay = new Date(), den = k0.nam < nay.getFullYear() ? 12 : nay.getMonth() + 1 - (nay.getDate() < 28 ? 1 : 0), t = 0, $b = $(this).prop("disabled", true);
        if (dang !== "ns3341") mo("ns3341");
        var buoc = function () {
            t++; if (t > den) { $b.prop("disabled", false); $("#slThang").val(k0.thang).trigger("change"); return setTimeout(moBangRaSoat, 600); }
            $("#slThang").val(t).trigger("change"); var lan = 0;
            (function cho() { lan++; if ((ve && ve.s.k === "ns3341" && ky().thang === t && !$("#slThan .sl-cho").length && $("#slThan table.sx").length) || lan > 80) return setTimeout(buoc, 400); setTimeout(cho, 300); })();
        };
        buoc();
    });
    function moBangRaSoat() {
        var nam = ky().nam, h = "<div class='tbl-ad'><p>Rà soát sheet «Lương chính thức (NS 3341)» năm " + nam + " theo công thức thống nhất (E ← Quá trình thâm niên ≥ mức thang/Lmin · F = E×10,5%, nghỉ ≥ 14 ngày → 0 · H = E÷J5×G−F · lương giờ = E÷22÷8 · L, M, O, Q).</p><table class='tbl-ad__b'><thead><tr><th>Tháng</th><th>Kết quả</th><th>Ô sai công thức</th><th>Người dưới mức sàn</th><th>Ô lệch số lưu</th><th>Chi tiết</th></tr></thead><tbody>";
        for (var t = 1; t <= 12; t++) { var r2 = docTomTat(nam, t); if (!r2) continue;
            h += "<tr><td><a href='#' data-thang='" + t + "'>Tháng " + t + "</a></td><td>" + (r2.nguoi ? "<b class='do'>⚠ chưa đúng — " + r2.nguoi + " người</b>" : "<span class='ok'>✓ đúng</span>") + "</td><td class='n'>" + r2.sai + "</td><td class='n'>" + r2.san + "</td><td class='n'>" + r2.lech + "</td><td>" + E((r2.ds || []).join("; ")) + "</td></tr>"; }
        var hd = hopThoai("Rà soát các tháng lương " + nam, h + "</tbody></table></div>", [["Đóng"]]);
        hd.$w.on("click", "[data-thang]", function (e) { e.preventDefault(); hd.win.close(); $("#slThang").val(this.getAttribute("data-thang")).trigger("change"); });
    }
    $("#slNguonE").on("change", function () { NGUON_E = this.value === "thang" ? "thang" : "qt"; try { localStorage.setItem("soLuong:nguonE", NGUON_E); } catch (e) { } mo(dang);
        if (w.showSuccessNotify) w.showSuccessNotify(NGUON_E === "thang" ? "Mức lương (E) lấy theo Thang bảng lương (chức vụ / VTVL · bậc). Ô khác số đã lưu hiện cam → «Kiểm tra liên kết» để khắc phục." : "Mức lương (E) lấy theo Quá trình thâm niên."); });
    $("#slThan").on("contextmenu", "td[data-r]", function (e) { if (!ve || ve.s.k !== "quatrinh") return; var c = ve.s.cot[+this.getAttribute("data-j")]; if (!c || c.truong !== "LuongCB") return; var x = ve.dong[+this.getAttribute("data-r")]; if (!x) return; e.preventDefault(); e.stopImmediatePropagation(); moLsLuongCB(x); });
    $("#slThan").on("contextmenu", "td.sx-lech[data-r], td.sx-lienquan[data-r]", function (e) { if (!ve || ve.s.k !== "ns3341") return; var x = ve.dong[+this.getAttribute("data-r")]; if (!x) return; e.preventDefault(); e.stopImmediatePropagation(); moKiemTra([x]); });
    $("#slThan").on("contextmenu", "td.sx-onhap[data-r]", function (e) { if (!ve || ve.s.ghi !== "tbl") return; var x = ve.dong[+this.getAttribute("data-r")]; if (!x || !x.VTVLId) return; e.preventDefault(); e.stopImmediatePropagation(); moLichSuThang(x); });
    $("#slThan").on("contextmenu", "td.sx-tbldoi[data-tbl]", function (e) { e.preventDefault(); e.stopImmediatePropagation(); moLanDoi(this.getAttribute("data-tbl")); });
    $("#slThan").on("contextmenu", "td.sx-sua[data-j]", function (e) {
        if (!ve) return; e.preventDefault(); var i = +this.getAttribute("data-r"), j = +this.getAttribute("data-j"), x = ve.dong[i], c = ve.s.cot[j], o = oDc(ve.s, c, j, x, i); if (!o) return;
        moLichSuO({ Sheet: ve.s.k, KhoaDong: khoaDong(x, i), Cot: khoaCot(c, j) }, o);
    });
    /* [01/12] lịch sử sửa của 1 ô: mọi lần sửa / phục hồi (số trước → số sau, comment, người, lúc) + nút phục hồi số theo công thức */
    /* [02/12] QUY ƯỚC: số liên kết đổi mà ô đã sửa tay → cảnh báo; người dùng chọn «Theo số mới» (phục hồi ô) hoặc «Giữ số sửa» (ghi nhận số liên kết mới) */
    var NGUON_DOI = [];
    function nutNguonDoi() {
        var $b = $("#slNguonDoi"); if (!$b.length) $b = $("<button type='button' class='sl-nut is-cam' id='slNguonDoi' hidden title='Ô đã sửa tay nhưng số liên kết / công thức đã thay đổi sau khi sửa — chọn chấp nhận số mới hay giữ số sửa'></button>").insertAfter("#slSua");
        var n = NGUON_DOI.length; $b.prop("hidden", !n).html("<i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Số liên kết đổi <b>(" + n + ")</b>");
        if (n && ve && NGUON_DOI_BAO !== ve.s.k + ky().nam + "-" + ky().thang) { NGUON_DOI_BAO = ve.s.k + ky().nam + "-" + ky().thang; if (w.showErrorNotify) showErrorNotify(n + " ô đã sửa tay có số liên kết thay đổi — bấm «⚠ Số liên kết đổi» để chấp nhận hay giữ."); }
    }
    var NGUON_DOI_BAO = "";
    function moNguonDoi() {
        var ds = NGUON_DOI.slice(); if (!ds.length) return;
        var h = "<div class='tbl-ad'><p>Các ô dưới đây đã <b>sửa tay</b>; sau đó số liên kết / công thức của ô đã thay đổi. Chọn từng ô: <b>Theo số mới</b> (bỏ số sửa, dùng số liên kết) hoặc <b>Giữ số sửa</b> (ghi nhận số liên kết mới, thôi cảnh báo). Mọi lựa chọn đều lưu lịch sử và phục hồi được theo lần.</p>" +
            "<table class='tbl-ad__b'><thead><tr><th>Ô</th><th>Liên kết lúc sửa</th><th>Liên kết nay</th><th>Số sửa đang giữ</th><th>Ghi chú</th><th></th></tr></thead><tbody>" +
            ds.map(function (z, q) { return "<tr><td>" + E((z.x.HoTen || z.x.ten || "") + " · " + tenCot(z.s, z.j)) + "</td><td class='n'>" + E(soDep(z.o.GiaTriGoc)) + "</td><td class='n'><b class='do'>" + E(soDep(z.moi)) + "</b></td><td class='n'>" + E(soDep(z.o.GiaTriMoi)) + "</td><td>" + E(z.o.LyDo || "") + "</td><td style='white-space:nowrap'><button type='button' class='sl-nut is-xanhd' data-nd='moi|" + q + "'>Theo số mới</button> <button type='button' class='sl-nut' data-nd='giu|" + q + "'>Giữ số sửa</button></td></tr>"; }).join("") + "</tbody></table></div>";
        var hd = hopThoai("Số liên kết đổi ở ô đã sửa tay — " + ky().thang + "/" + ky().nam, h, [["Theo số mới tất cả", function () { chay(ds.map(function (z) { return ["moi", z]; })); return false; }, "is-xanhd"], ["Giữ tất cả", function () { chay(ds.map(function (z) { return ["giu", z]; })); return false; }], ["Đóng"]]);
        function mot(a, z) {
            var khoa = { Sheet: z.s.k, KhoaDong: khoaDong(z.x, z.i), Cot: khoaCot(z.c, z.j) };
            if (a === "moi") return goi("sl-dc-phuchoi", $.extend({ LyDo: "Chấp nhận số liên kết mới " + soDep(z.moi) + " (thay số sửa " + soDep(z.o.GiaTriMoi) + ")" }, khoa));
            return goi("sl-dc-luu", $.extend({ TenCot: z.o.TenCot, GiaTriGoc: String(z.moi), GiaTriMoi: z.o.GiaTriMoi, CapNhatGoc: 1, LyDo: "Giữ số sửa " + soDep(z.o.GiaTriMoi) + " — số liên kết đổi " + soDep(z.o.GiaTriGoc) + " → " + soDep(z.moi) + (z.o.LyDo ? " · " + z.o.LyDo : "") }, khoa));
        }
        function chay(viec) {
            if (!w.confirm("Áp dụng cho " + viec.length + " ô?")) return;
            var p = $.Deferred().resolve().promise(), demo = false;
            viec.forEach(function (v) { p = p.then(function () { return mot(v[0], v[1]).then(function (d) { if (d && d.DemoKhongGhi) demo = true; }); }); });
            p.then(function () { hd.win.close(); if (demo) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); dcKy = null; kho = {}; taiDc().then(function () { mo(dang); }); if (w.showSuccessNotify) w.showSuccessNotify("Đã cập nhật " + viec.length + " ô."); }, function (m) { showErrorNotify(m); });
        }
        hd.$w.on("click", "[data-nd]", function () { var a = this.getAttribute("data-nd").split("|"); chay([[a[0], ds[+a[1]]]]); });
    }
    $(document).on("click", "#slNguonDoi", function () { moNguonDoi(); });
    /* ===== [02/12] CHỌN PHƯƠNG ÁN cho ô bất thường (bấm ô đánh dấu): tạm ứng dự án (đề xuất / gợi ý), trừ / không trừ BH (khác tháng trước).
       Áp dụng = sửa ô có lưu vết (sl-dc-luu, comment = phương án) hoặc phục hồi về số theo công thức; phục hồi theo lần ở chuột phải ô. ===== */
    function moPhuongAn(td) {
        if (!ve || daChiKhoa()) return; var i = +td.getAttribute("data-r"), j = +td.getAttribute("data-j"), x = ve.dong[i], c = ve.s.cot[j]; if (!x || !c || x._nhom || khoaLuu(x)) return;
        var pa = [], tieu = "", k = ky(), lyDo0 = "";
        var luuO = function (sheet, cotKey, dongKey, goc, moi, ly, ten) { return goi("sl-dc-luu", { Sheet: sheet, KhoaDong: dongKey, Cot: cotKey, TenCot: ten, GiaTriGoc: String(goc), GiaTriMoi: String(moi), LyDo: ly }); };
        var veGoc = function (sheet, cotKey, dongKey, ly) { return goi("sl-dc-phuchoi", { Sheet: sheet, KhoaDong: dongKey, Cot: cotKey, LyDo: ly }); };
        if (ve.s.k === "ns3341" && c.ma === "N") {
            var z = tuMD(x) || {}, kd = khoaDong(x, i), ck = khoaCot(c, j), o = oDc(ve.s, c, j, x, i), goc = giaTriGocO(ve.s, c, j, x, i, ve.dong), dangDung = so(giaTriDc(ve.s, c, j, x, i, ve.dong));
            tieu = "Tạm ứng dự án — " + x.HoTen; lyDo0 = "3 tháng đã chi gần nhất: " + ((z.CacSo || []).map(function (q) { return "T" + q.Thang + " " + n0(q.GiaTri); }).join(" · ") || "chưa có");
            if (z.MacDinh != null) pa.push(["Theo đề xuất / mặc định: " + n0(z.MacDinh), "3 tháng bằng nhau", function () { return o ? veGoc("ns3341", ck, kd, "Chọn theo đề xuất (mặc định 3 tháng)") : null; }]);
            if (z.GoiY != null) pa.push(["Theo tháng gần nhất (" + (z.ThangGoiY || "") + "): " + n0(z.GoiY), "lấy số đã chi tháng gần nhất", function () { return so(z.GoiY) === so(goc) ? (o ? veGoc("ns3341", ck, kd, "Theo tháng gần nhất") : null) : luuO("ns3341", ck, kd, goc, so(z.GoiY), "Chọn theo tháng gần nhất " + (z.ThangGoiY || "") + " — " + lyDo0, x.HoTen + " — Tạm ứng dự án"); }]);
            pa.push(["Để trống (0)", "người làm lương nhập sau", function () { return so(goc) === 0 ? (o ? veGoc("ns3341", ck, kd, "Để trống") : null) : luuO("ns3341", ck, kd, goc, 0, "Chọn để trống — " + lyDo0, x.HoTen + " — Tạm ứng dự án"); }]);
            pa.push(["Nhập số khác…", "", function () { var v = w.prompt("Tạm ứng dự án tháng " + k.thang + "/" + k.nam + " cho " + x.HoTen + ":", dangDung || ""); if (v === null) return null; v = so(String(v).replace(/[.\s]/g, "").replace(",", ".")); return luuO("ns3341", ck, kd, goc, v, "Nhập tay — " + lyDo0, x.HoTen + " — Tạm ứng dự án"); }]);
        } else if (ve.s.k === "ns3341" && c.ma === "F") {
            var sb = SHEET_K.bhxh, cD = sb.cot[3], kd2 = khoaDong(x, i), ck2 = khoaCot(cD, 3), oD = oDc(sb, cD, 3, x, i), gocD = giaTriGocO(sb, cD, 3, x, i, ve.dong), e = ns(x, "E");
            var a0 = g(x, "NhanSuId") ? (TTTR.bh || {})["#" + String(g(x, "NhanSuId")).toLowerCase()] : undefined, bhTr = a0 == null ? (TTTR.bh || {})["@" + bo(g(x, "HoTen"))] : a0;
            tieu = "Trừ / không trừ BH — " + x.HoTen; lyDo0 = "tháng trước " + (bhTr == null ? "chưa có dòng" : so(bhTr) > 0 ? "trừ " + n0(bhTr) : "không trừ") + "; ngày công " + (n1(ns(x, "G")) || "0") + "/" + (n1(j5Cua(x)) || "0");
            if (bhTr != null) {   // [02/12] như tháng trước: trừ đúng số tháng trước (lương đóng = BH tháng trước ÷ tỷ lệ NLĐ) hoặc không trừ
                var dTr = so(bhTr) > 0 ? Math.round(so(bhTr) / (tl().nld || 0.105)) : 0;
                pa.push(["Như tháng trước (" + TTTR.nhan + "): " + (so(bhTr) > 0 ? "TRỪ " + n0(bhTr) : "KHÔNG trừ BH"), so(bhTr) > 0 ? "lương đóng BH = " + n0(dTr) : "lương đóng BH = 0",
                    function () { return Math.abs(dTr - so(gocD)) <= 1 ? (oD ? veGoc("bhxh", ck2, kd2, "Chọn như tháng trước — " + lyDo0) : null) : luuO("bhxh", ck2, kd2, gocD, dTr, "Chọn NHƯ THÁNG TRƯỚC (" + TTTR.nhan + ") — " + lyDo0, x.HoTen + " — Lương đóng bảo hiểm"); }]);
            }
            pa.push(["Theo nguyên tắc: " + (khongDongBH(x) ? "KHÔNG trừ (nghỉ ≥ 14 ngày)" : "TRỪ BH 10,5% lương đóng"), "", function () { return oD ? veGoc("bhxh", ck2, kd2, "Chọn theo nguyên tắc — " + lyDo0) : null; }]);
            pa.push(["Trừ BH (lương đóng = Lương CB " + n0(e) + ")", "theo tháng trước nếu tháng trước có trừ", function () { return luuO("bhxh", ck2, kd2, gocD, e, "Chọn TRỪ BH — " + lyDo0, x.HoTen + " — Lương đóng bảo hiểm"); }]);
            pa.push(["Không trừ BH (lương đóng = 0)", "theo tháng trước nếu tháng trước không trừ", function () { return luuO("bhxh", ck2, kd2, gocD, 0, "Chọn KHÔNG trừ BH — " + lyDo0, x.HoTen + " — Lương đóng bảo hiểm"); }]);
        } else return;
        var h = "<div class='tbl-ad'><p>" + E(lyDo0) + ".</p><p class='mo'>Chọn phương án để cập nhật — lưu vết (comment = phương án), phục hồi theo lần ở chuột phải ô.</p><div class='pa-ds'>" +
            pa.map(function (p, q) { return "<button type='button' class='sl-nut" + (q === 0 ? " is-xanhd" : "") + "' data-pa='" + q + "'><b>" + E(p[0]) + "</b>" + (p[1] ? "<small>" + E(p[1]) + "</small>" : "") + "</button>"; }).join("") + "</div></div>";
        var hd = hopThoai("Chọn phương án · " + tieu, h, [["Đóng"]], 560);
        hd.$w.on("click", "[data-pa]", function () { var kq = pa[+this.getAttribute("data-pa")][2](); hd.win.close(); if (!kq) { if (w.showSuccessNotify) w.showSuccessNotify("Giữ nguyên — đang đúng phương án đã chọn."); return; }
            kq.then(function (d) { if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (d && d.Dong) napDc(d); else { dcKy = null; } kho = {}; taiDc().then(function () { mo(dang); }); if (w.showSuccessNotify) w.showSuccessNotify("Đã cập nhật theo phương án (lưu vết)."); }, function (m) { showErrorNotify(m); }); });
    }
    $("#slThan").on("click", "td.sx-goiy[data-r], td.sx-dexuat[data-r], td.sx-bhgoiy[data-r]", function () { moPhuongAn(this); });
    /* ===== [05/12] SỐ BẤT THƯỜNG TỰ PHÁT HIỆN → XÁC NHẬN «số thực tế» (lý do, lưu vết, bỏ xác nhận được; xác nhận gắn thực lĩnh lúc đó — số đổi thì cảnh báo hiện lại).
       KHÔNG sửa số bảng lương, làm được cả tháng đã chi. Ngưỡng: Cấu hình chung › LUONG_BATTHUONG. ===== */
    /* ===== [05/12] KIỂM TRA SỐ BẤT THƯỜNG theo yêu cầu (nút «⚠ Bất thường») — không tính khi mở sheet (hiệu năng). Danh sách CHỈ dòng bất thường;
       xác nhận «số thực tế» (lý do, lưu vết, bỏ được; gắn thực lĩnh lúc đó — số đổi thì cảnh báo hiện lại). KHÔNG sửa số, làm được cả tháng đã chi. ===== */
    function demBT() { var m = BTKQ[ky().nam + "-" + ky().thang], n = m ? Object.keys(m).filter(function (q) { return !m[q].XacNhan; }).length : 0; $("#slKiemBT").toggleClass("is-canh", n > 0).find("b").text(n ? " " + n : ""); }
    function kiemBT(hienDs) {
        var k = ky(), $b = $("#slKiemBT").prop("disabled", true);
        return goi("bt-ds", {}).then(function (d) { var m = {}; ((d && d.Dong) || []).forEach(function (z) { if (z.NhanSuId) m[String(z.NhanSuId).toLowerCase()] = z; });
            BTKQ[k.nam + "-" + k.thang] = m; demBT();
            if (ve) mo(dang);
            if (hienDs) dsBT(d);
            return d;
        }, function (e) { showErrorNotify(e || "Không kiểm tra được."); }).always(function () { $b.prop("disabled", false); });
    }
    function dsBT(d) {
        var ds = (d && d.Dong) || [], k = ky();
        var h = "<div class='tbl-ad'><p>Tháng " + k.thang + "/" + k.nam + " — đã kiểm " + ((d && d.SoDongKiem) || 0) + " dòng bảng lương: " + (ds.length ? "<b class='do'>" + ds.length + " dòng bất thường</b> (" + ds.filter(function (z) { return z.XacNhan; }).length + " đã xác nhận số thực tế)." : "<b class='ok'>✓ không có số bất thường.</b>") + "</p>" +
            (ds.length ? "<table class='tbl-ad__b'><thead><tr><th>Nhân sự</th><th>Thực lĩnh</th><th>Mức thường</th><th>Bất thường</th><th></th></tr></thead><tbody>" + ds.map(function (z, q) {
                return "<tr><td>" + E(z.HoTen) + " <small class='mo'>" + E(z.MaNhanSu || "") + "</small></td><td class='n'>" + n0b0(so(z.ThucLinh)) + "</td><td class='n'>" + (z.MucThuong == null ? "—" : n0(so(z.MucThuong))) + "</td><td>" +
                    (z.CanhBao || []).map(function (c) { return "<div class='do'>⚠ " + E(c.MoTa) + "</div>"; }).join("") + (z.XacNhan ? "<div class='ok'>✓ Số thực tế: " + E(z.XacNhan.LyDo) + " <small class='mo'>(" + E(z.XacNhan.Nguoi || "") + ", " + E(z.XacNhan.Ngay || "") + ")</small></div>" : "") + "</td>" +
                    "<td><button type='button' class='sl-nut' data-btq='" + q + "'>" + (z.XacNhan ? "Xem / bỏ xác nhận" : "Xác nhận số thực tế") + "</button></td></tr>"; }).join("") + "</tbody></table>" : "") +
            "<p class='mo'>Ngưỡng: Hệ thống › Cấu hình › Cấu hình chung (Tự động đánh dấu số lương bất thường). Chỉ đánh dấu, không sửa số.</p></div>";
        var hd = hopThoai("Kiểm tra số lương bất thường · tháng " + k.thang + "/" + k.nam, h, [["Đóng"]], 900);
        hd.$w.on("click", "[data-btq]", function () { hd.win.close(); moBT(ds[+this.getAttribute("data-btq")]); });
    }
    function moBT(z) {
        if (!z || !z.BangLuongId) return; var xn = z.XacNhan, k = ky();
        var h = "<div class='tbl-ad'><p><b>" + E(z.HoTen) + "</b> · tháng " + k.thang + "/" + k.nam + " · thực lĩnh <b>" + n0b0(so(z.ThucLinh)) + "</b>" + (z.MucThuong == null ? "" : " · mức thường " + n0(so(z.MucThuong))) + "</p><ul>" +
            (z.CanhBao || []).map(function (c) { return "<li class='do'>⚠ " + E(c.MoTa) + "</li>"; }).join("") + "</ul>" +
            (xn ? "<p class='ok'>✓ Đã xác nhận số thực tế: " + E(xn.LyDo) + " <small class='mo'>(" + E(xn.Nguoi || "") + ", " + E(xn.Ngay || "") + ")</small></p>"
                : "<label class='d-block'>Lý do xác nhận số thực tế (bắt buộc)<textarea class='form-control' id='slBtLyDo' rows='2' placeholder='VD: tạm ứng dự án đợt lớn, đã chuyển khoản đúng số'></textarea></label>") +
            "<p class='mo'>Chỉ đánh dấu — không sửa số bảng lương.</p><div id='slBtLs' class='mo'>Đang tải lịch sử…</div></div>";
        var xong = function (p) { p.then(function (d) { if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify((d && d.ThongBao) || "Đã cập nhật."); kiemBT(false); }, function (e) { showErrorNotify(e || "Không thực hiện được."); }); };
        hopThoai("Số bất thường · " + z.HoTen, h, xn
            ? [["Đóng"], ["Bỏ xác nhận", function () { var ly = w.prompt("Lý do bỏ xác nhận:", ""); if (ly === null) return false; xong(goi("bt", { HanhDong: "BOXACNHAN", Id: xn.Id, LyDo: ly })); }]]
            : [["Đóng"], ["Xác nhận số thực tế", function ($w) { var lyDo = $.trim($w.find("#slBtLyDo").val()); if (!lyDo) { showErrorNotify("Ghi lý do xác nhận số thực tế."); return false; } xong(goi("bt", { HanhDong: "XACNHAN", BangLuongId: z.BangLuongId, LyDo: lyDo })); }, "is-xanhd"]], 620);
        goi("bt-ds", { HanhDong: "LS", BangLuongId: z.BangLuongId }).then(function (d) { var ds = d || [];
            $("#slBtLs").html(ds.length ? "<table class='sx'><thead><tr class='sx-dau'><th>Lúc</th><th>Người</th><th>Thực lĩnh</th><th>Lý do</th><th>Trạng thái</th></tr></thead><tbody>" + ds.map(function (q) { return "<tr><td>" + E(q.NgayXacNhan || "") + "</td><td>" + E(q.NguoiXacNhan || "") + "</td><td class='sx-n'>" + n0b0(so(q.ThucLinh)) + "</td><td>" + E(q.LyDo || "") + "</td><td>" + (q.IsDeleted ? "Đã bỏ" + (q.NguoiBo ? " · " + E(q.NguoiBo) + " " + E(q.NgayBo || "") : "") + (q.LyDoBo ? " — " + E(q.LyDoBo) : "") : "Hiệu lực") + "</td></tr>"; }).join("") + "</tbody></table>" : "Chưa có lần xác nhận nào.");
        }, function () { $("#slBtLs").text(""); });
    }
    $("#slKiemBT").on("click", function () { kiemBT(true); });
    /* ===== [06/12] CHI SAI — lương tháng ĐÃ CHI (HR_LUONG_KY_CHITRA = 1): số đã chuyển ≠ phải trả (thực lĩnh + tạm ứng lương + chuyển gộp),
       chưa chuyển / chuyển ngoài bảng lương, bảng lương sửa sau khi chi (so bản chốt lúc chi), sai công thức, bất thường chưa xác nhận, trả người đã nghỉ.
       Job 30' tự kiểm từ T11/2026 + chuông; mở sheet chỉ ĐỌC kết quả lần kiểm gần nhất (cs-ds DEM, nhẹ); bấm nút = kiểm ngay (DS).
       Xác nhận «đã xử lý» (lý do, lưu vết, bỏ được; gắn vân tay số — số đổi thì cảnh báo hiện lại). KHÔNG sửa số. SQL: luong_chisai_canhbao_06-12.sql ===== */
    var CSKQ = {}, CS_MO = /[?&]chisai=1/.test(location.search);
    function demCS() {
        var k = ky(), key = k.nam + "-" + k.thang, $b = $("#slChiSai");
        if ($b.prop("hidden")) return;
        var ve1 = function (d) { var n = (d && d.ChuaXuLy) || 0; $b.toggleClass("is-canh", n > 0).find("b").text(n ? " " + n : ""); };
        if (CSKQ[key]) return ve1(CSKQ[key]);
        CSKQ[key] = { ChuaXuLy: 0 };
        goi("cs-ds", { HanhDong: "DEM" }).then(function (d) { CSKQ[key] = d || { ChuaXuLy: 0 }; if (ky().nam + "-" + ky().thang === key) ve1(CSKQ[key]);
            if (CS_MO) { CS_MO = false; kiemCS(); } }, function () { delete CSKQ[key]; });
    }
    function kiemCS() {
        var k = ky(), $b = $("#slChiSai").prop("disabled", true);
        return goi("cs-ds", { HanhDong: "DS" }).then(function (d) { CSKQ[k.nam + "-" + k.thang] = d || {}; demCS(); dsCS(d); return d; },
            function (e) { showErrorNotify(e || "Không kiểm tra được."); }).always(function () { $b.prop("disabled", false); });
    }
    function dsCS(d) {
        d = d || {}; var ds = d.Dong || [], k = ky(), chua = ds.filter(function (z) { return !z.XacNhan; }).length;
        var nguon = d.NguonTra === "TRALUONG" ? "sao kê / file chuyển khoản đã nhập" : d.NguonTra === "CK" ? "danh sách chuyển khoản" : "chưa có số chuyển khoản";
        var h = "<div class='tbl-ad'><p>Tháng " + k.thang + "/" + k.nam + " — " + (d.DaChi ? "<b>đã xác nhận chi</b>" + (d.NgayChi ? " (" + E(d.NgayChi) + ")" : "") : "<b class='do'>chưa xác nhận chi</b> (chỉ xem trước)") +
            " · số đã chuyển theo: " + nguon + (d.DaChot ? " · đã chốt số lúc chi" : "") + "<br>" +
            (ds.length ? "<b class='do'>" + chua + " cảnh báo chưa xử lý</b>" + (ds.length > chua ? " · " + (ds.length - chua) + " đã xử lý" : "") : "<b class='ok'>✓ không thấy chi sai.</b>") + "</p>" +
            (d.TuDong ? "" : "<p class='mo'>Tháng trước " + E(d.TuThang || "") + ": không tự cảnh báo (số chuyển khoản cũ nhập từ Drive còn thiếu) — chỉ xem khi bấm.</p>") +
            (ds.length ? "<table class='tbl-ad__b'><thead><tr><th>Nhân sự</th><th>Loại</th><th>Chi tiết</th><th>Phải trả</th><th>Đã chuyển / hiện tại</th><th></th></tr></thead><tbody>" + ds.map(function (z, q) {
                return "<tr><td>" + (z.HoTen ? E(z.HoTen) + " <small class='mo'>" + E(z.MaNhanSu || "") + "</small>" : "<i>Cả tháng</i>") + "</td><td>" + E(z.TenMa || z.Ma) + "</td><td><div class='" + (z.XacNhan ? "mo" : "do") + "'>" + E(z.MoTa) + "</div>" +
                    (z.XacNhan ? "<div class='ok'>✓ Đã xử lý: " + E(z.XacNhan.LyDo) + " <small class='mo'>(" + E(z.XacNhan.Nguoi || "") + ", " + E(z.XacNhan.Ngay || "") + ")</small></div>" : "") + "</td>" +
                    "<td class='n'>" + (z.PhaiTra == null ? "—" : n0b0(so(z.PhaiTra))) + "</td><td class='n'>" + (z.DaTra == null ? "—" : n0b0(so(z.DaTra))) + "</td>" +
                    "<td><button type='button' class='sl-nut' style='white-space:nowrap;min-width:max-content' data-csq='" + q + "'>" + (z.XacNhan ? "Xem / bỏ" : "Đã xử lý…") + "</button></td></tr>"; }).join("") + "</tbody></table>" : "") +
            "<p class='mo'>Phải trả = thực lĩnh + tạm ứng lương đã chi trước + chuyển gộp qua tổ trưởng. Sai số cho phép, tháng bắt đầu, người nhận chuông: Cấu hình chung › LUONG_CHISAI. Chỉ đánh dấu, không sửa số.</p></div>";
        var hd = hopThoai("Kiểm tra chi sai · lương tháng " + k.thang + "/" + k.nam, h, [["Đóng"], ["Lịch sử xác nhận", function () { lsCS(); return false; }]], 1000);
        hd.$w.on("click", "[data-csq]", function () { hd.win.close(); moCS(ds[+this.getAttribute("data-csq")]); });
    }
    function lsCS() {
        var k = ky();
        goi("cs-ds", { HanhDong: "LS" }).then(function (d) { var ds = d || [];
            hopThoai("Lịch sử xác nhận chi sai · tháng " + k.thang + "/" + k.nam, "<div class='tbl-ad'>" + (ds.length ? "<table class='sx'><thead><tr class='sx-dau'><th>Lúc</th><th>Người</th><th>Nhân sự</th><th>Cảnh báo</th><th>Lý do</th><th>Trạng thái</th></tr></thead><tbody>" + ds.map(function (q) {
                return "<tr><td>" + E(q.NgayXacNhan || "") + "</td><td>" + E(q.NguoiXacNhan || "") + "</td><td>" + E(q.HoTen || "Cả tháng") + "</td><td>" + E(q.MoTa || q.Ma) + "</td><td>" + E(q.LyDo || "") + "</td><td>" +
                    (q.IsDeleted ? "Đã bỏ" + (q.NguoiBo ? " · " + E(q.NguoiBo) + " " + E(q.NgayBo || "") : "") + (q.LyDoBo ? " — " + E(q.LyDoBo) : "") : "Hiệu lực") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p>Chưa có lần xác nhận nào.</p>") + "</div>", [["Đóng"]], 900);
        }, function (e) { showErrorNotify(e || "Không tải được lịch sử."); });
    }
    function moCS(z) {
        if (!z) return; var xn = z.XacNhan, k = ky();
        var h = "<div class='tbl-ad'><p><b>" + E(z.HoTen || "Cả tháng") + "</b> · tháng " + k.thang + "/" + k.nam + " · " + E(z.TenMa || z.Ma) + "</p><p class='do'>⚠ " + E(z.MoTa) + "</p>" +
            (xn ? "<p class='ok'>✓ Đã xử lý: " + E(xn.LyDo) + " <small class='mo'>(" + E(xn.Nguoi || "") + ", " + E(xn.Ngay || "") + ")</small></p>"
                : "<label class='d-block'>Đã xử lý thế nào / vì sao đúng (bắt buộc)<textarea class='form-control' id='slCsLyDo' rows='2' placeholder='VD: đã thu hồi 50tr ngày 05/12 · chuyển thừa là tạm ứng dự án đã duyệt · chi bổ sung đợt 2'></textarea></label>") +
            "<p class='mo'>Chỉ đánh dấu — không sửa số bảng lương / chuyển khoản. Số liệu đổi thì cảnh báo hiện lại.</p></div>";
        var xong = function (p) { p.then(function (d) { if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); if (w.showSuccessNotify) w.showSuccessNotify((d && d.ThongBao) || "Đã cập nhật."); kiemCS(); }, function (e) { showErrorNotify(e || "Không thực hiện được."); }); };
        hopThoai("Chi sai · " + (z.HoTen || "cả tháng"), h, xn
            ? [["Đóng"], ["Bỏ xác nhận", function () { var ly = w.prompt("Lý do bỏ xác nhận:", ""); if (ly === null) return false; xong(goi("cs", { HanhDong: "BOXACNHAN", Id: xn.Id, LyDo: ly })); }]]
            : [["Đóng"], ["Xác nhận đã xử lý", function ($w) { var lyDo = $.trim($w.find("#slCsLyDo").val()); if (!lyDo) { showErrorNotify("Ghi cách đã xử lý / lý do."); return false; }
                xong(goi("cs", { HanhDong: "XACNHAN", NhanSuId: z.NhanSuId || null, Ma: z.Ma, VanTay: z.VanTay, MoTa: z.MoTa, LyDo: lyDo })); }, "is-xanhd"]], 640);
    }
    $("#slChiSai").on("click", function () { kiemCS(); });
    /* ===== [10/12] TRUY THU CUỐI NĂM theo trừ điểm KPI «thiếu chấm công» — xem như tạm ứng đã chi, thu hồi cuối năm.
       Tháng đã chi KHÔNG đổi số; chỉ lập đề xuất: ngày V bị trừ điểm (≤ điểm trừ ÷ điểm/ngày) × đơn giá ngày (lương + cơm + xăng ÷ ngày công chuẩn).
       Kế toán (Duyệt Lương) / ceo: lập đề xuất, sửa giảm (lý do), duyệt (KT → 1, ceo → 2), bỏ / trả lại (lý do), phục hồi theo lần. Người chỉ Xem: chỉ xem.
       Chưa làm: thu thực tế (trừ thưởng / khấu trừ kỳ sau). SQL: DOCUMENTS/NhanSu/Luong/truythu_cuoinam_kpi_10-12.sql ===== */
    var TT_TT = { 0: ["Gợi ý", "mo"], 1: ["KT duyệt", "ok"], 2: ["CEO duyệt", "ok"], 9: ["Đã bỏ", "mo"] }, TT_LOC = "tat";
    function moTT(d) {
        var p = d ? $.Deferred().resolve(d) : goi("tt-ds", { HanhDong: "DS" });
        var $b = $("#slTruyThu").prop("disabled", true);
        p.then(dsTT, function (e) { showErrorNotify(e || "Không tải được nhắc nhở."); }).always(function () { $b.prop("disabled", false); });
    }
    function ttSo(z) { return z.TrangThai === 9 ? 0 : so(z.SoTienDuyet != null ? z.SoTienDuyet : z.SoTienGoiY); }
    function dsTT(d) {
        d = d || {}; var tat = d.Dong || [], kt = !!d.LaKeToan, ceo = !!d.LaCeo, nam = d.Nam || ky().nam;
        var dem = function (f) { return tat.filter(f).length; }, tong = function (f) { return tat.filter(f).reduce(function (a, z) { return a + ttSo(z); }, 0); };
        var loc = { tat: [function () { return true; }, "Tất cả"], goi: [function (z) { return z.TrangThai === 0; }, "Gợi ý"], kt: [function (z) { return z.TrangThai === 1; }, "KT duyệt"],
            ceo: [function (z) { return z.TrangThai === 2; }, "CEO duyệt"], bo: [function (z) { return z.TrangThai === 9; }, "Đã bỏ"], lech: [function (z) { return z.GoiYMoi != null; }, "Gợi ý lệch"] };
        if (!loc[TT_LOC]) TT_LOC = "tat";
        var ds = tat.filter(loc[TT_LOC][0]);
        var daTru = tat.reduce(function (a, z) { return a + so(z.DaThu); }, 0);
        var h = "<div class='tbl-ad sl-tt'><p>Năm " + nam + " · tháng đã chi: " + E(d.ThangDaChi || "—") + " · <b>" + tat.length + "</b> dòng · đề xuất thu <b class='do'>" + n0b0(tong(function () { return true; })) + "</b>" +
            " · đã ceo duyệt <b class='ok'>" + n0b0(tong(function (z) { return z.TrangThai === 2; })) + "</b>" + (d.DaChotThuong ? " · thưởng năm đã chốt" : "") + (daTru ? " · đã thu <b class='ok'>" + n0b0(daTru) + "</b>" : "") +
            " · trần khấu trừ mỗi kỳ <b>" + so(d.TranPhanTram || 90) + "%</b> thực lĩnh</p>" +
            ((d.KyKhauTru || []).length ? "<p>Đã khấu trừ vào kỳ lương: " + d.KyKhauTru.map(function (q) {
                return "<span class='sl-tt__ky'>" + q.KyThang + "/" + q.KyNam + ": <b>" + n0b0(so(q.SoTien)) + "</b> · " + q.SoNguoi + " người" + (q.LechBangLuong ? " <b class='do' title='Bảng lương kỳ này có khấu trừ khác nhỏ hơn số nhắc nhở đã ghi (bị tính lại / đồng bộ khoán đè?) — chạy lại khấu trừ kỳ này'>⚠ lệch " + q.LechBangLuong + "</b>" : "") +
                    (kt && q.GoDuoc ? " <button type='button' class='sl-nut' data-ttgo='" + q.KyNam + "-" + q.KyThang + "'>Gỡ</button>" : q.GoDuoc ? "" : " <small class='mo'>(đã duyệt / chi — giữ)</small>") + "</span>"; }).join(" ") + "</p>" : "") +
            "<p class='sl-tt__loc'>" + Object.keys(loc).map(function (k) { var n = dem(loc[k][0]); return (k === "lech" && !n) ? "" : "<button type='button' class='sl-nut" + (k === TT_LOC ? " is-chon" : "") + "' data-ttloc='" + k + "'>" + loc[k][1] + " <b>" + n + "</b></button>"; }).join("") + "</p>" +
            (ds.length ? "<table class='tbl-ad__b'><thead><tr>" + (kt ? "<th><input type='checkbox' data-tttat aria-label='Chọn tất cả'></th>" : "") +
                "<th>Nhân sự</th><th>Tháng</th><th title='Ngày vắng (V) bị trừ điểm / số ngày tính thu'>Ngày V / tính</th><th>Điểm trừ</th><th>Đơn giá ngày</th><th>Gợi ý</th><th>Duyệt</th><th>Trạng thái</th><th>Lý do</th>" + (kt ? "<th></th>" : "") + "</tr></thead><tbody>" +
                ds.map(function (z) { var t = TT_TT[z.TrangThai] || ["?", ""], i = tat.indexOf(z);
                    return "<tr" + (z.TrangThai === 9 ? " class='mo'" : "") + ">" + (kt ? "<td><input type='checkbox' data-ttc='" + i + "' aria-label='Chọn'></td>" : "") +
                        "<td>" + E(z.HoTen || z.UserName || "") + " <small class='mo'>" + E(z.UserName || "") + (z.PhongBan ? " · " + E(z.PhongBan) : "") + "</small></td><td class='n'>" + z.Thang + "</td>" +
                        "<td class='n' title='Ngày V: " + E(z.NgayDs || "") + "'>" + z.SoNgayV + " / <b>" + so(z.SoNgay) + "</b></td><td class='n'>−" + so(z.DiemTru) + "</td><td class='n'>" + n0b0(so(z.DonGia)) + "</td>" +
                        "<td class='n'>" + (so(z.SoTienGoiY) || !(so(z.SoTienGoc) > 0) ? n0b0(so(z.SoTienGoiY)) : "<span class='ok' style='font-weight:600'>chỉ nhắc</span>") +
                        (z.SoTienGoc != null && so(z.SoTienGoc) > so(z.SoTienGoiY) ? "<div class='ok' style='white-space:normal;max-width:230px;margin-left:auto;line-height:1.3' title='Khuyến khích chuyên cần (số gạch = trước khuyến khích)'><s>" + n0b0(so(z.SoTienGoc)) + "</s> <small>" + E(z.GiamGhiChu || "") + "</small></div>" : "") +
                        (z.GoiYMoi != null ? "<div class='do' title='Dữ liệu đổi sau khi duyệt (trưởng phòng sửa X / lương đổi) — xem lại'>mới: " + n0b0(so(z.GoiYMoi)) + "</div>" : "") + "</td>" +
                        "<td class='n'>" + (z.SoTienDuyet == null ? "—" : "<b>" + n0b0(so(z.SoTienDuyet)) + "</b>") + (so(z.DaTruThuong) ? "<div class='ok' title='" + E((z.NguoiThu || "") + " " + (z.NgayThu || "")) + "'>đã trừ thưởng " + n0b0(so(z.DaTruThuong)) + "</div>" : "") +
                        (so(z.DaKhauTru) ? "<div class='ok'>khấu trừ " + n0b0(so(z.DaKhauTru)) + " <small>(kỳ " + E(z.KyKhauTruDs || "") + ")</small></div>" : "") +
                        (z.TrangThai === 2 && so(z.SoTienDuyet) - so(z.DaThu) > 0 && so(z.DaThu) ? "<div class='do'>còn nợ " + n0b0(so(z.SoTienDuyet) - so(z.DaThu)) + "</div>" : "") + "</td>" +
                        "<td><span class='" + t[1] + "'>" + t[0] + "</span>" + (z.NguoiCeo ? "<div><small class='mo'>" + E(z.NguoiCeo) + " " + E(z.NgayCeo || "") + "</small></div>" : z.NguoiKT ? "<div><small class='mo'>" + E(z.NguoiKT) + " " + E(z.NgayKT || "") + "</small></div>" : "") + "</td>" +
                        "<td><small>" + E(z.LyDo || "") + "</small></td>" +
                        (kt ? "<td>" + (z.TrangThai !== 9 && !z.DaThu && (z.TrangThai !== 2 || ceo) ? "<button type='button' class='sl-nut' style='white-space:nowrap;min-width:max-content' data-ttsua='" + i + "'>Sửa số</button>" : "") + "</td>" : "") + "</tr>"; }).join("") + "</tbody></table>"
                : "<p class='mo' style='text-align:center;padding:24px 0'>Không có dữ liệu" + (tat.length ? " theo lọc này." : (kt ? " — bấm «Lập đề xuất» để tính từ điểm trừ KPI các tháng đã chi." : ".")) + "</p>") +
            "<p class='mo'><b>Đây là nhắc nhở để nhân viên có ý thức — chưa chắc trừ, cuối năm xem lại.</b> Bấm «Lập đề xuất» thì từng người nhận chuông nhắc (mỗi tháng một lần, link «Công của tôi» để gửi bổ sung công nếu sai). " + ttKK(d.KhuyenKhich) + "Chỉ tính tháng đã chi; số ngày = ngày V bị trừ điểm «thiếu chấm công» (không quá điểm trừ ÷ điểm/ngày); đơn giá = (lương theo ngày công + cơm + xăng) ÷ ngày công chuẩn, làm tròn nghìn. " +
            "Bảng lương tháng đã chi giữ nguyên. Thu theo thứ tự: số ceo đã duyệt tự <b>trừ vào thưởng cuối năm khi chốt thưởng</b> (Điểm đánh giá › Thưởng cuối năm), còn nợ thì <b>«Khấu trừ kỳ lương»</b> vào ô Khấu trừ khác của kỳ chưa duyệt / chưa chi, mỗi kỳ tối đa trần % thực lĩnh (chạy lại cùng kỳ = tính lại; Gỡ trả lại như cũ). Dòng đã thu khoá.</p></div>";
        var chon = function ($w) { return $w.find("[data-ttc]:checked").map(function () { return tat[+this.getAttribute("data-ttc")].Id; }).get(); };
        var lam = function (hd2, $w, win, can) {
            var ids = chon($w); if (!ids.length) { showErrorNotify("Chọn dòng trước."); return false; }
            var chay = function (ly) { goi("tt", { HanhDong: hd2, Ids: ids, LyDo: ly || null }).then(function (r) { if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                if (w.showSuccessNotify) w.showSuccessNotify("Đã cập nhật " + ids.length + " dòng."); win.close(); dsTT(r); }, function (e) { showErrorNotify(e || "Không thực hiện được."); }); };
            if (!can) { chay(); return false; }
            ttLyDo(hd2 === "BO" ? "Bỏ nhắc nhở " + ids.length + " dòng" : "Trả lại " + ids.length + " dòng về gợi ý", "", null, function (ly) { chay(ly); }); return false;
        };
        var nut = [["Đóng"], ["Lịch sử", function () { lsTT(nam, kt); return false; }]];
        if (kt) nut.push(["Cấu hình", function ($w, win) { ttCauHinh(d, win); return false; }], ["Khấu trừ kỳ lương…", function ($w, win) { ttKhauTru(d, win); return false; }]);
        if (kt) nut.push(["Lập đề xuất", function ($w, win) { goi("tt", { HanhDong: "GOIY" }).then(function (r) { if (w.showSuccessNotify) w.showSuccessNotify("Đã lập lại đề xuất từ điểm trừ KPI."); win.close(); dsTT(r); },
                function (e) { showErrorNotify(e || "Không lập được."); }); return false; }],
            ["Bỏ", function ($w, win) { return lam("BO", $w, win, true); }], ["Trả lại", function ($w, win) { return lam("TRALAI", $w, win, true); }],
            [ceo ? "CEO duyệt" : "KT duyệt", function ($w, win) { return lam("DUYET", $w, win, false); }, "is-xanhd"]);
        var hd = hopThoai("Nhắc nhở chấm công (trừ điểm KPI — chưa chắc trừ, xem lại cuối năm) · " + nam, h, nut, 1180);
        hd.$w.on("click", "[data-ttgo]", function () { var k2 = this.getAttribute("data-ttgo").split("-");
                if (!w.confirm("Gỡ khấu trừ nhắc nhở kỳ " + k2[1] + "/" + k2[0] + "? Bảng lương kỳ đó trả lại thực lĩnh như trước khi trừ.")) return;
                goi("tt", { HanhDong: "HUYKHAUTRU", Nam: nam, KyNam: +k2[0], KyThang: +k2[1] }).then(function (r) { if (w.showSuccessNotify) w.showSuccessNotify("Đã gỡ khấu trừ kỳ " + k2[1] + "/" + k2[0] + "."); hd.win.close(); dsTT(r); }, function (e) { showErrorNotify(e || "Không gỡ được."); }); })
            .on("click", "[data-ttloc]", function () { TT_LOC = this.getAttribute("data-ttloc"); hd.win.close(); dsTT(d); })
            .on("change", "[data-tttat]", function () { hd.$w.find("[data-ttc]").prop("checked", this.checked); })
            .on("click", "[data-ttsua]", function () { var z = tat[+this.getAttribute("data-ttsua")];
                ttLyDo("Sửa số nhắc nhở · " + (z.HoTen || z.UserName) + " · T" + z.Thang, "Gợi ý " + n0b0(so(z.SoTienGoiY)) + " — chỉ được giảm, không vượt gợi ý.", z.SoTienDuyet != null ? z.SoTienDuyet : z.SoTienGoiY, function (ly, tien) {
                    goi("tt", { HanhDong: "SUA", Id: z.Id, SoTien: tien, LyDo: ly }).then(function (r) { if (w.showSuccessNotify) w.showSuccessNotify("Đã sửa."); hd.win.close(); dsTT(r); }, function (e) { showErrorNotify(e || "Không sửa được."); }); }); });
    }
    /* 10/12 bản 7: khuyến khích chuyên cần (chủ dự án «việc trừ hãy tính toán làm sao khuyến khích mọi người làm tốt») */
    function ttKK(k) {
        k = k || {}; var a = [];
        if (k.LanDauChiNhac !== false) a.push("tháng đầu tiên có ngày vắng chỉ nhắc");
        if (so(k.MienNgayDauNam)) a.push("miễn " + so(k.MienNgayDauNam) + " ngày vắng đầu năm");
        if (so(k.TienBoGiamPhanTram)) a.push("mỗi tháng sau chấm công đầy đủ giảm " + so(k.TienBoGiamPhanTram) + "%");
        if (so(k.ThuongChuyenCan)) a.push("cả năm không vắng (≥ " + so(k.ChuyenCanSoThangToiThieu || 6) + " tháng) thưởng chuyên cần " + n0b0(so(k.ThuongChuyenCan)));
        return a.length ? "<b>Khuyến khích chuyên cần:</b> " + a.join(" · ") + " (số gạch = trước khuyến khích). " : "";
    }
    function ttCauHinh(d, winCha) {
        var k = d.KhuyenKhich || {}, ceo = !!d.LaCeo;
        hopThoai("Cấu hình nhắc nhở chấm công", "<div class='tbl-ad'><label class='d-block'>Mỗi kỳ lương trừ tối đa (% thực lĩnh của người đó)<input type='number' class='form-control' id='slTtTran' min='1' max='100' step='1' value='" + so(d.TranPhanTram || 90) + "'></label>" +
            "<p class='mo'>Mặc định 90%. Áp dụng cho lần «Khấu trừ kỳ lương» sau; kỳ đã khấu trừ muốn theo trần mới thì chạy lại kỳ đó.</p>" +
            "<h4 style='margin:10px 0 6px'>Khuyến khích chuyên cần</h4>" +
            "<label class='d-block'><input type='checkbox' id='slTtLanDau'" + (k.LanDauChiNhac !== false ? " checked" : "") + "> Tháng đầu tiên trong năm có ngày vắng chỉ nhắc, không tính tiền</label>" +
            "<label class='d-block'>Miễn số ngày vắng đầu năm (sau tháng đầu)<input type='number' class='form-control' id='slTtMien' min='0' max='60' step='1' value='" + so(k.MienNgayDauNam != null ? k.MienNgayDauNam : 3) + "'></label>" +
            "<label class='d-block'>Mỗi tháng sau chấm công đầy đủ, giảm (% số tiền tháng có vắng)<input type='number' class='form-control' id='slTtGiam' min='0' max='100' step='5' value='" + so(k.TienBoGiamPhanTram != null ? k.TienBoGiamPhanTram : 50) + "'></label>" +
            "<label class='d-block'>Thưởng chuyên cần cả năm (đồng, 0 = chưa bật" + (ceo ? "" : " — chỉ ceo đặt") + ")<input type='number' class='form-control' id='slTtThuongCC' min='0' step='50000' value='" + so(k.ThuongChuyenCan) + "'" + (ceo ? "" : " disabled") + "></label>" +
            "<label class='d-block'>Xét thưởng chuyên cần khi có ít nhất (tháng có bảng công)<input type='number' class='form-control' id='slTtMinThang' min='1' max='12' step='1' value='" + so(k.ChuyenCanSoThangToiThieu || 6) + "'></label>" +
            "<p class='mo'>Áp dụng khi bấm «Lập đề xuất» lần sau (dòng đã duyệt chỉ ghi «gợi ý mới» để kế toán giảm). Thưởng chuyên cần cộng vào Thưởng cuối năm khi chốt. Cũng sửa được ở Cấu hình hệ thống › Cấu hình chung.</p></div>",
            [["Huỷ"], ["Lưu", function ($w) { var t = Number($w.find("#slTtTran").val()); if (!(t > 0 && t <= 100)) { showErrorNotify("Trần nhập từ 1 đến 100%."); return false; }
                var ts = { HanhDong: "CAUHINH", Nam: d.Nam, TranPhanTram: t, LanDauChiNhac: $w.find("#slTtLanDau").prop("checked"), MienNgayDauNam: Number($w.find("#slTtMien").val()) || 0,
                    TienBoGiamPhanTram: Number($w.find("#slTtGiam").val()) || 0, ChuyenCanSoThangToiThieu: Number($w.find("#slTtMinThang").val()) || 6 };
                if (ceo) ts.ThuongChuyenCan = Number($w.find("#slTtThuongCC").val()) || 0;
                goi("tt", ts).then(function (r) { if (w.showSuccessNotify) w.showSuccessNotify("Đã lưu cấu hình nhắc nhở chấm công."); winCha.close(); dsTT(r); }, function (e) { showErrorNotify(e || "Không lưu được."); }); }, "is-xanhd"]], 560);
    }
    function ttKhauTru(d, winCha) {
        var g = d.KyGoiY || {}, gt = g.Nam ? g.Nam + "-" + ("0" + g.Thang).slice(-2) : "";
        var no = (d.Dong || []).filter(function (z) { return z.TrangThai === 2; }).reduce(function (a, z) { return a + Math.max(0, so(z.SoTienDuyet) - so(z.DaThu)); }, 0);
        var cho = (d.Dong || []).filter(function (z) { return z.TrangThai === 0 || z.TrangThai === 1; }).length;
        var h = "<div class='tbl-ad'><p>Còn nợ (ceo đã duyệt − đã thu): <b class='do'>" + n0b0(no) + "</b>" + (cho ? " · <span class='mo'>" + cho + " dòng chưa ceo duyệt không được trừ</span>" : "") + "</p>" +
            "<label class='d-block'>Kỳ lương khấu trừ (chưa duyệt / chưa chi)<input type='month' class='form-control' id='slTtKy' value='" + gt + "'></label>" +
            "<p class='mo'>Ghi vào ô «Khấu trừ khác» bảng lương kỳ đó (thực lĩnh giảm tương ứng), mỗi người tối đa <b>" + so(d.TranPhanTram || 90) + "%</b> thực lĩnh kỳ đó, tháng sớm trừ trước. Chạy lại cùng kỳ = gỡ rồi tính lại. Người chưa có bảng lương kỳ đó thì để kỳ sau.</p>" +
            (!d.DaChotThuong ? (d.LaCeo ? "<label class='d-block'><input type='checkbox' id='slTtBoQua'> Không chờ thưởng cuối năm (thưởng năm " + d.Nam + " chưa chốt)</label>" : "<p class='do'>Thưởng cuối năm " + d.Nam + " chưa chốt — số đã duyệt trừ vào thưởng trước; chỉ ceo khấu trừ không chờ thưởng.</p>") : "") + "</div>";
        hopThoai("Khấu trừ nhắc nhở vào kỳ lương", h, [["Huỷ"], ["Khấu trừ", function ($w) {
            var v = String($w.find("#slTtKy").val() || ""), m = /^(\d{4})-(\d{2})$/.exec(v); if (!m) { showErrorNotify("Chọn kỳ lương."); return false; }
            goi("tt", { HanhDong: "KHAUTRU", Nam: d.Nam, KyNam: +m[1], KyThang: +m[2], BoQuaThuong: $w.find("#slTtBoQua").prop("checked") === true }).then(function (r) {
                var ky2 = ((r && r.KyKhauTru) || []).filter(function (q) { return q.KyNam === +m[1] && q.KyThang === +m[2]; })[0];
                if (w.showSuccessNotify) w.showSuccessNotify(ky2 ? "Đã khấu trừ " + n0b0(so(ky2.SoTien)) + " của " + ky2.SoNguoi + " người vào kỳ " + +m[2] + "/" + m[1] + "." : "Không có ai khấu trừ được ở kỳ này.");
                winCha.close(); dsTT(r); }, function (e) { showErrorNotify(e || "Không khấu trừ được."); }); }, "is-xanhd"]], 600);
    }
    function ttLyDo(tieu, ghiChu, tien, xong) {
        var h = "<div class='tbl-ad'>" + (ghiChu ? "<p class='mo'>" + E(ghiChu) + "</p>" : "") +
            (tien != null ? "<label class='d-block'>Số tiền thu (đ)<input type='number' class='form-control' id='slTtTien' min='0' step='1000' value='" + so(tien) + "'></label>" : "") +
            "<label class='d-block'>Lý do (bắt buộc)<textarea class='form-control' id='slTtLyDo' rows='2' placeholder='VD: có đi làm nhưng quên chấm, trưởng phòng xác nhận'></textarea></label></div>";
        hopThoai(tieu, h, [["Huỷ"], ["Ghi", function ($w) { var ly = $.trim($w.find("#slTtLyDo").val()), t = tien != null ? Number($w.find("#slTtTien").val()) : null;
            if (!ly) { showErrorNotify("Ghi lý do."); return false; }
            if (tien != null && (!isFinite(t) || t < 0)) { showErrorNotify("Số tiền không hợp lệ."); return false; }
            xong(ly, t); }, "is-xanhd"]], 560);
    }
    function lsTT(nam, kt) {
        var ten = { GOIY: "Lập gợi ý", XOA: "Xoá gợi ý", SUA: "Sửa số", DUYET_KT: "KT duyệt", DUYET_CEO: "CEO duyệt", BO: "Bỏ", TRALAI: "Trả lại", PHUCHOI: "Phục hồi", TRU_THUONG: "Trừ vào thưởng", KHAUTRU: "Khấu trừ kỳ lương", HUY_KHAUTRU: "Gỡ khấu trừ" };
        var tom = function (j) { try { var o = JSON.parse(j || "null"); if (!o) return ""; return [o.TrangThai != null ? (TT_TT[o.TrangThai] || ["?"])[0] : "", o.SoTienDuyet != null ? "duyệt " + n0b0(so(o.SoTienDuyet)) : o.SoTienGoiY != null ? "gợi ý " + n0b0(so(o.SoTienGoiY)) : "", o.DaThu != null ? "đã thu " + n0b0(so(o.DaThu)) : "", o.KhauTru != null ? "kỳ " + o.KyThang + "/" + o.KyNam + ": " + n0b0(so(o.KhauTru)) : ""].filter(Boolean).join(" · "); } catch (e) { return ""; } };
        goi("tt-ds", { HanhDong: "LS", Nam: nam }).then(function (ds) { ds = ds || [];
            var hd = hopThoai("Lịch sử nhắc nhở · " + nam, "<div class='tbl-ad'>" + (ds.length ? "<table class='sx'><thead><tr class='sx-dau'><th>Lúc</th><th>Người</th><th>Nhân sự</th><th>Tháng</th><th>Thao tác</th><th>Trước</th><th>Sau</th><th>Lý do</th>" + (kt ? "<th></th>" : "") + "</tr></thead><tbody>" + ds.map(function (q) {
                return "<tr><td>" + E(q.Luc || "") + "</td><td>" + E(q.Nguoi || "") + "</td><td>" + E(q.HoTen || "") + "</td><td>" + (q.Thang || "") + "</td><td>" + E(ten[q.HanhDong] || q.HanhDong) + "</td><td><small>" + E(tom(q.TruocJson)) + "</small></td><td><small>" + E(tom(q.SauJson)) + "</small></td><td><small>" + E(q.LyDo || "") + "</small></td>" +
                    (kt ? "<td>" + (q.TruocJson && /^(SUA|DUYET_KT|DUYET_CEO|BO|TRALAI|PHUCHOI)$/.test(q.HanhDong) ? "<button type='button' class='sl-nut' style='white-space:nowrap;min-width:max-content' data-ttph='" + q.Id + "'>Phục hồi</button>" : "") + "</td>" : "") + "</tr>"; }).join("") + "</tbody></table>"
                : "<p class='mo' style='text-align:center;padding:24px 0'>Chưa có lịch sử.</p>") + "</div>", [["Đóng"]], 1100);
            hd.$w.on("click", "[data-ttph]", function () { var id = +this.getAttribute("data-ttph");
                if (!w.confirm("Phục hồi dòng về trạng thái trước lần #" + id + "?")) return;
                goi("tt", { HanhDong: "PHUCHOI", LsId: id }).then(function (r) { if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi."); hd.win.close(); $(".k-window .sl-tt").closest(".k-window-content").each(function () { var x = $(this).data("kendoWindow"); if (x) x.close(); }); dsTT(r); },
                    function (e) { showErrorNotify(e || "Không phục hồi được."); }); });
        }, function (e) { showErrorNotify(e || "Không tải được lịch sử."); });
    }
    $("#slTruyThu").on("click", function () { moTT(); });
    if (/[?&]truythu=1/.test(location.search)) setTimeout(function () { moTT(); }, 600);   // link sâu từ Thưởng cuối năm
    $("#slThan").on("click", "[data-bt]", function (ev) { ev.stopPropagation(); if (!ve) return; moBT(btMuc(ve.dong[+this.getAttribute("data-bt")])); });
    function moLichSuO(khoa, o) {
        goi("sl-dc-ls", khoa).then(function (d) {
            var ds = (d && d.Dong) || [];
            var html = "<div class='sl-lsO'><p><b>" + E(o.TenCot || khoa.Cot) + "</b> · số theo công thức: <b>" + E(soDep(o.GiaTriGoc)) + "</b> · đang dùng: <b>" + E(soDep(o.GiaTriMoi)) + "</b></p>" +
                "<table class='sx'><thead><tr class='sx-dau'><th>Lần</th><th>Thao tác</th><th>Số trước</th><th>Số sau</th><th>Ghi chú (comment)</th><th>Người · lúc</th></tr></thead><tbody>" +
                ds.map(function (x, q) { return "<tr><td class='sx-n'>" + x.Lan + "</td><td class='sx-c'>" + (x.HanhDong === "PHUCHOI" ? "Phục hồi" : x.HanhDong === "GIU" ? "Giữ số sửa (số liên kết đổi)" : "Sửa") + (q < ds.length - 1 || String(x.GiaTriSau) !== String(o.GiaTriMoi) ? " <a href='#' data-velan='" + q + "' title='Phục hồi ô về số sau của lần này (ghi thêm 1 lần mới, giữ lịch sử)'>↺ về lần " + x.Lan + "</a>" : "") + "</td><td class='sx-n'>" + E(soDep(x.GiaTriTruoc)) + "</td><td class='sx-n'><b>" + E(soDep(x.GiaTriSau)) + "</b></td><td class='sx-c' title='" + E(x.GhiChu || "") + "'>" + E(x.GhiChu || "") + "</td><td class='sx-c'>" + E((x.NguoiSua || "") + " · " + (x.NgaySua || "")) + "</td></tr>"; }).join("") +
                "</tbody></table><div class='sl-qtnhap__chan'><button type='button' class='sl-nut' data-huy>Đóng</button><button type='button' class='sl-nut' data-ph><i class='fas fa-undo' aria-hidden='true'></i> Phục hồi số theo công thức</button></div></div>";
            var $w = $("<div>").html(html).appendTo("body"), win = $w.kendoWindow({ title: "Lịch sử sửa ô — " + (o.TenCot || ""), modal: true, width: 860, maxHeight: "86vh", actions: ["Close"], close: function () { setTimeout(function () { win.destroy(); }, 50); } }).data("kendoWindow");
            win.center().open();
            $w.on("click", "[data-huy]", function () { win.close(); });
            $w.on("click", "[data-ph]", function () { var gc = w.prompt("Ghi chú phục hồi:", "Về số theo công thức"); if (gc === null) return; win.close(); phucHoi($.extend({ LyDo: gc }, khoa)); });
            // [02/12] quy ước: phục hồi theo LẦN đã chọn — ghi thêm 1 lần mới với số của lần đó (lịch sử giữ nguyên)
            $w.on("click", "[data-velan]", function (e) { e.preventDefault(); var l = ds[+this.getAttribute("data-velan")]; if (!l) return;
                var gc = w.prompt("Phục hồi ô về số của lần " + l.Lan + ": " + soDep(l.GiaTriSau) + "\nGhi chú (bắt buộc):", "Phục hồi về lần " + l.Lan); if (gc === null || !$.trim(gc)) return;
                win.close(); goi("sl-dc-luu", $.extend({ TenCot: o.TenCot, GiaTriGoc: o.GiaTriGoc, GiaTriMoi: l.GiaTriSau, LyDo: $.trim(gc) }, khoa)).then(function (d) { if (d && d.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật."); napDc(d); kho = {}; veLai(); if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi về lần " + l.Lan + "."); }, function (m) { showErrorNotify(m); }); });
        }, function (m) { showErrorNotify(m); });
    }
    /* ---------- THÔNG TIN NHÂN SỰ & CHẾ ĐỘ LƯƠNG: xem/sửa đầu vào của công thức ngay trên sổ lương ---------- */
    var cdDong = null, cdDl = null;
    function soVN(v) { var n = Number(v); return v === null || v === undefined || v === "" || !isFinite(n) ? "" : n.toLocaleString("vi-VN", { maximumFractionDigits: 4 }); }
    function docO(id) { var t = $.trim($("#" + id).val() || ""); if (t === "") return null; var n = Number(t.replace(/[\s.]/g, "").replace(",", ".")); return isFinite(n) ? n : NaN; }
    function o(id, nhan, v, them) { return "<label" + (them && them.rong ? " class='rong'" : "") + ">" + E(nhan) + "<input id='" + id + "' " + (them && them.loai === "date" ? "type='date' value='" + E(v || "") + "'" : them && them.chu ? "class='chu' type='text' value='" + E(v || "") + "'" : "inputmode='decimal' type='text' value='" + E(soVN(v)) + "'") + (them && them.goiy ? " placeholder='" + E(them.goiy) + "'" : "") + "></label>"; }
    function veCheDo(d) {
        cdDl = d; var n = d.NhanSu || {}, k = d.Khoan || {}, nc = d.NgayCong || {}, lk = d.LuongKhoan, ts = (d.ThamSo || []), ad = ts.filter(function (x) { return x.ApDung; })[0] || ts[0] || {};
        var laCtv = [3, 8, 9].indexOf(+n.LoaiTaiKy) >= 0, dc = (d.DieuChinh || []).filter(function (x) { return x.TenChiTieu === "ThucLinh"; })[0], t = ("0" + ky().thang).slice(-2) + "/" + ky().nam;
        $("#slCdTen").text(n.HoTen || "—"); $("#slCdPhu").text((n.MaNhanSu || "") + " · " + (n.TenLoai || "") + " tại kỳ " + t);
        var h = "<div class='sl-cd__nhom'><h3>Hồ sơ nhân sự <small>quyết định có tên trong bảng lương nào</small></h3><dl class='sl-cd__ho'>" +
            "<dt>Loại tại kỳ</dt><dd>" + E(n.TenLoai || "—") + (+n.LoaiTaiKy === 9 ? " → sheet Thời vụ" : laCtv ? " → sheet Cộng tác viên" : " → Bảng lương (TK 3341)") + "</dd><dt>Chức vụ / phòng</dt><dd>" + E([n.ChucVu, n.PhongBan].filter(Boolean).join(" · ") || "—") + "</dd>" +
            "<dt>Ngày vào / hết HĐ</dt><dd>" + E((n.NgayVaoCty || "—") + " → " + (n.NgayKetThucHopDong || "nay")) + "</dd><dt>Chấm công</dt><dd>" + (n.IsChamCong ? "Có (ngày công theo chấm công)" : "Không (đủ công J5)") + "</dd>" +
            "<dt>Chuyển khoản</dt><dd>" + E([n.SoTaiKhoan, n.NganHang].filter(Boolean).join(" · ") || "Chưa có số tài khoản") + "</dd></dl></div>" +
            "<div class='sl-cd__nhom' id='cdChiTra' data-ns='" + E(n.Id || "") + "'><h3>Đơn vị chi trả khác <small>thuộc đơn vị này nhưng tháng nào đó đơn vị khác tính / trả lương</small></h3><div class='sl-cd__dot'>Đang đọc…</div></div>" +
            "<div class='sl-cd__nhom' id='cdDot' data-ns='" + E(n.Id || "") + "'><h3>Quá trình làm việc <small>nghỉ → làm lại → nghỉ · quyết định tháng nào có lương</small></h3><div class='sl-cd__dot'>Đang đọc…</div></div>";
        if (!laCtv) {
            h += "<div class='sl-cd__nhom'><h3>Chế độ lương <small>cột E, I, J — hiệu lực từ ngày</small></h3><div class='sl-cd__luoi'>" +
                o("cdTu", "Áp dụng từ ngày", ad.TuNgay, { loai: "date" }) + o("cdLcb", "Lương cơ bản (E)", ad.LuongCB) + o("cdCom", "Cơm trưa / ngày (I)", ad.MucComTruaNgay) + o("cdXang", "Tỷ lệ xăng xe (J, vd 0,5)", ad.TyLeXangXe) +
                "</div><ul class='sl-cd__ls'>" + ts.map(function (x) { return "<li" + (x.ApDung ? " class='on'" : "") + ">Từ " + E(x.TuNgay) + ": " + soVN(x.LuongCB) + " · cơm " + soVN(x.MucComTruaNgay) + "/ngày · xăng " + soVN(x.TyLeXangXe) + (x.ApDung ? " (đang áp dụng)" : "") + "</li>"; }).join("") + "</ul>" +
                "<small class='text-muted'>Đổi ngày áp dụng để tạo mốc mới (tăng lương, đổi vị trí); giữ ngày để sửa mốc đang áp dụng.</small></div>" +
                "<div class='sl-cd__nhom'><h3>Ngày công tháng <small>cột G · ngày làm việc tháng J5 = " + soVN(d.J5) + "</small></h3><div class='sl-cd__luoi'>" +
                o("cdNc", "Ngày công điều chỉnh", nc.SoNgayDieuChinh, { goiy: "trống = theo chấm công" }) + o("cdNcLy", "Lý do", nc.LyDoDieuChinh, { chu: 1 }) + "</div></div>";
        }
        h += "<div class='sl-cd__nhom'><h3>Khoản trong tháng <small>" + (laCtv ? "tạm ứng CTV" : "cột K, N, P") + "</small></h3><div class='sl-cd__luoi'>" +
            (laCtv ? "" : o("cdK", "Thêm giờ / Mừng SN (K)", k.ThemGio) + o("cdN", "Tạm ứng dự án (N, ±)", k.TamUngDuAn)) +
            o("cdP", laCtv ? "Tạm ứng / nghỉ" : "Tạm ứng lương (P)", k.TamUngLuong) + o("cdKGc", "Ghi chú", k.GhiChu, { chu: 1, rong: !laCtv ? 0 : 1 }) + "</div></div>";
        if (laCtv) h += "<div class='sl-cd__nhom'><h3>Lương khoán CTV <small>Thực lãnh = Mức khoán + tăng thêm − tạm ứng</small></h3><div class='sl-cd__luoi'>" +
            o("cdMk", +n.LoaiTaiKy === 9 ? "Tiền công đợt việc" : "Mức khoán việc", lk && lk.ThanhTien) + o("cdTt", "Ngày nghỉ / tăng thêm (±)", lk && lk.NgayNghiTangThem) + "</div>" + (lk ? "<small class='text-muted'>Thực lãnh hiện tại: " + soVN(lk.TongThucLanh) + "</small>" : "") + "</div>";
        else h += "<div class='sl-cd__nhom'><h3>Điều chỉnh thanh toán <small>có đánh dấu · trống = theo công thức</small></h3><div class='sl-cd__luoi'>" +
            o("cdDc", "Thanh toán trước tạm ứng", dc && dc.GiaTriDieuChinh, { goiy: "theo công thức" }) + o("cdDcLy", "Lý do", dc && dc.LyDo, { chu: 1 }) + "</div></div>";
        // [01/12] GẮN DỰ ÁN cho Tạm ứng dự án / tiền công → thống kê chi phí dự án (P&L)
        var dsDa = d.DuAn || [], nhanDa = function (x) { return x ? (x.MaDuAn || "") + " — " + (x.TenDuAn || "") : ""; };
        h += "<div class='sl-cd__nhom'><h3>Gắn dự án <small>tính vào chi phí dự án · phần tạm ứng chưa gắn chia theo giờ công</small></h3>" +
            "<small class='text-muted d-block mb-1'>Tạm ứng dự án tháng: <b>" + (soVN(d.TamUngDuAnBL) || "0") + "</b>" + (lk ? " · Tiền công tháng: <b>" + soVN((+lk.ThanhTien || 0) + (+lk.NgayNghiTangThem || 0)) + "</b>" : "") + "</small>" +
            "<datalist id='cdDsDa'>" + dsDa.map(function (x) { return "<option value='" + E(nhanDa(x)) + "'></option>"; }).join("") + "</datalist>" +
            "<div id='cdGan'>" + (d.GanDuAn || []).map(function (g) { return dongGan(g.Khoan, nhanDa(g), g.SoTien); }).join("") + "</div>" +
            "<button type='button' class='sl-cd__them' id='cdThemGan'><i class='fas fa-plus' aria-hidden='true'></i> Thêm dự án</button></div>";
        if (+d.Chot >= 2) h += "<div class='sl-cd__canh'>Lương tháng này của nhân sự đã chốt — mở chốt ở màn Quản lý lương trước khi sửa chế độ.</div>";
        $("#slCdThan").html(h); $("#slCdLuu").prop("disabled", +d.Chot >= 2);
        if (n.Id) goi("ns-chitra", { NhanSuId: n.Id }).then(veChiTra, function () { });
        if (n.Id) goi("ns-dot", { NhanSuId: n.Id }).then(veDot, function (m) { $("#cdDot .sl-cd__dot").html("<span class='text-danger'>" + E(m) + "</span>"); });
    }
    function dongGan(khoan, da, tien) {
        return "<div class='sl-cd__gan'><select aria-label='Khoản'><option value='TAMUNG_DA'" + (khoan === "TAMUNG_DA" ? " selected" : "") + ">Tạm ứng DA</option><option value='TIENCONG'" + (khoan === "TIENCONG" ? " selected" : "") + ">Tiền công</option></select>" +
            "<input list='cdDsDa' class='chu' placeholder='Gõ mã hoặc tên dự án' aria-label='Dự án' value='" + E(da || "") + "'>" +
            "<input inputmode='decimal' placeholder='Số tiền' aria-label='Số tiền' value='" + E(soVN(tien)) + "'>" +
            "<button type='button' class='sl-cd__xoa' aria-label='Bỏ dòng'><i class='fas fa-times' aria-hidden='true'></i></button></div>";
    }
    $("#slCheDo").on("click", "#cdThemGan", function () { $("#cdGan").append(dongGan(cdDl && (cdDl.NhanSu || {}).LoaiTaiKy && [3, 8, 9].indexOf(+cdDl.NhanSu.LoaiTaiKy) >= 0 ? "TIENCONG" : "TAMUNG_DA", "", "")); $("#cdGan .sl-cd__gan:last input:first").trigger("focus"); })
        .on("click", ".sl-cd__xoa", function () { $(this).closest(".sl-cd__gan").remove(); });
    /* [01/12] Quá trình làm việc (HR_NHANSU_DOTLAMVIEC): danh sách đợt + ghi nghỉ việc / vào làm lại — đồng bộ hồ sơ, ghi vết, bảng lương các tháng tự đúng */
    /* [01/12] đơn vị chi trả khác (HR_LUONG_DONVI_CHITRA): danh sách + thêm / xoá; tháng dạng yyyy-mm */
    function veChiTra(d) {
        var ds = (d && d.Dong) || [], ym = function (v) { return v ? String(v).slice(4) + "/" + String(v).slice(0, 4) : "nay"; };
        $("#cdChiTra .sl-cd__dot").html("<ol class='sl-cd__dots'>" + (ds.length ? ds.map(function (x) { return "<li>" + ym(x.TuThang) + " → " + ym(x.DenThang) + ": <b>" + E(x.TenDonVi || "") + "</b>" + (x.GhiChu ? " · " + E(x.GhiChu) : "") + " <button type='button' class='sl-nut' data-ctxoa='" + E(x.Id) + "' title='Bỏ'>✕</button></li>"; }).join("") : "<li>Không có — lương do đơn vị của nhân sự chi trả.</li>") + "</ol>" +
            "<div class='sl-cd__dotnut'><label>Đơn vị chi trả<select id='cdCtDv'>" + (DV.ds || []).map(function (v) { return "<option value='" + E(v.Id) + "'>" + E($.trim(v.TenGoi)) + "</option>"; }).join("") + "</select></label>" +
            "<label>Từ tháng<input type='month' id='cdCtTu'></label><label>Đến tháng<input type='month' id='cdCtDen'></label><label class='rong'>Ghi chú<input type='text' class='chu' id='cdCtGc' placeholder='VD: trả hộ theo hợp đồng dịch vụ'></label>" +
            "<button type='button' class='sl-nut is-xanh' data-ctluu><i class='fas fa-plus' aria-hidden='true'></i> Thêm</button></div>");
    }
    $("#slCheDo").on("click", "[data-ctluu]", function () {
        var ns = $("#cdChiTra").attr("data-ns"), tu = $("#cdCtTu").val(), den = $("#cdCtDen").val(), so6 = function (v) { return v ? +v.replace("-", "") : null; };
        if (!tu) return showErrorNotify("Chọn «từ tháng».");
        goi("ns-chitra-luu", { NhanSuId: ns, HanhDong: "LUU", DonViId: $("#cdCtDv").val(), TuThang: so6(tu), DenThang: so6(den), GhiChu: $("#cdCtGc").val() || null })
            .then(function (d) { veChiTra(d); goi("ns-donvi", {}).then(function (x) { DV.ns = (x && x.NhanSu) || []; DOT = null; NGHI = null; kho = {}; mo(dang); }); }, function (m) { showErrorNotify(m); });
    }).on("click", "[data-ctxoa]", function () {
        var ns = $("#cdChiTra").attr("data-ns"); if (!confirm("Bỏ dòng đơn vị chi trả này?")) return;
        goi("ns-chitra-luu", { NhanSuId: ns, HanhDong: "XOA", Id: this.getAttribute("data-ctxoa") }).then(function (d) { veChiTra(d); goi("ns-donvi", {}).then(function (x) { DV.ns = (x && x.NhanSu) || []; DOT = null; NGHI = null; kho = {}; mo(dang); }); }, function (m) { showErrorNotify(m); });
    });
    function veDot(d) {
        var ds = (d && d.Dot) || [], dang = d && d.DangLam;
        var h = "<ol class='sl-cd__dots'>" + (ds.length ? ds.map(function (x, i) { return "<li><b>Đợt " + (i + 1) + ":</b> " + E(ngayVN(x.TuNgay)) + " → " + (x.DenNgay ? E(ngayVN(x.DenNgay)) : "<b class='xanh'>đang làm</b>") +
                " · " + x.SoThang + " tháng" + (x.TenDonVi ? " · " + E(x.TenDonVi) : "") + (x.LyDoNghi ? " · nghỉ: " + E(x.LyDoNghi) : "") + (x.GhiChu ? " · " + E(x.GhiChu) : "") + "</li>"; }).join("") : "<li>Chưa có đợt — theo ngày vào / ngày nghỉ của hồ sơ.</li>") + "</ol>" +
            "<p class='sl-cd__tn'>Thâm niên cộng dồn: <b>" + (d && d.ThamNienThang != null ? d.ThamNienThang + " tháng" : "—") + "</b></p>" +
            "<div class='sl-cd__dotnut'><label>" + (dang ? "Ngày làm việc cuối" : "Ngày vào làm lại") + "<input type='date' id='cdDotNgay'></label>" +
            (dang ? "<label class='rong'>Lý do nghỉ<input type='text' class='chu' id='cdDotLyDo' placeholder='VD: xin nghỉ, hết hợp đồng…'></label><button type='button' class='sl-nut' data-dot='NGHI'><i class='fas fa-sign-out-alt' aria-hidden='true'></i> Ghi nghỉ việc</button>"
                  : "<label>Loại khi vào lại<select id='cdDotLoai'><option value=''>giữ loại cũ</option><option value='1'>Chính thức</option><option value='2'>Thử việc</option><option value='3'>Cộng tác viên</option><option value='9'>Thời vụ</option></select></label>" +
                  "<label>Công ty<select id='cdDotDonVi'>" + (DV.ds || []).map(function (v) { var cuoi = ds.length ? ds[ds.length - 1].DonViId : ""; return "<option value='" + E(v.Id) + "'" + (String(v.Id).toLowerCase() === String(cuoi || "").toLowerCase() ? " selected" : "") + ">" + E($.trim(v.TenGoi)) + "</option>"; }).join("") + "</select></label>" +
                  "<button type='button' class='sl-nut is-xanh' data-dot='VAOLAI'><i class='fas fa-sign-in-alt' aria-hidden='true'></i> Vào làm lại</button>") + "</div>";
        $("#cdDot .sl-cd__dot").html(h);
    }
    $("#slCheDo").on("click", "[data-dot]", function () {
        var hd = this.getAttribute("data-dot"), ns = $("#cdDot").attr("data-ns"), ngay = $("#cdDotNgay").val();
        if (!ngay) return showErrorNotify(hd === "NGHI" ? "Chọn ngày làm việc cuối cùng." : "Chọn ngày vào làm lại.");
        if (!confirm((hd === "NGHI" ? "Ghi nghỉ việc, ngày làm việc cuối: " : "Vào làm lại từ ngày: ") + ngayVN(ngay) + " ?\nHồ sơ, bảng lương các tháng sau ngày này sẽ tính theo đợt làm việc mới.")) return;
        goi("ns-dot-luu", { NhanSuId: ns, HanhDong: hd, Ngay: ngay, LyDo: $("#cdDotLyDo").val() || null, LoaiNhanVienId: $("#cdDotLoai").val() ? +$("#cdDotLoai").val() : null, DonViId: hd === "VAOLAI" ? ($("#cdDotDonVi").val() || null) : null })
            .then(function (d) { veDot(d); kho = {}; DOT = null; NGHI = null; goi("ns-donvi", {}).then(function (x) { DV.ns = (x && x.NhanSu) || []; DOT = null; NGHI = null; mo(dang); });
                if (w.showSuccessNotify) w.showSuccessNotify(hd === "NGHI" ? "Đã ghi nghỉ việc." : "Đã ghi vào làm lại."); }, function (m) { showErrorNotify(m); });
    });
    function moCheDo(x) {
        cdDong = x; $("#slCheDo").prop("hidden", false); $("#slCdThan").html("<div class='sl-cho' style='position:static;padding:30px'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang đọc hồ sơ…</div>");
        goi("sl-chedo", { HoTen: x.HoTen, MaNhanSu: x.MaNhanSu }).then(veCheDo, function (m) { $("#slCdThan").html("<p class='text-danger p-3'>" + E(m) + "</p>"); });
        setTimeout(function () { $("#slCheDo .sl-cd__tat").trigger("focus"); }, 50);
    }
    $("#slThan").on("click", ".sx-cdnut", function (e) { e.stopPropagation(); if (ve) moCheDo(ve.dong[+this.getAttribute("data-cd")]); });
    $("#slCheDo").on("click", "[data-cd-dong]", function () { $("#slCheDo").prop("hidden", true); });
    $(document).on("keydown", function (e) { if (e.key === "Escape" && !$("#slCheDo").prop("hidden")) $("#slCheDo").prop("hidden", true); });
    $("#slCdLuu").on("click", function () {
        if (!cdDl) return; var n = cdDl.NhanSu || {}, laCtv = [3, 8, 9].indexOf(+n.LoaiTaiKy) >= 0, tham = { NhanSuId: n.Id }, loi = null;
        function so_(id) { var v = docO(id); if (isNaN(v)) loi = "Giá trị không phải số."; return v; }
        if (!laCtv) {
            tham.ThamSo = { TuNgay: $("#cdTu").val(), LuongCB: so_("cdLcb"), MucComTruaNgay: so_("cdCom"), TyLeXangXe: so_("cdXang") };
            var nc0 = cdDl.NgayCong || {}; var nc = so_("cdNc"), ly = $.trim($("#cdNcLy").val());
            if ((nc0.SoNgayDieuChinh == null ? null : +nc0.SoNgayDieuChinh) !== nc || (nc0.LyDoDieuChinh || "") !== ly) tham.NgayCong = { SoNgayDieuChinh: nc, LyDoDieuChinh: ly || null };
            var dc0 = (cdDl.DieuChinh || []).filter(function (x) { return x.TenChiTieu === "ThucLinh"; })[0], dcv = so_("cdDc");
            if ((dc0 ? +dc0.GiaTriDieuChinh : null) !== dcv) tham.DieuChinhThanhToan = { GiaTri: dcv, LyDo: $.trim($("#cdDcLy").val()) || null };
        }
        tham.Khoan = { ThemGio: laCtv ? 0 : so_("cdK"), TamUngDuAn: laCtv ? 0 : so_("cdN"), TamUngLuong: so_("cdP"), GhiChu: $.trim($("#cdKGc").val()) || null };
        if (laCtv) tham.LuongKhoan = { ThanhTien: so_("cdMk"), NgayNghiTangThem: so_("cdTt") };
        var dsDa = cdDl.DuAn || [], timDa = function (t) { t = $.trim(t); var m = dsDa.filter(function (x) { return ((x.MaDuAn || "") + " — " + (x.TenDuAn || "")) === t || x.MaDuAn === t; })[0]; return m && m.Id; };
        tham.GanDuAn = [];
        $("#cdGan .sl-cd__gan").each(function () {
            var $o = $(this).find("input"), ten = $o.eq(0).val(), tien = $.trim($o.eq(1).val()), id = timDa(ten), n = Number(tien.replace(/[\s.]/g, "").replace(",", "."));
            if (!ten && !tien) return;
            if (!id) { loi = "Chưa chọn đúng dự án: " + (ten || "(trống)"); return false; }
            if (!isFinite(n) || !n) { loi = "Số tiền gắn dự án không hợp lệ."; return false; }
            tham.GanDuAn.push({ Khoan: $(this).find("select").val(), DuAnId: id, SoTien: n });
        });
        if (loi) return showErrorNotify(loi);
        var $b = $(this).prop("disabled", true);
        goi("sl-chedo-luu", tham).then(function (d) {
            veCheDo(d);
            return $.ajax({ url: "/Luong/CalculateAll", type: "POST", dataType: "json", global: false, data: { Nam: ky().nam, Thang: ky().thang } });
        }).then(function (r) {
            if (r && r.IsSuccess === false) showErrorNotify(r.Message || "Chưa tính lại được lương tháng."); else if (w.showSuccessNotify) w.showSuccessNotify("Đã lưu chế độ và tính lại lương tháng " + ky().thang + "/" + ky().nam + ".");
            kho = {}; dcKy = null; mo(dang);
        }, function (m) { showErrorNotify(typeof m === "string" ? m : "Không lưu được."); }).always(function () { $b.prop("disabled", +(cdDl && cdDl.Chot) >= 2); });
    });
    $("#slSua").on("click", function () { var $d = $("#slDsSua"), mo_ = $d.prop("hidden"); $d.prop("hidden", !mo_); this.setAttribute("aria-expanded", mo_); if (mo_) veDsSua(); });
    $("#slDsSua").on("click", "[data-dong-ds]", function () { $("#slDsSua").prop("hidden", true); $("#slSua").attr("aria-expanded", "false"); })
        .on("click", "[data-phuchoi]", function () { phucHoi(JSON.parse(this.getAttribute("data-phuchoi"))); })
        .on("click", "[data-lsO]", function () { var k = JSON.parse(this.getAttribute("data-lsO")), o = dc[k.Sheet + "\u0001" + k.KhoaDong + "\u0001" + k.Cot]; if (o) moLichSuO(k, o); });
    $("#slPhucHoiHet").remove();
    $(document).on("input change", "#slLoc", function () { $(this).closest(".sl-loc__tim").toggleClass("co-chu", !!$.trim(this.value)); });   // [02/12] ô lọc dạng icon: có chữ thì giữ sổ ra   // [02/12] phục hồi chỉ từng ô (danh sách ô đã sửa › «Phục hồi» từng dòng / ↺ Mặc định ô đang chọn), không phục hồi cả loạt
    $(document).on("click", function (e) { if (!$(e.target).closest(".sl-sua-goc").length) { $("#slDsSua").prop("hidden", true); $("#slSua").attr("aria-expanded", "false"); } });
    document.addEventListener("keydown", function (e) { if (e.ctrlKey && (e.key === "PageUp" || e.key === "PageDown")) { e.preventDefault(); buoc(e.key === "PageUp" ? -1 : 1); } });
    /* [02/12] sheet lấp đầy màn hình: đáy khung = mép trên thanh chân trang cố định − 26px (chuẩn cách dưới); không trừ phần thừa
       của khung trang (min-height của trang tạo cuộn không do sheet) — trước đây làm sheet co lại còn ~½ màn. Tính lại khi thanh lọc đổi cao (nút xuống dòng). */
    /* [03/12] SHEET CAO BẰNG KHUNG NỘI DUNG: khối sheet (thanh tab sheet + bảng) cao = phần nhìn thấy của khung cuộn trang (section.content) − 26px.
       Lăn chuột trên sheet → cuộn DÒNG ngay (như cũ); cuộn hết dòng / cuộn ở vùng thanh lọc → trang trôi lên, sheet chiếm trọn khung.
       Nút «Phóng to sheet» (#slPhongTo) đưa sheet lên đầu khung bằng một chạm, bấm lại trở về thanh lọc. Màn thấp vẫn thấy nhiều dòng nhất có thể. */
    function khungCuon() { var e = $r[0].parentElement; while (e && e !== document.body) { var oy = getComputedStyle(e).overflowY; if (oy === "auto" || oy === "scroll") return e; e = e.parentElement; } return document.scrollingElement || document.documentElement; }
    function doCao() {
        var k = khungCuon(), kr = k === document.scrollingElement || k === document.documentElement ? { top: 0, bottom: w.innerHeight } : k.getBoundingClientRect();
        var $f = $(".main-footer:visible").first(), day = kr.bottom;
        if ($f.length && $f.css("position") === "fixed") day = Math.min(day, $f[0].getBoundingClientRect().top);
        $r.css("height", Math.max(260, Math.round(day - Math.max(0, kr.top) - 26)) + "px");
    }
    $("#slPhongTo").on("click", function () {
        var k = khungCuon(), laTrang = k === document.scrollingElement || k === document.documentElement;
        var dinh = laTrang ? 0 : k.getBoundingClientRect().top, lech = $r[0].getBoundingClientRect().top - dinh;
        var mo = this.getAttribute("aria-pressed") !== "true";
        if (mo) { this._cu = k.scrollTop; k.scrollTo({ top: k.scrollTop + lech, behavior: "smooth" }); }
        else k.scrollTo({ top: this._cu || 0, behavior: "smooth" });
        this.setAttribute("aria-pressed", mo ? "true" : "false"); this.title = mo ? "Thu nhỏ: hiện lại thanh lọc / nút" : "Phóng to sheet: đưa sheet lên đầu để thấy nhiều dòng nhất (bấm lại để hiện thanh lọc)";
        $(this).find("i").attr("class", mo ? "fas fa-compress-alt" : "fas fa-expand-alt");
    });
    napTLBH();   // [02/12] tỷ lệ trích nộp BH theo giai đoạn
    napQtThem();   // [02/12] đánh dấu dòng quá trình thêm trên sheet
    napTK();   // [02/12] tài khoản ngân hàng từ hồ sơ nhân sự (cột «Tài khoản nhận» sheet Phiếu lương)
    doCao(); $(w).on("resize", doCao); setTimeout(doCao, 400); setTimeout(doCao, 1500);
    if (w.ResizeObserver) { var hCao = 0, roCao = new ResizeObserver(function () { cancelAnimationFrame(hCao); hCao = requestAnimationFrame(doCao); }); $(".sl-loc, #slCheDo").each(function () { roCao.observe(this); }); }
    try { var kc = JSON.parse(localStorage.getItem("soLuong:ky") || "null"); if (kc && kc.thang) { $("#slThang").val(kc.thang); $("#slNam").val(kc.nam); } } catch (e) { }
    /* ---------- [01/12] NHẬP SHEET «ÁP THÂM NIÊN 2026» → Quá trình thâm niên (đọc .xlsx ngay trên trình duyệt bằng JSZip) ----------
       Cột: A STT · B Họ tên · C Từ tháng · D Đến tháng · E Chức vụ · F «bậc/tổng x hệ số x Lmin» · G Mức đóng · H..K ngày lên Bậc 2..5 · L ghi chú · M cơm · N xăng */
    function docXlsxThamNien(file) {
        if (!w.JSZip) return $.Deferred().reject("Trang chưa nạp thư viện đọc Excel (JSZip).").promise();
        var dd = $.Deferred(), fr = new FileReader();
        fr.onerror = function () { dd.reject("Không đọc được tệp."); };
        fr.onload = function () {
            // JSZip v3 (loadAsync) hoặc v2 đi kèm Kendo (đồng bộ: new JSZip(buf), file().asText())
            (JSZip.loadAsync ? JSZip.loadAsync(fr.result) : new Promise(function (ok) { ok(new JSZip(fr.result)); })).then(function (z) {
                var doc = function (p) { var f = z.file(p); return !f ? Promise.resolve("") : f.async ? f.async("string") : Promise.resolve(f.asText()); }, xml = function (t) { return new DOMParser().parseFromString(t, "application/xml"); };
                return Promise.all([doc("xl/workbook.xml"), doc("xl/_rels/workbook.xml.rels"), doc("xl/sharedStrings.xml")]).then(function (r) {
                    var wb = xml(r[0]), rel = xml(r[1]), ss = r[2] ? Array.prototype.map.call(xml(r[2]).getElementsByTagName("si"), function (si) { return Array.prototype.map.call(si.getElementsByTagName("t"), function (t) { return t.textContent; }).join(""); }) : [];
                    var sh = Array.prototype.filter.call(wb.getElementsByTagName("sheet"), function (x) { return bo(x.getAttribute("name")).indexOf("ap tham nien") >= 0; })[0];
                    if (!sh) throw "Tệp không có sheet «ÁP THÂM NIÊN 2026».";
                    var rid = sh.getAttribute("r:id") || sh.getAttributeNS("http://schemas.openxmlformats.org/officeDocument/2006/relationships", "id");
                    var tg = Array.prototype.filter.call(rel.getElementsByTagName("Relationship"), function (x) { return x.getAttribute("Id") === rid; })[0].getAttribute("Target").replace(/^\/?(xl\/)?/, "");
                    return doc("xl/" + tg).then(function (t) { return { x: xml(t), ss: ss }; });
                });
            }).then(function (o) {
                var hang = {};
                Array.prototype.forEach.call(o.x.getElementsByTagName("c"), function (c) {
                    var m = /^([A-Z]+)(\d+)$/.exec(c.getAttribute("r") || ""); if (!m) return;
                    var t = c.getAttribute("t"), v = c.getElementsByTagName("v")[0], is = c.getElementsByTagName("is")[0];
                    var val = t === "s" ? o.ss[+(v && v.textContent)] : t === "inlineStr" ? (is ? is.textContent : "") : v ? (t === "str" || t === "b" ? v.textContent : Number(v.textContent)) : null;
                    (hang[+m[2]] = hang[+m[2]] || {})[m[1]] = val;
                });
                var ngay = function (v) { if (typeof v === "number" && v > 20000 && v < 80000) { var d = new Date(Date.UTC(1899, 11, 30) + Math.round(v) * 864e5); return d.toISOString().slice(0, 10); } var s2 = String(v || "").trim(), m2 = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(s2); return m2 ? m2[3] + "-" + ("0" + m2[2]).slice(-2) + "-" + ("0" + m2[1]).slice(-2) : null; };
                var ds = [], cur = null;
                Object.keys(hang).map(Number).sort(function (a, b) { return a - b; }).forEach(function (r) {
                    if (r < 3) return; var h = hang[r], A = String(h.A == null ? "" : h.A).replace(/\.0$/, "").trim();
                    if (h.B && /^\d+$/.test(A)) { cur = { Ten: String(h.B).trim(), QT: [], TangBac: [], Com: h.M, Xang: h.N, GhiChu: h.L }; ds.push(cur); }
                    if (!cur || !ngay(h.C)) return;
                    var f = /^\s*(\d+)\s*\/\s*(\d+)\s*x\s*([\d,\.]+)\s*x\s*([\d\.]+)/i.exec(String(h.F || "")), lmin = f ? parseInt(f[4].replace(/\./g, ""), 10) : null;
                    if (lmin && lmin < 100000) lmin *= 1000;
                    cur.QT.push({ Tu: ngay(h.C), Den: ngay(h.D), ChucVu: h.E || null, Bac: f ? +f[1] : null, TongBac: f ? +f[2] : null, HeSo: f ? parseFloat(f[3].replace(",", ".")) : null, Lmin: lmin, MucDong: typeof h.G === "number" ? h.G : null });
                    ["H", "I", "J", "K"].forEach(function (L, i) { var n = ngay(h[L]); if (n) cur.TangBac.push({ Bac: i + 2, Ngay: n }); });
                });
                if (!ds.length) throw "Không tìm thấy dòng nhân viên nào trong sheet «ÁP THÂM NIÊN 2026».";
                dd.resolve(ds);
            }).catch(function (e) { dd.reject(typeof e === "string" ? e : "Tệp Excel không đọc được: " + (e && e.message || e)); });
        };
        fr.readAsArrayBuffer(file);
        return dd.promise();
    }
    function nhapThamNien() {
        var $f = $("<input type='file' accept='.xlsx' hidden>").appendTo("body");
        $f.on("change", function () {
            var file = this.files && this.files[0]; $f.remove(); if (!file) return;
            docXlsxThamNien(file).then(function (ds) {
                return goi("qt-nhap", { Ghi: 0, Dong: ds }).then(function (kq) {
                    var ok = (kq.Nguoi || []).filter(function (p) { return p.TrangThai === "OK"; }).length;
                    var html = "<div class='sl-qtnhap'><p>Tệp <b>" + E(file.name) + "</b> · sheet ÁP THÂM NIÊN 2026: <b>" + kq.SoNguoi + "</b> người, khớp hồ sơ <b>" + kq.SoKhop + "</b>, <b>" + kq.SoDong + "</b> dòng quá trình. " +
                        "Ghi sẽ thay quá trình bậc lương hiện có của người khớp (bản cũ được ẩn, vẫn giữ lại).</p><table class='sx'><thead><tr class='sx-dau'><th>Họ tên</th><th>Kết quả</th><th>Dòng cũ → mới</th><th>Mới nhất</th></tr></thead><tbody>" +
                        (kq.Nguoi || []).map(function (p) { return "<tr><td class='sx-c'>" + E(p.Ten) + "</td><td class='sx-c'" + (p.TrangThai === "OK" ? "" : " style='color:var(--color-danger-text, #c0392b)'") + ">" + E(p.TrangThai) + "</td><td class='sx-n'>" + (p.TrangThai === "OK" ? p.SoDongCu + " → " + p.SoDong : "") + "</td><td class='sx-c'>" + E(p.MoiNhat || "") + "</td></tr>"; }).join("") +
                        "</tbody></table><div class='sl-qtnhap__chan'><button type='button' class='sl-nut' data-huy>Đóng</button><button type='button' class='sl-nut is-xanh' data-ghi" + (ok ? "" : " disabled") + "><i class='fas fa-check' aria-hidden='true'></i> Ghi " + ok + " người vào hồ sơ</button></div></div>";
                    var $w = $("<div>").html(html).appendTo("body"), win = $w.kendoWindow({ title: "Nhập ÁP THÂM NIÊN 2026 — xem trước", modal: true, width: 900, maxHeight: "86vh", actions: ["Close"], close: function () { setTimeout(function () { win.destroy(); }, 50); } }).data("kendoWindow");
                    win.center().open();
                    $w.on("click", "[data-huy]", function () { win.close(); });
                    $w.on("click", "[data-ghi]", function () {
                        var $b = $(this).prop("disabled", true);
                        goi("qt-nhap", { Ghi: 1, Dong: ds }).then(function (k2) { win.close(); kho = {}; mo(dang); if (w.showSuccessNotify) w.showSuccessNotify("Đã nạp " + k2.SoKhop + " người · " + k2.SoDong + " dòng quá trình thâm niên."); },
                            function (m) { $b.prop("disabled", false); showErrorNotify(m); });
                    });
                });
            }).fail(function (m) { showErrorNotify(typeof m === "string" ? m : "Không nhập được."); });
        });
        $f.trigger("click");
    }
    $("#slNhapQT").on("click", nhapThamNien);
    /* ===== [02/12] IMPORT FILE LƯƠNG THÁNG (cấu trúc chuẩn từ T9/2026 — file mẫu /files/mau/Mau_Import_Luong.xlsx) =====
       Sheet «NS 3341…»: tiêu đề dòng «… THÁNG m/yyyy», dòng tiêu đề cột «Họ và tên | Mã NS | VTVL | Thành tiền | Trừ BH | Chấm công | Lương CB thực lãnh | Cơm trưa | Xăng xe |
       Thêm giờ/Mừng SN | Tổng PC | Tổng | Tạm ứng DA | Thực nhận | Tạm ứng lương | Thanh toán | Ghi chú» (B..R), dữ liệu đến «TỔNG CỘNG».
       Sheet «CTV»: «Họ và tên | Mã NS | Mức khoán | Ngày nghỉ/+tăng thêm | Tổng cộng | Tạm ứng/nghỉ | Tổng thực lãnh | Ghi chú» (B..I), dòng nhóm «CTV …:» bỏ qua.
       Tháng ĐÃ CHỐT (đã chi / đã duyệt) → TỪ CHỐI. Chưa chốt → so với số đang lưu, xem trước, ghi dòng lệch qua sl-ghibl / sl-ghilk (lưu bản gốc, phục hồi theo lần). */
    var MAU_IMPORT = "/files/mau/Mau_Import_Luong.xlsx";
    /* [02/12] FILE MẪU IMPORT THEO PHIÊN BẢN: lưu ở đính kèm chung Kế toán (KT_DINHKEM, RefType MAULUONG, RefId cố định) — mỗi lần tải lên = 1 phiên bản,
       mới nhất = HIỆN HÀNH; bản cũ vẫn tải lại được; xoá = xoá mềm. Chưa có phiên bản nào → dùng bản gốc hệ thống (/files/mau/Mau_Import_Luong.xlsx). */
    var MAU_REF = { RefType: "MAULUONG", RefId: "4d415531-4c55-4f4e-4721-000000000001" };
    function ktApi(id, obj) { return $.ajax({ url: "/KeToan/KtTienIch/" + id, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify(obj || {}) })
        .then(function (j) { return j && j.IsSuccess !== false ? j.Data : $.Deferred().reject((j && j.Message) || "Lỗi máy chủ"); }, function () { return $.Deferred().reject("Không gọi được máy chủ"); }); }
    function mauDs() { return ktApi("dinh-kem-list", MAU_REF).then(function (r) { return r || []; }); }
    function taiBlob(b64, loai, ten) { var bin = atob(b64 || ""), u = new Uint8Array(bin.length); for (var i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);
        var url = URL.createObjectURL(new Blob([u], { type: loai || "application/octet-stream" })), a = document.createElement("a"); a.href = url; a.download = ten || "mau.xlsx"; document.body.appendChild(a); a.click(); a.remove(); setTimeout(function () { URL.revokeObjectURL(url); }, 60000); }
    function taiMauBan(id) { return ktApi("dinh-kem-tai", { Id: id }).then(function (d) { taiBlob(d.NoiDungBase64, d.LoaiFile, d.TenFile); }, function (m) { showErrorNotify(m); }); }
    function taiMauHienHanh() { mauDs().then(function (r) { if (r.length) taiMauBan(r[0].Id); else location.href = MAU_IMPORT; }, function () { location.href = MAU_IMPORT; }); }
    function moPhienBanMau() {
        var h = "<div class='tbl-ad'><p>File mẫu import lương theo <b>phiên bản</b>: bản mới nhất là <b>hiện hành</b> (link «Tải file mẫu» ở Import lấy bản này); bản cũ vẫn tải lại được. Cấu trúc chuẩn từ tháng 9/2026: sheet «NS 3341…» + «CTV».</p>" +
            "<div class='il-pb-moi'><label>Tải lên phiên bản mới (.xlsx) <input type='file' class='il-pb-tep' accept='.xlsx'></label> <input type='text' class='form-control il-pb-gc' placeholder='Ghi chú phiên bản (thay đổi gì, áp dụng từ tháng…)'> " +
            "<button type='button' class='sl-nut il-pb-len' disabled><i class='fas fa-upload' aria-hidden='true'></i> Lưu phiên bản</button><div class='il-pb-kt mo'></div></div>" +
            "<h6>Các phiên bản</h6><div class='il-pb-ds'><p class='mo'>Đang tải…</p></div></div>";
        var hd = hopThoai("📄 File mẫu import lương — phiên bản", h, [["Đóng"]], 900), tep = null;
        function nap() {
            mauDs().then(function (r) {
                var n = r.length;
                hd.$w.find(".il-pb-ds").html("<table class='tbl-ad__b'><thead><tr><th>Phiên bản</th><th>Tệp</th><th>Ghi chú</th><th>Người · ngày</th><th></th></tr></thead><tbody>" +
                    r.map(function (x, i) { return "<tr><td><b>v" + (n - i) + "</b>" + (i === 0 ? " <span class='ok'>· hiện hành</span>" : "") + "</td><td>" + E(x.TenFile) + "</td><td>" + E(x.GhiChu || "") + "</td><td>" + E((x.NguoiTao || "") + " " + String(x.NgayTao || "").replace("T", " ").slice(0, 16)) + "</td>" +
                        "<td><button type='button' class='sl-nut' data-pbtai='" + E(x.Id) + "' title='Tải về'><i class='fas fa-download' aria-hidden='true'></i></button> <button type='button' class='sl-nut' data-pbxoa='" + E(x.Id) + "' data-ten='" + E(x.TenFile) + "' title='Xoá phiên bản (xoá mềm)'><i class='fas fa-trash' aria-hidden='true'></i></button></td></tr>"; }).join("") +
                    "<tr><td>v0</td><td>Mau_Import_Luong.xlsx</td><td>Bản gốc hệ thống (cấu trúc chuẩn T9/2026)" + (n ? "" : " — <b>đang dùng</b> (chưa tải lên phiên bản nào)") + "</td><td>hệ thống</td><td><a class='sl-nut' href='" + MAU_IMPORT + "' download title='Tải về'><i class='fas fa-download' aria-hidden='true'></i></a></td></tr></tbody></table>");
            }, function (m) { hd.$w.find(".il-pb-ds").html("<p class='do'>" + E(m) + " — tạm dùng bản gốc hệ thống: <a href='" + MAU_IMPORT + "' download>Mau_Import_Luong.xlsx</a></p>"); });
        }
        hd.$w.on("change", ".il-pb-tep", function () { tep = this.files && this.files[0]; var $kt = hd.$w.find(".il-pb-kt").text(""); hd.$w.find(".il-pb-len").prop("disabled", !tep); if (!tep) return;
                docXlsxBang(tep).then(function (b) { var kq = ilTach(b, tep.name); $kt.html(kq.ns || kq.ctv ? "✓ Đúng cấu trúc: " + (kq.ns ? "«" + E(kq.ns.ten) + "» " : "") + (kq.ctv ? "«" + E(kq.ctv.ten.trim()) + "»" : "") + (kq.loi.length ? " · <span class='do'>" + E(kq.loi.join(" ")) + "</span>" : "") : "<span class='do'>⚠ " + E(kq.loi.join(" ")) + "</span>"); }, function (m) { $kt.html("<span class='do'>" + E(m) + "</span>"); }); })
            .on("click", ".il-pb-len", function () {
                if (!tep) return; var $b = $(this).prop("disabled", true), gc = $.trim(hd.$w.find(".il-pb-gc").val()), fr = new FileReader();
                fr.onload = function () { var s0 = String(fr.result || ""); ktApi("dinh-kem-luu", $.extend({ TenFile: tep.name, LoaiFile: tep.type || "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", NoiDungBase64: s0.substring(s0.indexOf(",") + 1), GhiChu: gc || null }, MAU_REF))
                    .then(function () { if (w.showSuccessNotify) w.showSuccessNotify("Đã lưu phiên bản mới — là bản hiện hành."); tep = null; hd.$w.find(".il-pb-tep").val(""); hd.$w.find(".il-pb-gc").val(""); hd.$w.find(".il-pb-kt").text(""); nap(); }, function (m) { $b.prop("disabled", false); showErrorNotify(m); }); };
                fr.readAsDataURL(tep); })
            .on("click", "[data-pbtai]", function () { taiMauBan(this.getAttribute("data-pbtai")); })
            .on("click", "[data-pbxoa]", function () { if (!w.confirm("Xoá phiên bản «" + this.getAttribute("data-ten") + "»? (xoá mềm — bản trước đó trở thành hiện hành)")) return; ktApi("dinh-kem-xoa", { Id: this.getAttribute("data-pbxoa") }).then(nap, function (m) { showErrorNotify(m); }); });
        nap();
    }
    function ilSo(v) { if (v == null || v === "") return 0; var t = String(v).replace(/\s/g, ""); if (/^-?[\d.]+,\d+$/.test(t)) t = t.replace(/\./g, "").replace(",", "."); var n = Number(t.replace(/,/g, "")); return isFinite(n) ? n : 0; }
    function ilThang(rows) { for (var i = 0; i < Math.min(8, rows.length); i++) { var m = /thang\s*0?(\d{1,2})\s*[\/.-]\s*(\d{4})/.exec(bo((rows[i] || []).join(" "))); if (m) return { thang: +m[1], nam: +m[2] }; } return null; }
    function ilDauCot(rows, can) { for (var i = 0; i < Math.min(15, rows.length); i++) { var t = (rows[i] || []).map(bo); if (can.every(function (re) { return t.some(function (z) { return re.test(z || ""); }); })) return i; } return -1; }
    function ilTach(bang, tenTep) {
        var kq = { ns: null, ctv: null, loi: [], thangTep: null }, mt = /t\s*0?(\d{1,2})[.\s_-]*(\d{4})/i.exec(tenTep || ""); if (mt) kq.thangTep = { thang: +mt[1], nam: +mt[2] };
        // file có thể có nhiều sheet cùng tên gần giống (vd «CTV» cấu trúc cũ và «CTV » chuẩn) → chọn sheet ĐÚNG cấu trúc chuẩn
        var hopNS = function (b) { var r0 = b.dong, i0 = ilDauCot(r0, [/ho (va )?ten/, /^ma ns/, /cham cong/]); return i0 >= 0 && /ho (va )?ten/.test(bo((r0[i0] || [])[1])) && /^ma ns/.test(bo((r0[i0] || [])[2])); };
        var hopCTV = function (b) { var r0 = b.dong, i0 = ilDauCot(r0, [/ho (va )?ten/, /^ma ns/, /muc khoan/]); return i0 >= 0 && /ho (va )?ten/.test(bo((r0[i0] || [])[1])) && /muc khoan/.test(bo((r0[i0] || [])[3])); };
        var dsNS = bang.filter(function (b) { return /^ns ?3341/.test(bo(b.ten)); }), dsCTV = bang.filter(function (b) { return bo(b.ten) === "ctv"; });
        var ns = dsNS.filter(hopNS)[0] || dsNS[0], ctv = dsCTV.filter(hopCTV)[0] || dsCTV[0];
        if (ns) {
            var r = ns.dong, hi = ilDauCot(r, [/ho (va )?ten/, /^ma ns/, /cham cong/]);
            if (!hopNS(ns)) kq.loi.push("Sheet «" + ns.ten + "» không đúng cấu trúc chuẩn (cột B «Họ và tên», C «Mã NS», G «Chấm công»… như file từ T9/2026).");
            else { kq.ns = { ten: ns.ten, thang: ilThang(r), dong: [] };
                for (var i = hi + 1; i < r.length; i++) { var x = r[i] || [], a = bo(x[0]), ten = String(x[1] || "").trim(); if (/^tong/.test(a) || /^tong/.test(bo(ten))) break; if (!ten) continue;
                    var v = {}; "EFGHIJKLMNOPQ".split("").forEach(function (c, j) { v[c] = ilSo(x[4 + j]); });
                    kq.ns.dong.push({ dong: i + 1, HoTen: ten, Ma: String(x[2] || "").trim(), VTVL: x[3] || "", v: v, GhiChu: x[17] || "" }); } }
        }
        if (ctv) {
            var r2 = ctv.dong, h2 = ilDauCot(r2, [/ho (va )?ten/, /^ma ns/, /muc khoan/]);
            if (!hopCTV(ctv)) kq.loi.push("Sheet «" + ctv.ten + "» không đúng cấu trúc chuẩn (B «Họ và tên», C «Mã NS», D «Mức khoán việc», E «Ngày nghỉ/+tăng thêm», F «Tổng cộng», G «Tạm ứng/nghỉ», H «Tổng thực lãnh»).");
            else { kq.ctv = { ten: ctv.ten, thang: ilThang(r2), dong: [] };
                for (var k2 = h2 + 1; k2 < r2.length; k2++) { var y = r2[k2] || [], t2 = String(y[1] || "").trim(); if (/^tong/.test(bo(t2)) || /^tong/.test(bo(y[0]))) break; if (!t2 || /:\s*$/.test(t2)) continue;
                    kq.ctv.dong.push({ dong: k2 + 1, HoTen: t2, Ma: String(y[2] || "").trim(), v: { D: ilSo(y[3]), E: ilSo(y[4]), F: ilSo(y[5]), G: ilSo(y[6]), H: ilSo(y[7]) }, GhiChu: y[8] || "" }); } }
        }
        if (!ns && !ctv) kq.loi.push("Không thấy sheet «NS 3341…» hoặc «CTV» — dùng cấu trúc file lương chuẩn từ tháng 9/2026 (tải file mẫu).");
        return kq;
    }
    function ilKhop(ds, f) {   // khớp Mã NS → họ tên (không dấu)
        var m = {}, t = {}; ds.forEach(function (x) { var ma = bo(g(x, "MaNhanSu")); if (ma) m[ma] = x; var tt = bo(g(x, "HoTen")); if (tt) (t[tt] = t[tt] || []).push(x); });
        return (f.Ma && m[bo(f.Ma)]) || ((t[bo(f.HoTen)] || []).length === 1 ? t[bo(f.HoTen)][0] : null);
    }
    function ilKhoaThang() {
        var k = ky(), z = kyHienTai();
        if (z && +z.TrangThai === 1) return "Lương tháng " + k.thang + "/" + k.nam + " ĐÃ CHI (đã chốt" + (z.NguoiXacNhan ? " — " + z.NguoiXacNhan + " " + (z.NgayXacNhan || "") : "") + "). Từ chối import: số liệu thực tế đã khoá, chỉ ceo mở khoá rồi mới import được.";
        if (LD.d && LD.d.DaDuyet) return "Lương tháng " + k.thang + "/" + k.nam + " ĐÃ DUYỆT (đã chốt). Từ chối import — cần đề nghị mở khoá (quy trình duyệt) trước khi đồng bộ theo file.";
        return "";
    }
    function importLuong() {
        var k = ky();
        var h = "<div class='tbl-ad il-khung'><p>Import file lương tháng <b>" + k.thang + "/" + k.nam + "</b> (đang chọn ở bộ lọc Kỳ). File theo <b>cấu trúc chuẩn từ tháng 9/2026</b>: sheet «<b>NS 3341…</b>» (lương chính thức) và «<b>CTV</b>» (lương cộng tác viên). " +
            "<a href='#' data-ilmau><i class='fas fa-download' aria-hidden='true'></i> Tải file mẫu (bản hiện hành)</a> · <a href='#' data-ilpb><i class='fas fa-code-branch' aria-hidden='true'></i> Phiên bản file mẫu</a></p>" +
            "<ul class='mo'><li>Tháng <b>đã chốt</b> (đã chi / đã duyệt) → <b>từ chối</b>, không ghi gì.</li><li>Tháng <b>chưa chốt</b> → so file với số đang lưu, xem trước chênh lệch, bấm «Đồng bộ theo file» để ghi dòng lệch (lưu bản gốc, phục hồi theo lần ở «Kiểm tra liên kết» / ↺ sheet CTV).</li>" +
            "<li>Khớp người theo <b>Mã NS</b>, không có thì theo họ tên. Người có trong hệ thống mà không có trong file: giữ nguyên, chỉ liệt kê.</li>" +
            "</ul>" +
            "<p><input type='file' class='il-tep' accept='.xlsx'></p><div class='il-xt'></div></div>";
        var ghi = [], hd = hopThoai("Import file lương — tháng " + k.thang + "/" + k.nam, h, [["Đồng bộ theo file", function ($w, win) { chay(win); return false; }, "il-ghi"], ["Đóng"]], 1100);
        var $nut = hd.$w.find(".il-ghi").prop("disabled", true);
        $.when(napDuyet(true), napKyChiTra(true)).always(function () { var kh = ilKhoaThang(); if (kh) hd.$w.find(".il-xt").html("<p class='do'><b>⛔ " + E(kh) + "</b></p>"); });
        hd.$w.on("click", "[data-ilmau]", function (e) { e.preventDefault(); taiMauHienHanh(); }).on("click", "[data-ilpb]", function (e) { e.preventDefault(); moPhienBanMau(); });
        hd.$w.on("change", ".il-tep", function () {
            var f = this.files && this.files[0]; if (!f) return; ghi = []; $nut.prop("disabled", true); hd.tenTep = f.name;
            var $x = hd.$w.find(".il-xt").html("<p class='mo'>Đang đọc tệp…</p>");
            docXlsxBang(f).then(function (bang) {
                var kq = ilTach(bang, f.name), kh = ilKhoaThang(), canh = [];
                if (kq.loi.length && !kq.ns && !kq.ctv) return $x.html(kq.loi.map(function (m) { return "<p class='do'>" + E(m) + "</p>"; }).join(""));
                // tháng ghi trên file (tiêu đề sheet / tên file) khác kỳ đang chọn → cảnh báo
                [["NS", kq.ns && kq.ns.thang], ["CTV", kq.ctv && kq.ctv.thang], ["tên file", kq.thangTep]].forEach(function (z) { if (z[1] && (z[1].thang !== k.thang || z[1].nam !== k.nam)) canh.push("Tiêu đề " + z[0] + " ghi tháng " + z[1].thang + "/" + z[1].nam); });
                var dau = "<p>Tệp <b>" + E(f.name) + "</b>: " + (kq.ns ? "«" + E(kq.ns.ten) + "» " + kq.ns.dong.length + " người" : "không có sheet NS 3341") + " · " + (kq.ctv ? "«" + E(kq.ctv.ten.trim()) + "» " + kq.ctv.dong.length + " người" : "không có sheet CTV") + ".</p>" +
                    kq.loi.map(function (m) { return "<p class='do'>" + E(m) + "</p>"; }).join("") +
                    (canh.length ? "<p class='do'>⚠ " + E(canh.join(" · ")) + " — khác kỳ đang chọn " + k.thang + "/" + k.nam + ". Kiểm tra đúng tháng trước khi đồng bộ.</p>" : "");
                if (kh) return $x.html(dau + "<p class='do'><b>⛔ " + E(kh) + "</b></p>");
                $.when(nguon("bl"), nguon("ctv")).done(function (bl, lk) {
                    bl = bl || []; lk = lk || []; var duKien = DUKIEN[k.nam + "-" + k.thang], h2 = dau, thieu = [], bo2 = [];
                    var COT = { E: ["Mức lương", function (x) { return so(x.LuongCoBan); }], F: ["Trừ BH", function (x) { return so(x.Bhxh) + so(x.Bhyt) + so(x.Bhtn); }], G: ["Chấm công", function (x) { return so(x.SoCong); }],
                        H: ["Lương CB thực lãnh", function (x) { return so(x.LcbThucLanh); }], I: ["Cơm trưa", function (x) { return so(x.PcAnTrua); }], J: ["Xăng xe", function (x) { return so(x.PcXangXe); }],
                        K: ["Thêm giờ / Mừng SN", function (x) { return so(x.TienOtBangLuong) + so(x.ThuongKhac); }], N: ["Tạm ứng DA", function (x) { return so(x.TamUngDuAn); }], P: ["Tạm ứng lương", function (x) { return so(x.TamUng); }], Q: ["Thanh toán", function (x) { return so(x.ThucLanh); }] };
                    var dongNS = [], dongCTV = [];
                    if (kq.ns) kq.ns.dong.forEach(function (fd) {
                        var x = ilKhop(bl, fd); if (!x || x._duKien) return thieu.push(fd.HoTen + (fd.Ma ? " (" + fd.Ma + ")" : "") + (x && x._duKien ? " — tháng chưa lưu bảng lương" : " — không có dòng bảng lương tháng này"));
                        var lech = Object.keys(COT).filter(function (c) { return Math.abs(Math.round(COT[c][1](x) * (c === "G" ? 100 : 1)) - Math.round(fd.v[c] * (c === "G" ? 100 : 1))) >= 1; });
                        var khoa = khoaLuu(x), qct = fd.v.H + fd.v.I + fd.v.J + fd.v.K + fd.v.N - fd.v.P - so(x.ThueTncn) - so(x.KhauTruKhac), saiQ = Math.abs(qct - fd.v.Q) > 1;
                        dongNS.push({ fd: fd, x: x, lech: lech, khoa: khoa, saiQ: saiQ });
                    });
                    if (kq.ctv) kq.ctv.dong.forEach(function (fd) {
                        var x = ilKhop(lk, fd); if (!x || !g(x, "Id")) return thieu.push(fd.HoTen + (fd.Ma ? " (" + fd.Ma + ")" : "") + " — không có dòng lương khoán tháng này (CTV)");
                        var cu = { D: so(g(x, "MucTienCongKhoan")) || so(g(x, "ThanhTien")), E: so(g(x, "NgayNghiTangThem")), F: so(g(x, "ThanhTien")) + so(g(x, "NgayNghiTangThem")), H: so(g(x, "TongThucLanh")) };
                        cu.G = cu.F - cu.H; var lech = ["D", "E", "F", "G", "H"].filter(function (c) { return Math.abs(Math.round(cu[c]) - Math.round(fd.v[c])) >= 1; });
                        dongCTV.push({ fd: fd, x: x, cu: cu, lech: lech, saiH: Math.abs(fd.v.F - fd.v.G - fd.v.H) > 1 });
                    });
                    // người trong hệ thống không có trong file
                    if (kq.ns) bl.filter(function (x) { return !x._duKien && so(x.LuongCoBan) + so(x.ThucLanh) > 0 && !dongNS.some(function (z) { return z.x === x; }) && !lk.some(function (l) { return String(g(l, "NhanSuId") || "").toLowerCase() === String(x.NhanSuId || "").toLowerCase(); }); }).forEach(function (x) { bo2.push(x.HoTen + " (NS 3341)"); });
                    if (kq.ctv) lk.filter(function (x) { return so(g(x, "TongThucLanh")) > 0 && !dongCTV.some(function (z) { return z.x === x; }); }).forEach(function (x) { bo2.push(g(x, "HoTen") + " (CTV)"); });
                    var nsGhi = dongNS.filter(function (z) { return z.lech.length && !z.khoa && !z.saiQ; }), ctvGhi = dongCTV.filter(function (z) { return z.lech.length && !z.saiH; });
                    var n0b = function (v) { return Math.round(v) ? n0(Math.round(v)) : "0"; };
                    if (kq.ns) h2 += "<h6>Lương chính thức (NS 3341) — " + dongNS.filter(function (z) { return !z.lech.length; }).length + " khớp · " + dongNS.filter(function (z) { return z.lech.length; }).length + " lệch</h6>" +
                        (dongNS.some(function (z) { return z.lech.length; }) ? "<table class='tbl-ad__b'><thead><tr><th>Dòng</th><th>Nhân sự</th><th>Cột</th><th>Đang lưu</th><th>Theo file</th><th>Ghi</th></tr></thead><tbody>" +
                        dongNS.filter(function (z) { return z.lech.length; }).map(function (z) { return z.lech.map(function (c, j) { return "<tr>" + (j ? "" : "<td rowspan='" + z.lech.length + "'>" + z.fd.dong + "</td><td rowspan='" + z.lech.length + "'>" + E(z.fd.HoTen) + "<div class='mo'>" + E(z.fd.Ma) + "</div></td>") +
                            "<td>" + c + " · " + E(COT[c][0]) + "</td><td class='n'>" + (c === "G" ? n1(COT[c][1](z.x)) : n0b(COT[c][1](z.x))) + "</td><td class='n do'>" + (c === "G" ? n1(z.fd.v[c]) : n0b(z.fd.v[c])) + "</td>" +
                            (j ? "" : "<td rowspan='" + z.lech.length + "'>" + (z.khoa ? "<span class='do'>dòng đã duyệt — bỏ qua</span>" : z.saiQ ? "<span class='do'>Q ≠ H+I+J+K+N−P−thuế (file không có cột thuế / khấu trừ) — bỏ qua</span>" : "✔") + "</td>") + "</tr>"; }).join(""); }).join("") + "</tbody></table>" : "");
                    if (kq.ctv) h2 += "<h6>Lương CTV — " + dongCTV.filter(function (z) { return !z.lech.length; }).length + " khớp · " + dongCTV.filter(function (z) { return z.lech.length; }).length + " lệch</h6>" +
                        (dongCTV.some(function (z) { return z.lech.length; }) ? "<table class='tbl-ad__b'><thead><tr><th>Dòng</th><th>Nhân sự</th><th>Mức khoán D</th><th>Tăng thêm E</th><th>Tổng F</th><th>Tạm ứng G</th><th>Thực lãnh H</th><th>Ghi</th></tr></thead><tbody>" +
                        dongCTV.filter(function (z) { return z.lech.length; }).map(function (z) { return "<tr><td>" + z.fd.dong + "</td><td>" + E(z.fd.HoTen) + "<div class='mo'>" + E(z.fd.Ma) + "</div></td>" +
                            ["D", "E", "F", "G", "H"].map(function (c) { var l = z.lech.indexOf(c) >= 0; return "<td class='n'>" + (l ? n0b(z.cu[c]) + " → <b class='do'>" + n0b(z.fd.v[c]) + "</b>" : n0b(z.cu[c])) + "</td>"; }).join("") +
                            "<td>" + (z.saiH ? "<span class='do'>H ≠ F − G trong file — bỏ qua</span>" : "✔") + "</td></tr>"; }).join("") + "</tbody></table>" : "");
                    if (thieu.length) h2 += "<p class='do'>Không ghi được (" + thieu.length + "): " + E(thieu.join("; ")) + (duKien ? ". Tháng chưa lưu bảng lương — bấm «Lưu bảng lương» trước rồi import lại." : ". Kiểm tra mã NS / hồ sơ, loại nhân sự tại tháng.") + "</p>";
                    if (bo2.length) h2 += "<p class='mo'>Có trong hệ thống, không có trong file (giữ nguyên): " + E(bo2.join("; ")) + "</p>";
                    ghi = nsGhi.map(function (z) { return { loai: "ns", z: z }; }).concat(ctvGhi.map(function (z) { return { loai: "ctv", z: z }; }));
                    h2 += ghi.length ? "<p><b>Sẽ ghi " + ghi.length + " dòng</b> (" + nsGhi.length + " NS 3341 · " + ctvGhi.length + " CTV) cho khớp file — bấm «Đồng bộ theo file».</p>" : "<p class='ok'>✓ Không có dòng nào cần đồng bộ — số đang lưu đã khớp file" + (thieu.length ? " (trừ các dòng không ghi được ở trên)" : "") + ".</p>";
                    hd.coFile = true; if (!ghi.length) h2 += "<p class='mo'>Bấm «Đồng bộ theo file» để hệ thống kiểm tra lại toàn bộ số liệu tháng và đánh dấu số bất thường.</p>";
                    $x.html(h2); $nut.prop("disabled", false); setTimeout(function () { try { hd.win.center(); } catch (e) { } }, 0);
                }).fail(function (m) { $x.html(dau + "<p class='do'>" + E(typeof m === "string" ? m : "Không đọc được dữ liệu lương tháng.") + "</p>"); });
            }, function (m) { $x.html("<p class='do'>" + E(m) + "</p>"); });
        });
        function chay(win) {
            var kh = ilKhoaThang(); if (kh) return showErrorNotify(kh); if (!hd.coFile) return;
            if (!ghi.length) { win.close(); KIEM_SAU = { tep: hd.tenTep, so: 0 }; return mo("ns3341"); }   // số đã khớp file → chỉ kiểm tra
            var ly = w.prompt("Đồng bộ " + ghi.length + " dòng theo file «" + hd.tenTep + "» (lưu bản gốc, phục hồi theo lần).\nLý do / ghi chú:", "Import file lương " + hd.tenTep + " — đồng bộ theo file tháng " + k.thang + "/" + k.nam);
            if (ly === null) return; ly = $.trim(ly) || ("Import file lương " + hd.tenTep); $nut.prop("disabled", true);
            var loi = [], xong = 0, demo = false;
            ghi.reduce(function (p, it) { return p.then(function () {
                var z = it.z, v = z.fd.v, q;
                if (it.loai === "ns") { q = { HanhDong: "GHI", NhanSuId: g(z.x, "NhanSuId"), LyDo: ly, Nam: k.nam, Thang: k.thang }; "EFGHIJKNPQ".split("").forEach(function (c) { q[c] = c === "G" ? v[c] : Math.round(v[c]); }); q = goi("sl-ghibl", q); }
                else q = goi("sl-ghilk", { HanhDong: "GHI", KhoanId: g(z.x, "Id"), Muc: Math.round(v.D), ThanhTien: Math.round(v.F - v.E), TangThem: Math.round(v.E), ThucLanh: Math.round(v.H), LyDo: ly });
                return q.then(function (d) { xong++; if (d && d.DemoKhongGhi) demo = true; }, function (m) { loi.push(z.fd.HoTen + ": " + m); });
            }); }, $.Deferred().resolve().promise()).always(function () {
                kho = {}; napLK();
                if (demo) showErrorNotify("Bản demo: không ghi dữ liệu thật (" + xong + " dòng đã gửi).");
                else if (loi.length) showErrorNotify("Đã ghi " + (xong) + "/" + ghi.length + " dòng. Lỗi: " + loi.join("; "));
                else if (w.showSuccessNotify) w.showSuccessNotify("Đã đồng bộ " + xong + " dòng theo file — lưu bản gốc, phục hồi theo lần.");
                win.close(); KIEM_SAU = { tep: hd.tenTep, so: xong, demo: demo }; mo("ns3341");   // [02/12] tự kiểm tra toàn bộ sau import
            });
        }
    }
    $("#slImportLuong").on("click", importLuong);
    /* [02/12] TỰ KIỂM TRA SAU IMPORT: nạp lại Sổ lương → quét toàn bộ dòng NS 3341 (chuỗi công thức, lệch số liên kết, dưới mức sàn, tăng / giảm mạnh so tháng trước)
       và CTV (Thực lãnh = Tổng cộng − Tạm ứng, mức khoán ≠ Quá trình thâm niên) → bảng «Kết quả kiểm tra sau import». Ô bất thường trên sheet đã tự đánh dấu (đỏ / tím / ƒ lệch). */
    var KIEM_SAU = null;
    function baoCaoSauImport(ks) {
        if (!ve || ve.s.k !== "ns3341") return; var k = ky(), t = k.thang + "/" + k.nam, ds = [];
        var tr = {}; $("#slThan tr").each(function () { var $c = $(this).find("td.sx-tttang, td.sx-ttgiam"); if (!$c.length) return; var r = $(this).find("td[data-r]").first().attr("data-r"); if (r != null) tr[r] = $c.first().attr("title") || ""; });
        ve.dong.forEach(function (x, i) { if (x._nhom) return; var kt = kiemTraDong(x), san = kiemSan(x), li = [];
            kt.ct.filter(function (z) { return !z.ok; }).forEach(function (z) { li.push("<b class='do'>Sai công thức</b> " + z.ma + " = " + E(z.ct) + ": đang " + n0b0(z.co) + ", đúng ra " + n0b0(z.mong)); });
            kt.lech.forEach(function (z) { li.push("<b class='do'>Lệch số liên kết</b> " + z.ma + " " + E(z.ten) + ": lưu " + n0b0(z.luu) + " ≠ theo liên kết / công thức " + n0b0(z.song)); });
            if (san && san.canh) li.push("<b class='do'>Dưới mức sàn</b> — " + E(moTaSan(san).split("\n")[0]));
            if (tr[i]) { var pcT = /\(([\d.,]+)%\)/.exec(tr[i]), pT = pcT ? parseFloat(pcT[1].replace(/\./g, "").replace(",", ".")) : 0;   // chỉ báo biến động ≥ 20% so tháng trước
                if (pT >= 20) li.push("<b class='do'>Biến động lớn so tháng trước</b> (" + pcT[1] + "%) — " + E(String(tr[i]).split("\n").slice(1).join(" · "))); }
            if (li.length) ds.push({ ten: x.HoTen, loai: "NS 3341", li: li }); });
        $.when(nguon("ctv"), nguon("bl"), nguon("gc"), nguon("min")).always(function (ctv, bl, gc, mn) {
            var rows = []; try { rows = SHEET_K.ctv.dong({ ctv: ctv || [], bl: bl || [], gc: gc || [], min: mn || [] }).filter(function (x) { return !x._nhom; }); } catch (e) { }
            rows.forEach(function (x) { var li = [], D = so(g(x, "MucTienCongKhoan")) || so(g(x, "ThanhTien")), Ev = so(g(x, "NgayNghiTangThem")), F = so(g(x, "ThanhTien")) + Ev, H = so(g(x, "TongThucLanh")), gd = gdTai(x);
                if (H < 0 || H > F + 1) li.push("<b class='do'>Thực lãnh bất thường</b>: H " + n0b0(H) + " so với Tổng cộng F " + n0b0(F));
                if (gd && gd.LuongCB != null && so(gd.LuongCB) > 0 && Math.abs(so(gd.LuongCB) - D) > 1) li.push("<b class='do'>Mức khoán khác Quá trình thâm niên</b>: " + n0b0(D) + " ≠ " + n0b0(gd.LuongCB));
                if (D > 0 && Ev > D) li.push("<b>Tăng thêm lớn hơn mức khoán</b>: " + n0b0(Ev) + " > " + n0b0(D));
                if (li.length) ds.push({ ten: g(x, "HoTen"), loai: "CTV", li: li }); });
            var h = "<div class='tbl-ad'><p>Đã import «<b>" + E(ks.tep || "") + "</b>» — " + (ks.demo ? "bản demo không ghi dữ liệu thật, " : "") + ks.so + " dòng ghi. Hệ thống đã kiểm tra lại toàn bộ lương tháng <b>" + t + "</b>.</p>" +
                (ds.length ? "<p class='do'><b>⚠ " + ds.length + " người có số bất thường</b> — ô liên quan đã được đánh dấu trên sheet (đỏ: sai công thức · ƒ: lệch số liên kết · ▲▼: biến động so tháng trước, báo khi ≥ 20%).</p>" +
                    "<table class='tbl-ad__b'><thead><tr><th>Nhân sự</th><th>Sheet</th><th>Bất thường</th></tr></thead><tbody>" + ds.map(function (z) { return "<tr><td>" + E(z.ten) + "</td><td>" + z.loai + "</td><td>" + z.li.join("<br>") + "</td></tr>"; }).join("") + "</tbody></table>"
                    : "<p class='ok'><b>✓ Không phát hiện số bất thường</b> — mọi dòng khớp công thức, số liên kết, mức sàn và Quá trình thâm niên.</p>") + "</div>";
            hopThoai("🩺 Kết quả kiểm tra sau import — tháng " + t, h, ds.length ? [["🩺 Kiểm tra liên kết & khắc phục", function ($w, win) { win.close(); moKiemTra(); return false; }], ["Đóng"]] : [["Đóng"]], 1000);
        });
    }
    /* ===== [02/12] RESET MẶC ĐỊNH THEO CÁCH TÍNH HỆ THỐNG (tháng chưa duyệt / chưa chi) =====
       NS 3341: E = Quá trình thâm niên (nguồn E đang chọn) · F = E × tỷ lệ NLĐ (nghỉ ≥ 14 ngày → 0) · G giữ ngày công · H = E ÷ J5 × G − F · I = G × cơm/ngày · J = G × %xăng × Lmin ÷ J5
                (chưa có chế độ → giữ số đang lưu theo công) · K = tiền làm thêm giờ (giờ × 1,5/2 × E ÷ 176) · N = tạm ứng mặc định 3 tháng đã chi (khác → 0) · P = 0 · Q = H+I+J+K+N−P−thuế−khấu trừ.
       CTV: D = mức khoán Quá trình thâm niên (chưa có → giữ) · E = tiền làm thêm giờ · G = 0 · H = F = D + E.
       Ghi: phục hồi mọi ô sửa tay sheet NS 3341 + CTV (lịch sử) → sl-ghibl / sl-ghilk từng dòng đổi (bản gốc, phục hồi theo lần). */
    function mdNS(x) {
        var gd = gdTai(x) || {}, eQ = eNguon(gd), E0 = eQ != null ? eQ : so(x.LuongCoBan), G = so(x.SoCong), j5 = j5Cua(x), g0 = so(x.SoCong);
        var F = j5 > 0 && j5 - G >= 14 ? 0 : Math.round(E0 * tl().nld), H = Math.round(j5 > 0 ? E0 / j5 * G : E0) - F;
        var I = gd.ComNgay != null ? Math.round(G * so(gd.ComNgay)) : so(x.PcAnTrua);
        var tlx = gd.TyLeXang != null ? so(gd.TyLeXang) : null; if (tlx != null && tlx > 1) tlx = tlx / 100;
        var J = tlx != null && so(LMIN_KY.v) && j5 ? Math.round(G * tlx * so(LMIN_KY.v) / j5) : so(x.PcXangXe);
        var h = gioCua(x.HoTen, x.MaNhanSu), K = h ? Math.round((h.t * 1.5 + h.c * 2) * E0 / 176) : 0;
        var zN = tuMD(x), N = zN && zN.MacDinh != null ? so(zN.MacDinh) : 0, P = 0, Q = H + I + J + K + N - P - so(x.ThueTncn) - so(x.KhauTruKhac);
        return { E: Math.round(E0), F: F, G: G, H: H, I: I, J: J, K: K, N: N, P: P, Q: Q, _g0: g0 };
    }
    function mdCTV(x) {
        var gd = gdTai(x) || {}, D0 = gd.LuongCB != null && so(gd.LuongCB) > 0 ? so(gd.LuongCB) : (so(g(x, "MucTienCongKhoan")) || so(g(x, "ThanhTien")));
        var h = gioCua(g(x, "HoTen"), g(x, "MaNhanSu")), lm = so(LMIN_KY.v), Ev = h ? Math.round((h.t * 1.5 + h.c * 2) * (lm ? Math.min(D0, lm) : D0) / 176) : 0;
        return { D: Math.round(D0), E: Ev, F: Math.round(D0) + Ev, G: 0, H: Math.round(D0) + Ev };
    }
    var RS_CHO = false;
    function napLsReset(hd) {
        var t = ky().thang + "/" + ky().nam;
        goi("sl-ghibl", { HanhDong: "RS_DS" }).then(function (d) {
            var l = (d && d.Lan) || [], moi = l.filter(function (z) { return !z.DaPhucHoi; })[0];
            hd.$w.find(".rs-ls").html(l.length ? "<table class='tbl-ad__b'><thead><tr><th>Lần</th><th>Lý do</th><th>Người · lúc</th><th>Đã chụp</th><th>Trạng thái</th><th></th></tr></thead><tbody>" +
                l.map(function (z) { return "<tr><td>#" + z.Id + "</td><td>" + E(z.LyDo || "") + "</td><td>" + E((z.Nguoi || "") + " " + (z.Ngay || "")) + "</td><td>" + z.SoDongBL + " bảng lương · " + z.SoDongLK + " khoán" + (z.SoDC ? " · " + z.SoDC + " ô sửa tay" : "") + "<div class='mo'>BL " + n0b0(z.TongBL) + " · khoán " + n0b0(z.TongLK) + "</div></td>" +
                    "<td>" + (z.DaPhucHoi ? "đã phục hồi — " + E((z.NguoiPhucHoi || "") + " " + (z.NgayPhucHoi || "") + (z.LyDoPhucHoi ? ": " + z.LyDoPhucHoi : "")) : "<b>đang áp dụng</b>") + "</td>" +
                    "<td>" + (!z.DaPhucHoi && moi && moi.Id === z.Id && !daChiKhoa() ? "<button type='button' class='sl-nut' data-rsph='" + z.Id + "'>↶ Phục hồi lần này</button>" : "") + "</td></tr>"; }).join("") + "</tbody></table>"
                : "<p class='mo'>Chưa có lần reset nào.</p>");
        }, function () { hd.$w.find(".rs-ls").html("<p class='mo'>Không đọc được lịch sử reset.</p>"); });
        hd.$w.off("click.rsph").on("click.rsph", "[data-rsph]", function () {
            var id = this.getAttribute("data-rsph");
            var hx = "<div class='tbl-ad'><p class='do'><b>⚠ Phục hồi lần reset #" + id + "</b> — trả TOÀN BỘ bảng lương, lương khoán và ô sửa tay tháng " + t + " về đúng như trước khi reset.</p>" +
                "<p class='mo'>Số hiện tại được chụp lại trước khi phục hồi (đề phòng nhầm).</p><p><label>Lý do phục hồi (bắt buộc)<textarea class='form-control rs-ly' rows='2'></textarea></label></p></div>";
            var hc = hopThoai("Xác nhận phục hồi — lần reset #" + id, hx, [["Xác nhận phục hồi", function ($w, win) { var ly = $.trim($w.find(".rs-ly").val()); if (!ly) { showErrorNotify("Nhập lý do phục hồi."); return false; }
                goi("sl-ghibl", { HanhDong: "RS_PHUCHOI", LanId: +id, LyDo: ly }).then(function (r) { win.close(); hd.win.close(); if (r && r.DemoKhongGhi) return showErrorNotify("Bản demo: không ghi dữ liệu thật.");
                    kho = {}; napLK(); if (w.showSuccessNotify) w.showSuccessNotify("Đã phục hồi tháng " + t + " về trước lần reset #" + id + "."); mo(dang); }, function (m) { showErrorNotify(m); });
                return false; }], ["Huỷ"]], 600);
        });
    }
    function resetMacDinh() {
        if (daChiKhoa()) return showErrorNotify(MSG_KHOA);
        napDuyet(true).always(function () {
            if (LD.d && LD.d.DaDuyet) return showErrorNotify("Lương tháng " + ky().thang + "/" + ky().nam + " ĐÃ DUYỆT — không reset. Cần đề nghị mở khoá (quy trình duyệt) trước.");
            if (!ve || ve.s.k !== "ns3341") { RS_CHO = true; return mo("ns3341"); }   // cần sheet Lương chính thức (Quá trình thâm niên, giờ công, J5 đã nạp)
            var k = ky(), t = k.thang + "/" + k.nam, COT_NS = { E: "Mức lương", F: "Trừ BH", H: "Lương thực lĩnh", I: "Cơm", J: "Xăng", K: "Thêm giờ / khoản khác", N: "Tạm ứng DA", P: "Tạm ứng lương", Q: "Thanh toán" };
            var nsDs = ve.dong.filter(function (x) { return !x._nhom && !x._duKien && g(x, "NhanSuId"); }), doiNS = [], khoaNS = [];
            nsDs.forEach(function (x) { var m = mdNS(x), lech = Object.keys(COT_NS).filter(function (c) { return Math.abs(Math.round(ns(x, c)) - m[c]) > 1; });
                if (!lech.length) return; if (khoaLuu(x)) return khoaNS.push(x.HoTen); doiNS.push({ x: x, m: m, lech: lech }); });
            $.when(nguon("ctv"), nguon("bl"), nguon("gc"), nguon("min")).then(function (ctv, bl, gc, mn) {
                var ctvDs = [], doiCTV = []; try { ctvDs = SHEET_K.ctv.dong({ ctv: ctv || [], bl: bl || [], gc: gc || [], min: mn || [] }).filter(function (x) { return !x._nhom && g(x, "Id"); }); } catch (e) { }
                napLienKet({ gc: gc, bl: bl, min: mn });
                ctvDs.forEach(function (x) { var m = mdCTV(x), cu = { D: so(g(x, "MucTienCongKhoan")) || so(g(x, "ThanhTien")), E: so(g(x, "NgayNghiTangThem")), H: so(g(x, "TongThucLanh")) };
                    cu.F = so(g(x, "ThanhTien")) + cu.E; cu.G = cu.F - cu.H; var lech = ["D", "E", "F", "G", "H"].filter(function (c) { return Math.abs(Math.round(cu[c]) - m[c]) > 1; }); if (lech.length) doiCTV.push({ x: x, m: m, cu: cu, lech: lech }); });
                var soDc = Object.keys(dc).filter(function (q) { return /^(ns3341|ctv)\u0001/.test(q); }).length;
                var h = "<div class='tbl-ad'><p>Reset lương tháng <b>" + t + "</b> về <b>mặc định theo cách tính hệ thống</b> (lương chưa duyệt). Ngày công (G) giữ nguyên; tạm ứng lương, khoản khác, tăng thêm nhập tay về 0.</p>" +
                    (soDc ? "<p class='do'>✎ Có " + soDc + " ô sửa tay trên sheet NS 3341 / CTV — sẽ phục hồi về công thức (lưu lịch sử).</p>" : "") +
                    "<h6>Lương chính thức — " + doiNS.length + " dòng đổi</h6>" + (doiNS.length ? "<table class='tbl-ad__b'><thead><tr><th>Nhân sự</th><th>Thay đổi (đang có → mặc định)</th></tr></thead><tbody>" +
                        doiNS.map(function (z) { return "<tr><td>" + E(z.x.HoTen) + "</td><td>" + z.lech.map(function (c) { return c + " " + E(COT_NS[c]) + ": " + n0b0(ns(z.x, c)) + " → <b class='do'>" + n0b0(z.m[c]) + "</b>"; }).join("<br>") + "</td></tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Không đổi.</p>") +
                    (khoaNS.length ? "<p class='mo'>Dòng đã duyệt — giữ nguyên: " + E(khoaNS.join(", ")) + "</p>" : "") +
                    "<h6>Lương CTV — " + doiCTV.length + " dòng đổi</h6>" + (doiCTV.length ? "<table class='tbl-ad__b'><thead><tr><th>Nhân sự</th><th>Mức khoán D</th><th>Tăng thêm E</th><th>Tạm ứng G</th><th>Thực lãnh H</th></tr></thead><tbody>" +
                        doiCTV.map(function (z) { return "<tr><td>" + E(g(z.x, "HoTen")) + "</td>" + ["D", "E", "G", "H"].map(function (c) { return "<td class='n'>" + (z.lech.indexOf(c) >= 0 ? n0b0(z.cu[c]) + " → <b class='do'>" + n0b0(z.m[c]) + "</b>" : n0b0(z.cu[c])) + "</td>"; }).join("") + "</tr>"; }).join("") + "</tbody></table>" : "<p class='mo'>Không đổi.</p>") +
                    "<p class='mo'>Mọi dòng ghi đều lưu bản gốc — phục hồi theo lần ở «Kiểm tra liên kết» (NS 3341) và ↺ cạnh tên (CTV); ô sửa tay xem ở «Ô đã sửa».</p></div>";
                var coGhi = doiNS.length || doiCTV.length || soDc;
                h = h.replace(/<\/div>$/, "<h6>Lịch sử reset tháng " + t + " <small class='mo'>(mỗi lần reset chụp lại toàn bộ số liệu tháng trước khi ghi — phục hồi được cả tháng)</small></h6><div class='rs-ls'><p class='mo'>Đang tải…</p></div></div>");
                var hdX = hopThoai("↺ Reset mặc định hệ thống — tháng " + t, h, coGhi ? [["↺ Reset theo hệ thống…", function ($w, win) { xacNhanReset(win); return false; }], ["Đóng"]] : [["Đóng"]], 1000);
                napLsReset(hdX);
                // [02/12] CỬA SỔ XÁC NHẬN riêng: tóm tắt + lý do bắt buộc + tích xác nhận → mới cho ghi
                function xacNhanReset(winX) {
                    var hx = "<div class='tbl-ad'><p class='do'><b>⚠ Xác nhận reset lương tháng " + t + " về mặc định theo cách tính hệ thống</b></p><ul>" +
                        "<li>" + doiNS.length + " dòng Lương chính thức và " + doiCTV.length + " dòng Lương CTV sẽ được ghi lại theo công thức hệ thống.</li>" +
                        (soDc ? "<li>" + soDc + " ô sửa tay trên sheet sẽ trả về công thức.</li>" : "") +
                        "<li>Tạm ứng lương, khoản khác, tăng thêm nhập tay → 0; tạm ứng dự án theo mặc định 3 tháng đã chi.</li>" +
                        "<li>Trước khi ghi, hệ thống <b>chụp lại toàn bộ số liệu tháng</b> (bảng lương, lương khoán, ô sửa tay) — có thể <b>phục hồi cả tháng</b> ở «Lịch sử reset».</li></ul>" +
                        "<p><label>Lý do reset (bắt buộc)<textarea class='form-control rs-ly' rows='2'>Reset mặc định theo cách tính hệ thống tháng " + t + "</textarea></label></p>" +
                        "<p><label><input type='checkbox' class='rs-ok'> Tôi đã xem danh sách thay đổi và đồng ý reset</label></p></div>";
                    var hc = hopThoai("Xác nhận reset — tháng " + t, hx, [["Xác nhận reset", function ($w, win) { var ly = $.trim($w.find(".rs-ly").val()); if (!ly) { showErrorNotify("Nhập lý do reset."); return false; }
                        win.close(); chayReset(ly, winX); return false; }, "rs-xn"], ["Huỷ"]], 640);
                    var $xn = hc.$w.find(".rs-xn").prop("disabled", true); hc.$w.on("change input", ".rs-ok, .rs-ly", function () { $xn.prop("disabled", !(hc.$w.find(".rs-ok").is(":checked") && $.trim(hc.$w.find(".rs-ly").val()))); });
                }
                function chayReset(ly, win) {
                    var loi = [], xong = 0, demo = false, lan = null;
                    // (1) chụp toàn bộ tháng trước khi ghi — lỗi chụp thì DỪNG, không ghi gì
                    goi("sl-ghibl", { HanhDong: "RS_CHUP", LyDo: ly }).then(function (r) {
                        if (r && r.DemoKhongGhi) demo = true; lan = r && r.LanId; var lyL = (lan ? "[Reset #" + lan + "] " : "") + ly, p0 = $.Deferred().resolve().promise();
                        var buoc = function (f) { p0 = p0.then(f); };
                        if (soDc) ["ns3341", "ctv"].forEach(function (sh) { buoc(function () { return goi("sl-dc-phuchoi", { Sheet: sh, LyDo: lyL }).then(function (d) { if (d && d.DemoKhongGhi) demo = true; }, function (m) { loi.push("Ô sửa tay " + sh + ": " + m); }); }); });
                        doiNS.forEach(function (z) { buoc(function () { var q = { HanhDong: "GHI", NhanSuId: g(z.x, "NhanSuId"), LyDo: lyL }; "EFGHIJKNPQ".split("").forEach(function (c) { q[c] = c === "G" ? z.m.G : Math.round(z.m[c]); });
                            return goi("sl-ghibl", q).then(function (d) { xong++; if (d && d.DemoKhongGhi) demo = true; }, function (m) { loi.push(z.x.HoTen + ": " + m); }); }); });
                        doiCTV.forEach(function (z) { buoc(function () { return goi("sl-ghilk", { HanhDong: "GHI", KhoanId: g(z.x, "Id"), Muc: z.m.D, ThanhTien: z.m.D, TangThem: z.m.E, ThucLanh: z.m.H, LyDo: lyL })
                            .then(function (d) { xong++; if (d && d.DemoKhongGhi) demo = true; }, function (m) { loi.push(g(z.x, "HoTen") + ": " + m); }); }); });
                        return p0;
                    }, function (m) { loi.push("Không chụp được số liệu trước reset — đã dừng, không ghi: " + m); }).always(function () {
                        win.close(); kho = {}; napLK();
                        if (demo) showErrorNotify("Bản demo: không ghi dữ liệu thật (" + xong + " dòng đã gửi).");
                        else if (loi.length) showErrorNotify((xong ? "Đã reset " + xong + " dòng. " : "") + "Lỗi: " + loi.join("; ") + (lan ? " — có thể phục hồi lần reset #" + lan + "." : ""));
                        else if (w.showSuccessNotify) w.showSuccessNotify("Đã reset " + xong + " dòng (lần #" + lan + ") — phục hồi cả tháng ở «Mặc định hệ thống» › Lịch sử reset.");
                        mo(dang); });
                }
            }, function (m) { showErrorNotify(typeof m === "string" ? m : "Không đọc được dữ liệu lương khoán."); });
        });
    }
    $("#slResetMD").on("click", resetMacDinh);
    (function () { var u = new URLSearchParams(location.search), n = +u.get("nam"), t = +u.get("thang"); if (n > 2000) $("#slNam").val(n); if (t >= 1 && t <= 12) $("#slThang").val(t); })();   // [02/12] link sâu từ thông báo / thư duyệt lương
    var q = new URLSearchParams(location.search).get("sheet"), nho = null; try { nho = localStorage.getItem("soLuong:sheet"); } catch (e) { }
    var DOI_TEN = { xepluong: "quatrinh", thamnien: "quatrinh" }; q = DOI_TEN[q] || q; nho = DOI_TEN[nho] || nho;   // 3 sheet cũ đã gộp
    mo(SHEET.some(function (x) { return x.k === q; }) ? q : SHEET.some(function (x) { return x.k === nho; }) ? nho : "ns3341");
})(window.jQuery, window);
