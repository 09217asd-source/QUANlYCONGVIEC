/* sb-giaoviec.js (12/12/2026) — màn «Giao việc» theo «Mô tả smartbee» mục 1.3 (/XuLyCongViec/MenuGiaoViec).
   Quản lý giao cho cấp dưới các việc ĐÃ LẬP KẾ HOẠCH ở thông tin dự án.
   - Đọc: lệnh gv-ds (sp_QCV_GiaoViec qua /QuanLyCongViec/KhoiLuong): 0 đầu · 1 dự án phụ trách · 2 dòng kế hoạch (dự trù công việc)
     · 3 việc QLCV trong kỳ · 4 khả năng nhân sự. Chỉ đọc; quyền theo dự án phụ trách (SP).
   - Ghi: popup Giao việc QLCV sẵn có (ShowInsertPopup, điền sẵn dự án + tên mục kế hoạch), Phân bổ nhanh (SBPhanBo), xem / sửa việc
     (ShowViewPopup). Lưu trong popup phát sb:qlcvDaLuu → nạp lại.
   - Lọc: khoảng ngày (máy chủ), dự án / trạng thái / nhân sự / tìm không dấu (tại chỗ). Đổi lọc mà rỗng → «Không có dữ liệu».
   - Mọi khung nổi (menu Xử lý ▾) đóng bằng ✕ / Esc / bấm ra ngoài. */
(function ($) {
    "use strict";
    var $r = $("#gvxTrang"); if (!$r.length) return;
    var D = null, loi = "", dangNap = false, mo = {}, moDong = {}, xemHetNs = false, the = "";
    var TT = { 1: ["Chưa giao", "mo"], 2: ["Đã giao", "giao"], 3: ["Đang làm", "lam"], 4: ["Chờ xác nhận", "duyet"], 5: ["Lỗi", "loi"], 6: ["Hoàn thành", "xong"] };
    var TTKH = { CHUA: ["Chưa giao", "mo"], DL: ["Đang làm", "lam"], QH: ["Quá hạn", "do"], HT: ["Hoàn thành", "xong"] };
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n, k) { n = +n || 0; return n.toLocaleString("vi-VN", { minimumFractionDigits: k == null ? 1 : k, maximumFractionDigits: k == null ? 1 : k }); }
    function soG(n) { n = +n || 0; return n.toLocaleString("vi-VN", { maximumFractionDigits: 5 }); }
    function iso(d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0"); }
    function ngay(s) { if (!s) return ""; var d = new Date(String(s).slice(0, 10) + "T00:00:00"); return isNaN(d) ? "" : String(d.getDate()).padStart(2, "0") + "/" + String(d.getMonth() + 1).padStart(2, "0") + "/" + d.getFullYear(); }
    function bo(s) { return window.sbBoDau ? window.sbBoDau(s) : String(s || "").toLowerCase(); }
    function L(k) { return $r.find("[data-gvx-loc='" + k + "']"); }
    function V(k) { return $r.find("[data-gvx-vung='" + k + "']"); }
    function lc(id) { return String(id || "").toLowerCase(); }

    /* ---------- nạp ---------- */
    var hom = new Date(); L("tu").val(iso(new Date(hom.getFullYear(), hom.getMonth(), 1))); L("den").val(iso(new Date(hom.getFullYear(), hom.getMonth() + 1, 0)));
    function nap() {
        dangNap = true; loi = ""; ve();
        $.ajax({ url: "/QuanLyCongViec/KhoiLuong", type: "POST", dataType: "json", global: false,
            data: { lenh: "gv-ds", congViecId: "", duLieu: JSON.stringify({ TuNgay: L("tu").val() || null, DenNgay: L("den").val() || null }) } })
            .done(function (r) {
                if (!(r && (r.IsSuccess || r.Success || r.success))) { loi = (r && (r.Message || r.message)) || "Không đọc được dữ liệu."; D = null; return; }
                var t = r.Data || [];
                D = { dau: (t[0] || [])[0] || {}, da: t[1] || [], kh: t[2] || [], viec: t[3] || [], ns: t[4] || [] };
                if (!Object.keys(mo).length && D.da.length) mo[lc(D.da[0].Id)] = 1;   // mở sẵn dự án đầu như hình
            })
            .fail(function () { loi = "Mất kết nối, hãy thử lại."; D = null; })
            .always(function () { dangNap = false; veLocChon(); ve(); });
    }

    /* ---------- lọc tại chỗ ---------- */
    function locDa() { return lc(L("duan").val()); }
    function locNs() { return lc(L("ns").val()); }
    function viecLoc() {
        if (!D) return []; var da = locDa(), ns = locNs(), t = L("tim").val();
        return D.viec.filter(function (v) {
            return (!da || lc(v.DuAnId) === da) && (!ns || lc(v.NguoiId) === ns) &&
                (!t || !window.sbCo || window.sbCo(v.TenCongViec + " " + v.NguoiThucHien + " " + tenDa(v.DuAnId), t));
        });
    }
    var _daTen = {};
    function tenDa(id) { return _daTen[lc(id)] || ""; }
    function khCua(daId) { return D.kh.filter(function (k) { return lc(k.DuAnId) === lc(daId); }); }
    function viecCua(daId, dmId) { return D.viec.filter(function (v) { return lc(v.DuAnId) === lc(daId) && (dmId === undefined || lc(v.DmCongViecId) === lc(dmId)); }); }
    function dongLoc(daId) {
        var tt = L("tt").val() || the, ns = locNs(), t = L("tim").val(), d = D.da.filter(function (x) { return lc(x.Id) === lc(daId); })[0] || {};
        var timDa = t && window.sbCo && window.sbCo(d.TenDuAn + " " + d.MaDuAn, t);
        return khCua(daId).filter(function (k) {
            if (tt && k.TrangThai !== tt) return false;
            if (ns && !viecCua(daId, k.DmCongViecId).some(function (v) { return lc(v.NguoiId) === ns; })) return false;
            if (t && !timDa && window.sbCo && !window.sbCo(k.TenGoi + " " + k.Ma, t) && !viecCua(daId, k.DmCongViecId).some(function (v) { return window.sbCo(v.TenCongViec + " " + v.NguoiThucHien, t); })) return false;
            return true;
        });
    }
    function viecRieng(daId) {   // việc của dự án chưa gắn mục kế hoạch (dự án chưa có kế hoạch, hoặc việc ngoài kế hoạch)
        var ns = locNs(), t = L("tim").val(), tt = L("tt").val() || the;
        return viecCua(daId).filter(function (v) {
            if (v.DmCongViecId) return false;
            if (ns && lc(v.NguoiId) !== ns) return false;
            if (t && window.sbCo && !window.sbCo(v.TenCongViec + " " + v.NguoiThucHien + " " + tenDa(daId), t)) return false;
            if (tt) { var k = ttViec(v); if (k !== tt) return false; }
            return true;
        });
    }
    function ttViec(v) { return v.TrangThaiId === 6 ? "HT" : v.QuaHan ? "QH" : (v.TrangThaiId === 3 || v.TrangThaiId === 4) ? "DL" : "CHUA"; }
    function daHien() {
        var da = locDa();
        return D.da.filter(function (d) { if (da && lc(d.Id) !== da) return false; return dongLoc(d.Id).length || viecRieng(d.Id).length; });
    }

    /* ---------- vẽ ---------- */
    function veLocChon() {
        if (!D) return;
        _daTen = {}; D.da.forEach(function (d) { _daTen[lc(d.Id)] = d.TenDuAn; });
        var da = L("duan").val(), ns = L("ns").val();
        L("duan").html("<option value=''>Tất cả dự án</option>" + D.da.map(function (d) { return "<option value='" + E(lc(d.Id)) + "'>" + E(d.TenDuAn) + "</option>"; }).join("")).val(D.da.some(function (d) { return lc(d.Id) === lc(da); }) ? lc(da) : "");
        var nsDs = {}; D.viec.forEach(function (v) { if (v.NguoiId) nsDs[lc(v.NguoiId)] = v.NguoiThucHien || "—"; });
        L("ns").html("<option value=''>Tất cả nhân sự</option>" + Object.keys(nsDs).sort(function (a, b) { return nsDs[a].localeCompare(nsDs[b], "vi"); }).map(function (id) { return "<option value='" + E(id) + "'>" + E(nsDs[id]) + "</option>"; }).join("")).val(nsDs[lc(ns)] ? lc(ns) : "");
    }
    function ve() { veThe(); veDs(); vePhai(); }
    function veThe() {
        var l = D ? viecLoc() : [], soDa = D ? (locDa() ? 1 : D.da.length) : null, ht = 0, dang = 0, cho = 0, qh = 0;
        l.forEach(function (v) { if (v.TrangThaiId === 6) ht++; else { if (v.TrangThaiId === 3) dang++; if (v.TrangThaiId === 4) cho++; if (v.QuaHan) qh++; } });
        var c = [["", "Dự án phụ trách", "far fa-folder", "", soDa], ["", "Việc đã giao", "far fa-clipboard", "", l.length],
            ["HT", "Hoàn thành", "far fa-check-circle", "is-xanhla", ht, l.length ? " <small>(" + so(ht * 100 / l.length) + "%)</small>" : ""],
            ["DL", "Đang làm", "fas fa-sync-alt", "is-xanh", dang], ["CHO", "Chờ xác nhận", "fas fa-layer-group", "is-vang", cho], ["QH", "Quá hạn", "far fa-clock", "is-do", qh]];
        V("the").html(c.map(function (x) {
            var n = D ? x[4] : "…", on = x[0] && the === x[0];
            return "<button type='button' class='gvx-the__o " + x[3] + (on ? " is-on" : "") + "' data-gvx-the='" + x[0] + "'" + (x[0] && x[0] !== "CHO" ? " title='Lọc dòng kế hoạch: " + x[1] + "'" : x[0] === "CHO" ? " title='Mở danh sách việc chờ xác nhận ở Xử lý công việc'" : " tabindex='-1'") + " aria-pressed='" + !!on + "'>" +
                "<i class='" + x[2] + "' aria-hidden='true'></i><span><em>" + x[1] + "</em><b>" + n + (x[5] || "") + "</b></span></button>";
        }).join(""));
    }
    function thanh(pt, cls) { pt = Math.max(0, Math.min(100, +pt || 0)); return "<i class='gvx-thanh " + (cls || "") + "'><s style='width:" + pt + "%'></s></i>"; }
    function veDs() {
        var $d = V("ds");
        if (dangNap && !D) { $d.html("<div class='gvx-trong'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tải…</div>"); return; }
        if (loi) { $d.html("<div class='gvx-trong is-loi'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>" + E(loi) + " <button type='button' class='btn btn-light border' data-gvx='nap'>Thử lại</button></div>"); return; }
        if (!D) return;
        var ds = daHien();
        if (!ds.length) { $d.html("<div class='gvx-trong'><i class='far fa-folder-open' aria-hidden='true'></i>Không có dữ liệu" + (D.da.length ? " theo bộ lọc" : " — bạn chưa phụ trách dự án nào đang triển khai") + "</div>"); return; }
        $d.html(ds.map(khoiDa).join(""));
        if (window.SBChamNhanh && SBChamNhanh.qrNho) $d.find("[data-gvx-qr]").each(function () { this.innerHTML = SBChamNhanh.qrNho(this.getAttribute("data-gvx-qr")); });
    }
    function tongDa(d) {
        var kh = 0, giao = 0, th = 0; khCua(d.Id).forEach(function (k) { kh += +k.CongKh || 0; giao += +k.DaGiao || 0; th += +k.DaThucHien || 0; });
        if (!d.CoKeHoach) viecCua(d.Id).forEach(function (v) { giao += +v.GioDuKien || 0; });
        return { kh: kh, giao: giao, th: th };
    }
    function khoiDa(d) {
        var id = lc(d.Id), m = !!mo[id], t = tongDa(d), pt = t.kh ? t.giao * 100 / t.kh : 0, con = t.kh - t.giao;
        var h = "<section class='gvx-da" + (m ? " is-mo" : "") + "' data-gvx-da='" + E(id) + "'>" +
            "<header class='gvx-da__dau' role='button' tabindex='0' aria-expanded='" + m + "' data-gvx-mo='" + E(id) + "'>" +
            "<i class='fas fa-chevron-" + (m ? "down" : "right") + " gvx-da__mui' aria-hidden='true'></i><i class='far fa-folder gvx-da__ic' aria-hidden='true'></i>" +
            "<span class='gvx-da__ten' title='" + E(d.MaDuAn + " — " + d.TenDuAn + (d.ChuTri ? " · Chủ trì: " + d.ChuTri : "")) + "'>" + E(d.TenDuAn) + "</span>" +
            (window.SBDuAnAnh ? SBDuAnAnh.html(d.Id, d.MaDuAn, { kieu: "phu", ten: d.TenDuAn }) : "") +   // 13/12: ảnh đại diện dự án
            "<span class='gvx-da__qr' data-gvx-qr='" + E(id) + "'></span>" +
            "<span class='gvx-chip is-vang'>" + E(d.TenTrangThai) + "</span>" +
            (d.CoKeHoach ? "<span class='gvx-da__so'>KH: <b>" + so(t.kh) + "h</b><i>|</i>Đã giao: <b>" + so(t.giao) + "h</b><i>|</i>Còn: <b class='" + (con < 0 ? "is-do" : "") + "'>" + so(con) + "h</b></span>" +
                thanh(pt, pt > 100 ? "is-do" : "is-xanhla") + "<span class='gvx-da__pt'>" + so(pt) + "%</span>"
                : "<span class='gvx-chip is-mo'>Chưa có kế hoạch</span><span class='gvx-da__so'>Đã giao: <b>" + so(t.giao) + "h</b> · " + viecCua(d.Id).length + " việc</span>") +
            "</header>";
        if (m) h += thanDa(d, t);
        return h + "</section>";
    }
    function thanDa(d, t) {
        var id = lc(d.Id), rows = dongLoc(d.Id), rieng = viecRieng(d.Id), h = "<div class='gvx-da__than'>";
        if (d.CoKeHoach) {
            h += "<div class='gvx-bang' role='table' aria-label='Công việc theo kế hoạch — " + E(d.TenDuAn) + "'><div class='gvx-hang is-dau' role='row'>" +
                ["#", "Công việc (theo kế hoạch)", "ĐVT", "SL KH", "Đơn giá (h)", "Công KH", "Đã giao", "Đã thực hiện", "Tiến độ", "Hạn hoàn thành", "Trạng thái", "Thao tác"].map(function (c, i) { return "<span role='columnheader'" + (i >= 3 && i <= 7 ? " class='so'" : "") + ">" + c + "</span>"; }).join("") + "</div>";
            if (!rows.length) h += "<div class='gvx-trong is-nho'>Không có dòng kế hoạch theo bộ lọc</div>";
            var tk = 0, tg = 0, tt = 0;
            rows.forEach(function (k, i) {
                tk += +k.CongKh || 0; tg += +k.DaGiao || 0; tt += +k.DaThucHien || 0;
                var s = TTKH[k.TrangThai] || TTKH.CHUA, khoa = id + "|" + lc(k.DmCongViecId), vm = !!moDong[khoa], cv = viecCua(d.Id, k.DmCongViecId), td = +k.TienDo || 0;
                h += "<div class='gvx-hang" + (k.TrangThai === "QH" ? " is-qh" : "") + "' role='row'>" +
                    "<span>" + (i + 1) + "</span>" +
                    "<span class='gvx-hang__ten'><button type='button' class='gvx-lk' data-gvx-dong='" + E(khoa) + "' aria-expanded='" + vm + "' title='" + (cv.length ? "Xem " + cv.length + " việc đã giao trong kỳ" : "Chưa có việc giao trong kỳ") + "'>" + E(k.TenGoi) + "</button>" + (k.SoViec ? "<small>" + k.SoViec + " việc</small>" : "") + "</span>" +
                    "<span>" + E(k.DonVi || "") + "</span><span class='so'>" + soG(k.SlKh) + "</span><span class='so'>" + (k.GioMoiDonVi != null ? soG(Math.round(k.GioMoiDonVi * 100000) / 100000) : "—") + "</span>" +
                    "<span class='so'>" + so(k.CongKh) + "h</span><span class='so'>" + so(k.DaGiao) + "h</span><span class='so'>" + so(k.DaThucHien) + "h</span>" +
                    "<span class='gvx-hang__td'>" + thanh(td, td >= 100 ? "is-xanhla" : k.TrangThai === "QH" ? "is-do" : "") + "<small>" + so(td, 0) + "%</small></span>" +
                    "<span class='" + (k.TrangThai === "QH" ? "is-do" : "") + "'>" + ngay(k.Han) + "</span>" +
                    "<span><em class='gvx-chip is-" + s[1] + "'>" + s[0] + "</em></span>" +
                    "<span class='gvx-xl'><button type='button' class='btn btn-light border gvx-xl__nut' data-gvx-xl='" + E(khoa) + "' aria-haspopup='menu' aria-expanded='false'>Xử lý <i class='fas fa-chevron-down' aria-hidden='true'></i></button></span></div>";
                if (vm) h += bangViec(cv, "Chưa có việc giao trong kỳ cho mục này — bấm «Xử lý › Giao việc».");
            });
            h += "<div class='gvx-hang is-tong' role='row'><span><i class='fas fa-sigma' aria-hidden='true'></i></span><span>Tổng (" + rows.length + " công việc)</span><span></span><span></span><span></span>" +
                "<span class='so'><b>" + so(tk) + "h</b></span><span class='so'><b>" + so(tg) + "h</b></span><span class='so'><b>" + so(tt) + "h</b></span>" +
                "<span class='is-xanhla'><b>Đạt " + so(tk ? tt * 100 / tk : 0) + "%</b></span><span></span><span></span><span></span></div></div>";
        } else {
            h += "<p class='gvx-ghichu'><i class='fas fa-info-circle' aria-hidden='true'></i>Dự án chưa có dự trù công việc trong Kế hoạch chi phí — lập kế hoạch để giao việc theo kế hoạch.</p>";
        }
        if (rieng.length) h += "<div class='gvx-rieng'><h4>" + (d.CoKeHoach ? "Việc ngoài kế hoạch" : "Việc đã giao") + " (" + rieng.length + ")</h4>" + bangViec(rieng) + "</div>";
        h += "<div class='gvx-da__nut'>" +
            "<button type='button' class='btn btn-light border' data-gvx-giao='" + E(id) + "'><i class='fas fa-plus' aria-hidden='true'></i>Giao việc</button>" +
            "<button type='button' class='btn btn-light border' data-gvx-pb='" + E(id) + "'><i class='fas fa-user-friends' aria-hidden='true'></i>Phân bổ nhiều NS</button>" +
            "<a class='btn btn-light border' href='/ChiPhiDuAn/IndexNew?duAnId=" + encodeURIComponent(id) + "'><i class='far fa-calendar-alt' aria-hidden='true'></i>" + (d.CoKeHoach ? "Xem kế hoạch" : "Lập kế hoạch") + "</a>" +
            "<button type='button' class='btn btn-light border' data-gvx-xls='" + E(id) + "'><i class='fas fa-file-download' aria-hidden='true'></i>Xuất Excel</button></div>";
        return h + "</div>";
    }
    function bangViec(cv, rong) {
        var ns = locNs();
        if (ns) cv = cv.filter(function (v) { return lc(v.NguoiId) === ns; });
        if (!cv.length) return "<div class='gvx-viec is-rong'>" + E(rong || "Không có việc") + "</div>";
        return "<div class='gvx-viec'>" + cv.map(function (v) {
            var s = TT[v.TrangThaiId] || ["—", "mo"];
            return "<div class='gvx-viec__d" + (v.QuaHan ? " is-qh" : "") + "'><button type='button' class='gvx-lk' data-gvx-xem='" + E(lc(v.Id)) + "' title='Xem / cập nhật việc'>" + E(v.TenCongViec) + "</button>" +
                "<span><i class='far fa-user' aria-hidden='true'></i>" + E(v.NguoiThucHien || "—") + "</span><span class='so'>" + so(v.GioDuKien) + "h</span>" +
                "<span class='" + (v.QuaHan ? "is-do" : "") + "'>" + (v.DuKienDenNgay ? "Hạn " + ngay(v.DuKienDenNgay) : "") + "</span><em class='gvx-chip is-" + (v.QuaHan ? "do" : s[1]) + "'>" + (v.QuaHan ? "Quá hạn" : s[0]) + "</em></div>";
        }).join("") + "</div>";
    }
    function vePhai() {
        var $p = V("phai"); if (!D) { $p.html(dangNap ? "" : ""); return; }
        var kn = D.dau.KhaNang || 0, vuot = 0, ds = D.ns.slice().map(function (n) { n._pt = n.KhaNang ? n.DaGiao * 100 / n.KhaNang : 0; if (n._pt > 100) vuot++; return n; }).sort(function (a, b) { return b._pt - a._pt; });
        var qh = viecLoc().filter(function (v) { return v.QuaHan; }).length, chua = 0, da = locDa();
        D.kh.forEach(function (k) { if (!da || lc(k.DuAnId) === da) chua += Math.max(0, (+k.CongKh || 0) - (+k.DaGiao || 0)); });
        var hien = xemHetNs ? ds : ds.slice(0, 5), ns = locNs();
        var h = "<section class='gvx-hop'><h3><i class='fas fa-user-friends' aria-hidden='true'></i>Khả năng phân bổ nhân sự" +
            (ds.length > 5 ? "<button type='button' class='gvx-lk gvx-hop__them' data-gvx='hetns'>" + (xemHetNs ? "Thu gọn" : "Xem tất cả") + " <i class='fas fa-chevron-" + (xemHetNs ? "up" : "right") + "' aria-hidden='true'></i></button>" : "") + "</h3>" +
            "<p class='gvx-hop__phu'>Giờ đã giao / khả năng " + so(kn, 0) + "h (" + ngay(D.dau.TuNgay) + " – " + ngay(D.dau.DenNgay) + ", T2–T6 × 8h)</p>";
        h += hien.length ? hien.map(function (n) {
            var pt = n._pt, con = (n.KhaNang || 0) - (n.DaGiao || 0), nh = pt > 100 ? ["is-do", "Vượt " + so(-con, 0) + "h"] : pt >= 90 ? ["is-xanh", "Đủ công"] : ["is-xanhla", "Còn " + so(con, 0) + "h"];
            var anh = n.AnhDaiDien ? "<img src='/" + E(String(n.AnhDaiDien).replace(/^\/+/, "")) + "' alt='' loading='lazy' onerror=\"this.replaceWith(document.createTextNode('" + E(String(n.Ten || n.HoTen || "?").trim().charAt(0).toUpperCase()) + "'))\">" : E(String(n.Ten || n.HoTen || "?").trim().charAt(0).toUpperCase());
            return "<button type='button' class='gvx-ng" + (lc(n.NguoiId) === ns ? " is-on" : "") + "' data-gvx-ns='" + E(lc(n.NguoiId)) + "' title='Lọc việc của " + E(n.HoTen) + "'>" +
                "<span class='gvx-ng__av' aria-hidden='true'>" + anh + "</span><span class='gvx-ng__ten'><b>" + E(n.HoTen) + "</b><small>" + E(n.PhongBan || "") + "</small></span>" +
                "<span class='gvx-ng__so'><small>" + so(n.DaGiao, 0) + "/" + so(n.KhaNang, 0) + "h (" + so(pt, 0) + "%)</small>" + thanh(pt, nh[0]) + "</span><em class='gvx-chip " + nh[0] + "'>" + nh[1] + "</em></button>";
        }).join("") : "<p class='gvx-trong is-nho'>Chưa có nhân sự được giao việc trong kỳ</p>";
        h += "</section><section class='gvx-hop'><h3><i class='far fa-bell' aria-hidden='true'></i>Cảnh báo giao việc</h3>" +
            "<button type='button' class='gvx-cb' data-gvx-the='QH'><i class='fas fa-exclamation-circle is-do' aria-hidden='true'></i><span>Công việc quá hạn cần xử lý</span><b class='gvx-chip is-do'>" + String(qh).padStart(2, "0") + "</b></button>" +
            "<div class='gvx-cb'><i class='fas fa-exclamation-circle is-vang' aria-hidden='true'></i><span>Nhân sự vượt khả năng tiếp nhận</span><b class='gvx-chip is-do'>" + String(vuot).padStart(2, "0") + "</b></div>" +
            "<button type='button' class='gvx-cb' data-gvx-the='CHUA' title='Giờ công kế hoạch chưa giao cho ai — lọc các dòng chưa giao'><i class='fas fa-info-circle is-xanh' aria-hidden='true'></i><span>Công kế hoạch chưa phân bổ</span><b class='gvx-chip is-xanh'>" + so(chua, 0) + "h</b></button></section>";
        $p.html(h);
    }

    /* ---------- thao tác ---------- */
    function popupGiao(daId, ten, dmId) {
        // 12/12: popup «Giao việc mới» (sb-giaoviec-moi.js, nạp ở _Layout) — gắn sẵn mục kế hoạch; chưa có thì về popup Thêm công việc QLCV
        if (window.SBGiaoViecMoi && SBGiaoViecMoi.mo) {
            var tu = L("tu").val(), den = L("den").val();
            SBGiaoViecMoi.mo({ duAnId: daId || null, keHoachCvId: dmId || null, nguoiId: locNs() || null, tenCongViec: ten || null, tuNgay: tu || null, denNgay: den || null });   // nạp lại qua sự kiện sb:giaoviec-moi
            return;
        }
        if (typeof showModal !== "function") return;
        showModal("/QuanLyCongViec/ShowInsertPopup?IsRefresh=false" + (daId ? "&DuAnId=" + encodeURIComponent(daId) : "") + (ten ? "&TenCongViec=" + encodeURIComponent(ten) : ""), "full");
    }
    function phanBo(daId) {
        (window.SBPhanBo ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-phanbo.js?v=1313av", dataType: "script", cache: true }))
            .then(function () { window.SBPhanBo.mo({ duAnId: daId }); }, function () { alert("Không tải được chức năng phân bổ nhân sự."); });
    }
    function xuat(daId) {
        var d = D.da.filter(function (x) { return lc(x.Id) === daId; })[0]; if (!d) return;
        var q = function (t) { t = t == null ? "" : String(t); return /[",;\n]/.test(t) ? '"' + t.replace(/"/g, '""') + '"' : t; };
        var r = [["Dự án", d.MaDuAn + " — " + d.TenDuAn], [], ["STT", "Công việc (theo kế hoạch)", "ĐVT", "SL KH", "Đơn giá (h)", "Công KH (h)", "Đã giao (h)", "Đã thực hiện (h)", "Tiến độ %", "Hạn hoàn thành", "Trạng thái", "Số việc"]];
        dongLoc(d.Id).forEach(function (k, i) { r.push([i + 1, k.TenGoi, k.DonVi, k.SlKh, k.GioMoiDonVi, k.CongKh, k.DaGiao, k.DaThucHien, k.TienDo, ngay(k.Han), (TTKH[k.TrangThai] || [""])[0], k.SoViec]); });
        var vv = viecCua(d.Id); if (vv.length) { r.push([]); r.push(["Việc đã giao trong kỳ", "Mục kế hoạch", "Người thực hiện", "Giờ dự kiến", "Hạn", "Trạng thái"]);
            vv.forEach(function (v) { var k = D.kh.filter(function (x) { return lc(x.DuAnId) === daId && lc(x.DmCongViecId) === lc(v.DmCongViecId); })[0]; r.push([v.TenCongViec, k ? k.TenGoi : "(ngoài kế hoạch)", v.NguoiThucHien, v.GioDuKien, ngay(v.DuKienDenNgay), v.QuaHan ? "Quá hạn" : (TT[v.TrangThaiId] || [""])[0]]); }); }
        var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob(["﻿" + r.map(function (x) { return x.map(q).join(","); }).join("\r\n")], { type: "text/csv;charset=utf-8" }));
        a.download = "giao-viec-" + (d.MaDuAn || "du-an").replace(/[^\w.-]+/g, "_") + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }
    function dongMenu() { $(".gvx-menu").remove(); $r.find("[data-gvx-xl][aria-expanded='true']").attr("aria-expanded", "false"); }
    function moMenu(btn) {
        var khoa = btn.getAttribute("data-gvx-xl"), p = khoa.split("|"), k = D.kh.filter(function (x) { return lc(x.DuAnId) === p[0] && lc(x.DmCongViecId) === p[1]; })[0]; if (!k) return;
        dongMenu(); btn.setAttribute("aria-expanded", "true");
        var $m = $("<div class='gvx-menu' role='menu'><div class='gvx-menu__dau'><b>" + E(k.TenGoi) + "</b><button type='button' class='gvx-menu__x' data-gvx='dongmenu' aria-label='Đóng'>✕</button></div>" +
            "<button type='button' role='menuitem' data-gvx-m='giao'><i class='fas fa-user-plus' aria-hidden='true'></i>Giao việc theo mục này</button>" +
            "<button type='button' role='menuitem' data-gvx-m='pb'><i class='fas fa-user-friends' aria-hidden='true'></i>Phân bổ nhiều NS</button>" +
            "<button type='button' role='menuitem' data-gvx-m='viec'><i class='fas fa-list-ul' aria-hidden='true'></i>" + (moDong[khoa] ? "Ẩn việc đã giao" : "Xem việc đã giao") + "</button>" +
            "<a role='menuitem' href='/ChiPhiDuAn/IndexNew?duAnId=" + encodeURIComponent(p[0]) + "'><i class='far fa-calendar-alt' aria-hidden='true'></i>Xem kế hoạch</a></div>").data("khoa", khoa).data("k", k);
        $("body").append($m);
        var b = btn.getBoundingClientRect(), w = $m.outerWidth(), top = b.bottom + 4, hh = $m.outerHeight();
        if (top + hh > window.innerHeight - 8) top = Math.max(8, b.top - hh - 4);
        $m.css({ top: top, left: Math.max(8, Math.min(window.innerWidth - w - 8, b.right - w)) });
        $m.find("button[role='menuitem']").first().trigger("focus");
    }

    $r.on("change", "[data-gvx-loc='tu'], [data-gvx-loc='den']", function () { nap(); })
        .on("change", "[data-gvx-loc='duan'], [data-gvx-loc='ns'], [data-gvx-loc='tt']", function () { if (this.getAttribute("data-gvx-loc") === "tt") the = ""; var da = locDa(); if (da) mo[da] = 1; ve(); })
        .on("input", "[data-gvx-loc='tim']", function () { clearTimeout(this._t); this._t = setTimeout(ve, 200); })
        .on("click", "[data-gvx='nap']", nap)
        .on("click", "[data-gvx='moi']", function () { popupGiao(locDa() || "", ""); })
        .on("click", "[data-gvx='hetns']", function () { xemHetNs = !xemHetNs; vePhai(); })
        .on("click", "[data-gvx-the]", function () {
            var k = this.getAttribute("data-gvx-the"); if (!k) return;
            if (k === "CHO") { location.href = "/XuLyCongViec/Index?ds=toigiao"; return; }
            the = the === k ? "" : k; L("tt").val(the); ve();
        })
        .on("click keydown", "[data-gvx-mo]", function (e) { if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; if ($(e.target).closest("a, .sbqr-nho, [data-gvx-qr] *").length) return; e.preventDefault(); var id = this.getAttribute("data-gvx-mo"); if (mo[id]) delete mo[id]; else mo[id] = 1; veDs(); })
        .on("click", "[data-gvx-dong]", function () { var k = this.getAttribute("data-gvx-dong"); if (moDong[k]) delete moDong[k]; else moDong[k] = 1; veDs(); })
        .on("click", "[data-gvx-xem]", function () { if (typeof showModal === "function") showModal("/QuanLyCongViec/ShowViewPopup?id=" + this.getAttribute("data-gvx-xem"), "full"); })
        .on("click", "[data-gvx-giao]", function () { popupGiao(this.getAttribute("data-gvx-giao"), ""); })
        .on("click", "[data-gvx-pb]", function () { phanBo(this.getAttribute("data-gvx-pb")); })
        .on("click", "[data-gvx-xls]", function () { xuat(this.getAttribute("data-gvx-xls")); })
        .on("click", "[data-gvx-ns]", function () { var id = this.getAttribute("data-gvx-ns"); L("ns").val(locNs() === id ? "" : id); ve(); })
        .on("click", "[data-gvx-xl]", function (e) { e.stopPropagation(); if (this.getAttribute("aria-expanded") === "true") { dongMenu(); return; } moMenu(this); });
    $(document).on("click.gvx", ".gvx-menu [data-gvx-m]", function () {
        var $m = $(this).closest(".gvx-menu"), k = $m.data("k"), khoa = $m.data("khoa"), m = this.getAttribute("data-gvx-m"); dongMenu();
        if (m === "giao") popupGiao(k.DuAnId, k.TenGoi, k.DmCongViecId);
        else if (m === "pb") phanBo(k.DuAnId);
        else if (m === "viec") { if (moDong[khoa]) delete moDong[khoa]; else moDong[khoa] = 1; veDs(); }
    }).on("click.gvx", ".gvx-menu [data-gvx='dongmenu']", dongMenu)
        .on("click.gvx", function (e) { if (!$(e.target).closest(".gvx-menu, [data-gvx-xl]").length) dongMenu(); })
        .on("keydown.gvx", function (e) { if (e.key === "Escape" && $(".gvx-menu").length) { e.stopPropagation(); dongMenu(); } })
        .on("sb:qlcvDaLuu.gvx", function () { nap(); });
    $(window).on("scroll.gvx resize.gvx", dongMenu);
    window.addEventListener("sb:giaoviec-moi", function () { nap(); });   // popup Giao việc mới lưu xong
    // popup giao việc / phân bổ đóng (không phát sự kiện) → nạp lại khi quay về trang
    var lanCuoi = Date.now(); $(window).on("focus.gvx", function () { if (Date.now() - lanCuoi > 15000) { lanCuoi = Date.now(); nap(); } });
    $(document).on("hidden.bs.modal.gvx", function () { nap(); });
    nap();
})(jQuery);
