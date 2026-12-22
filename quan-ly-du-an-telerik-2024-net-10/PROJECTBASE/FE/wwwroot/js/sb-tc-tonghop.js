/* 12/12/2026 — «Quản lý Tài chính › 05. Báo cáo – Thống kê» («Mô tả smartbee»: Tổng hợp, đối chiếu và quyết toán tài chính).
   Một màn 4 tab, chỉ đọc, theo NĂM:
     · Tổng hợp      — thu / chi theo nguồn / lợi nhuận từng tháng (dh-tonghop › Thang);
     · Đối chiếu     — kế hoạch Thu · Chi · LN năm (Kế hoạch & quy chế của Tổng quan) ↔ thực hiện luỹ kế theo tháng; doanh thu ↔ thực thu (phải thu);
     · Quyết toán DA — từng dự án: giá trị HĐ, doanh thu / thực thu / chi phí / lợi nhuận luỹ kế, phải thu, tình trạng đủ điều kiện quyết toán;
     · Báo cáo khác  — lối vào báo cáo sẵn có (tự ẩn khi không có quyền — sbAnKhongQuyen).
   Nguồn DÙNG CHUNG: dh-tonghop (sp_DUAN_DieuHanhTaiChinh) + tctq-doc (sp_TC_TongQuan). Quyền BE như Tổng quan. */
(function (w, $) {
    "use strict";
    var BE = "/ChiPhiDuAn/LaiLoApi/";
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function trieu(v) { return Math.round(so(v) / 1e6).toLocaleString("vi-VN"); }
    function ty(v) { return (so(v) / 1e9).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }); }
    function pt(v) { return so(v).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%"; }
    function bdau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function api(ten, body) {
        return $.ajax({ url: BE + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ.").promise(); });
    }
    var TAB = [["tonghop", "Tổng hợp", "fa-table"], ["doichieu", "Đối chiếu", "fa-balance-scale"], ["quyettoan", "Quyết toán dự án", "fa-file-signature"], ["khac", "Báo cáo khác", "fa-th-large"]];
    var NGUON = [["NhanCong", "Nhân công"], ["CTV", "Cộng tác viên"], ["DeNghiTT", "Đề nghị TT"], ["CongTacPhi", "Công tác phí"], ["PhieuChi", "Phiếu chi"], ["DinhKy", "Định kỳ"]];
    var nay = new Date();
    var S = { $r: null, nam: nay.getFullYear(), tab: "tonghop", seq: 0, d: null, c: null, qtLoc: "XONG", qtTim: "" };

    function khung() {
        var nam = [];
        for (var y = nay.getFullYear() + 1; y >= 2024; y--) nam.push("<option value='" + y + "'" + (y === S.nam ? " selected" : "") + ">" + y + "</option>");
        S.$r.html("<div class='tcq tth'>" +
            "<div class='tcq-dau'><div class='tcq-ten'><span class='tcq-ico'><i class='fas fa-chart-bar'></i></span><div><b>Tổng hợp – Đối chiếu – Quyết toán</b>" +
            "<small>Tổng hợp thu chi, đối chiếu kế hoạch và quyết toán tài chính dự án theo năm</small></div></div>" +
            "<div class='tcq-phai'><button type='button' class='tcq-nut' data-tth='xuat'><i class='fas fa-file-export'></i> Xuất tab đang xem</button></div></div>" +
            "<div class='tcq-loc'><div class='lc-switch' role='tablist' aria-label='Nội dung'>" +
            TAB.map(function (t) { return "<button type='button' role='tab' data-tth-tab='" + t[0] + "' class='" + (S.tab === t[0] ? "active" : "") + "'><i class='fas " + t[2] + " mr-1'></i>" + t[1] + "</button>"; }).join("") +
            "</div><label class='tcq-nhan'>Năm:<select class='tcq-o' data-tth-nam>" + nam.join("") + "</select></label></div>" +
            "<div class='tcq-than'><div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu…</div></div></div>");
    }
    function tai() {
        var my = ++S.seq, y = S.nam;
        if (S.tab === "khac") { ve(); return; }
        S.$r.find(".tcq-than").html("<div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu năm " + y + "…</div>");
        $.when(api("dh-tonghop", { TuNgay: y + "-01-01", DenNgay: y + "-12-31" }), api("tctq-doc", { Nam: y, Ky: "NAM", Thang: 0 }))
            .done(function (d, c) { if (my !== S.seq) return; S.d = d || {}; S.c = c || {}; S.daNam = y; ve(); })
            .fail(function (m) {
                if (my !== S.seq) return;
                S.$r.find(".tcq-than").html("<div class='tcq-cho is-loi'><i class='fas fa-exclamation-triangle'></i> " + E(/quyền/i.test(m || "") ? "Bạn chưa có quyền xem số liệu tài chính công ty (cần quyền Xem Bảng lương). Tab «Báo cáo khác» vẫn dùng được." : m) + "</div>");
            });
    }
    function thang() {
        var dp = so((S.c || {}).DuPhongThue) / 100, r = [];
        for (var m = 1; m <= 12; m++) {
            var x = ((S.d || {}).Thang || []).filter(function (t) { return so(t.Thang) === m; })[0] || {};
            var dt = so(x.NghiemThu) > 0 ? so(x.NghiemThu) : so(x.ThucThu), o = { m: m, nt: so(x.NghiemThu), tt: so(x.ThucThu), dt: dt, chi: so(x.ChiPhi), dp: dt * dp };
            NGUON.forEach(function (n) { o[n[0]] = so(x[n[0]]); });
            o.ln = o.dt - o.chi - o.dp; r.push(o);
        }
        return r;
    }
    function ve() {
        var $t = S.$r.find(".tcq-than");
        if (S.tab === "khac") { $t.html(veKhac()); if (w.sbAnKhongQuyen && w.sbAnKhongQuyen.quet) w.sbAnKhongQuyen.quet(); return; }
        if (!S.d || S.daNam !== S.nam) { tai(); return; }
        $t.html(S.tab === "doichieu" ? veDoiChieu() : S.tab === "quyettoan" ? veQuyetToan() : veTongHop());
    }
    function veTongHop() {
        var r = thang(), t = { nt: 0, tt: 0, dt: 0, chi: 0, dp: 0, ln: 0 };
        NGUON.forEach(function (n) { t[n[0]] = 0; });
        var dong = r.map(function (x) {
            Object.keys(t).forEach(function (k) { t[k] += x[k]; });
            return "<tr><td>T" + x.m + "</td><td>" + trieu(x.nt) + "</td><td>" + trieu(x.tt) + "</td>" + NGUON.map(function (n) { return "<td>" + trieu(x[n[0]]) + "</td>"; }).join("") +
                "<td><b>" + trieu(x.chi) + "</b></td><td>" + trieu(x.dp) + "</td><td class='" + (x.ln < 0 ? "is-am" : "") + "'><b>" + trieu(x.ln) + "</b></td></tr>";
        }).join("");
        var chan = "<tr><td>Cả năm</td><td>" + trieu(t.nt) + "</td><td>" + trieu(t.tt) + "</td>" + NGUON.map(function (n) { return "<td>" + trieu(t[n[0]]) + "</td>"; }).join("") +
            "<td>" + trieu(t.chi) + "</td><td>" + trieu(t.dp) + "</td><td>" + trieu(t.ln) + "</td></tr>";
        return "<div class='tcq-kpi'>" + theNho("fa-file-invoice-dollar", "is-thu", "Doanh thu (nghiệm thu)", ty(t.nt) + " tỷ") + theNho("fa-coins", "is-tl", "Thực thu", ty(t.tt) + " tỷ") +
            theNho("fa-hand-holding-usd", "is-chi", "Tổng chi", ty(t.chi) + " tỷ") + theNho("fa-chart-line", "is-ln", "Lợi nhuận", ty(t.ln) + " tỷ") + "</div>" +
            khoi("fa-table", "Tổng hợp thu – chi theo tháng", "(triệu đồng · năm " + S.nam + ")",
                "<div class='tcq-bang-cuon'><table class='tcq-bang is-trai tln-bang tth-rong'><thead><tr><th>Tháng</th><th>Nghiệm thu</th><th>Thực thu</th>" + NGUON.map(function (n) { return "<th>" + n[1] + "</th>"; }).join("") +
                "<th>Tổng chi</th><th>Dự phòng thuế</th><th>Lợi nhuận</th></tr></thead><tbody>" + dong + "</tbody><tfoot>" + chan + "</tfoot></table></div>" +
                "<p class='tcq-chu'>Lợi nhuận tháng = doanh thu (nghiệm thu; tháng chưa nghiệm thu lấy thực thu) − tổng chi − dự phòng thuế. Chi tiết từng khoản: Tài chính › Điều hành, Đối chiếu chi phí.</p>");
    }
    function theNho(ico, lop, ten, gt) {
        return "<div class='tcq-the " + lop + "'><span class='tcq-the-ico'><i class='fas " + ico + "'></i></span><div class='tcq-the-so'><small>" + ten + "</small><b>" + gt + "</b></div></div>";
    }
    function khoi(ico, ten, phu, than) {
        return "<section class='tcq-khoi'><header><b><i class='fas " + ico + "'></i>" + ten + (phu ? " <em>" + phu + "</em>" : "") + "</b></header>" + than + "</section>";
    }
    function veDoiChieu() {
        var r = thang(), kh = ((S.c || {}).CauHinh || {}).KeHoach || {}, khT = so(kh.Thu), khC = so(kh.Chi), khL = so(kh.LN);
        var lk = { dt: 0, chi: 0, ln: 0 }, thangNay = S.nam < nay.getFullYear() ? 12 : S.nam > nay.getFullYear() ? 0 : nay.getMonth() + 1;
        var dong = r.map(function (x) {
            lk.dt += x.dt; lk.chi += x.chi; lk.ln += x.ln;
            var kt = khT * x.m / 12, kc = khC * x.m / 12, kl = khL * x.m / 12, tuongLai = x.m > thangNay;
            return "<tr class='" + (tuongLai ? "is-rong" : "") + "'><td>T" + x.m + "</td><td>" + trieu(kt) + "</td><td>" + (tuongLai ? "—" : trieu(lk.dt)) + "</td><td>" + (tuongLai || !kt ? "—" : ss(lk.dt, kt, true)) + "</td>" +
                "<td>" + trieu(kc) + "</td><td>" + (tuongLai ? "—" : trieu(lk.chi)) + "</td><td>" + (tuongLai || !kc ? "—" : ss(lk.chi, kc, false)) + "</td>" +
                "<td>" + trieu(kl) + "</td><td>" + (tuongLai ? "—" : trieu(lk.ln)) + "</td><td>" + (tuongLai || !kl ? "—" : ss(lk.ln, kl, true)) + "</td></tr>";
        }).join("");
        var Tg = (S.d || {}).Tong || {}, dtN = r.reduce(function (a, x) { return a + x.dt; }, 0), ttN = r.reduce(function (a, x) { return a + x.tt; }, 0);
        var chuaKh = !khT && !khC && !khL;
        return "<div class='tcq-kpi'>" + theNho("fa-bullseye", "is-thu", "Kế hoạch thu năm", ty(khT) + " tỷ") + theNho("fa-file-invoice-dollar", "is-tl", "Doanh thu ↔ thực thu", ty(dtN) + " / " + ty(ttN) + " tỷ") +
            theNho("fa-exclamation-circle", "is-chi", "Còn phải thu", ty(Tg.PhaiThu) + " tỷ") + theNho("fa-clock", "is-ln", "Chi chờ duyệt", ty(Tg.ChoDuyet) + " tỷ · " + so(Tg.SoPhieuChoDuyet).toLocaleString("vi-VN") + " phiếu") + "</div>" +
            (chuaKh ? "<div class='tcq-chu is-canh'>Năm " + S.nam + " chưa đặt kế hoạch Thu · Chi · Lợi nhuận — đặt ở Tài chính › Tổng quan › «Kế hoạch &amp; quy chế».</div>" : "") +
            khoi("fa-balance-scale", "Đối chiếu kế hoạch ↔ thực hiện luỹ kế", "(triệu đồng · kế hoạch chia đều 12 tháng)",
                "<div class='tcq-bang-cuon'><table class='tcq-bang is-trai tln-bang tth-rong'><thead><tr><th rowspan='2'>Đến tháng</th><th colspan='3' class='tth-nhom'>Doanh thu</th><th colspan='3' class='tth-nhom'>Chi phí</th><th colspan='3' class='tth-nhom'>Lợi nhuận</th></tr>" +
                "<tr><th>Kế hoạch</th><th>Thực hiện</th><th>Đạt</th><th>Kế hoạch</th><th>Thực hiện</th><th>Đạt</th><th>Kế hoạch</th><th>Thực hiện</th><th>Đạt</th></tr></thead><tbody>" + dong + "</tbody></table></div>" +
                "<p class='tcq-chu'>Chi phí: dưới 100% là tốt. Đối chiếu từng khoản chi theo dự án × nguồn: Tài chính › Đối chiếu chi phí.</p>");
    }
    function ss(thuc, kh, tang) {
        var p = thuc * 100 / kh, tot = tang ? p >= 100 : p <= 100;
        return "<span class='tcq-ss " + (tot ? "is-tot" : "is-xau") + "'>" + pt(p) + "</span>";
    }
    function dsQuyetToan() {
        var homNay = nay.toISOString().slice(0, 10), q = bdau(S.qtTim), cn = {};
        ((S.d || {}).CongNo || []).forEach(function (c) { if (c.Nhom === "PHAITHU") { var k = String(c.DuAnId).toLowerCase(); cn[k] = (cn[k] || 0) + so(c.SoTien); } });   // đợt thu đến hạn chưa thu (sheet Công nợ)
        return ((S.d || {}).DuAn || []).map(function (x) {
            var ketThuc = x.ThoiGianKetThuc && String(x.ThoiGianKetThuc).slice(0, 10) <= homNay, xong = so(x.TienDo) >= 100 || ketThuc;
            var dt = so(x.DoanhThuLK), chi = so(x.ChiPhiLK), ln = so(x.LoiNhuanLK), hd = so(x.GiaTriHD), thu = so(x.ThucThuLK);
            var phaiThu = Math.max(so(x.PhaiThu), cn[String(x.DuAnId).toLowerCase()] || 0, hd > 0 ? hd - thu : 0);
            var tt = !xong ? ["Đang thực hiện", "is-nhap"]
                : phaiThu > 1000 ? ["Còn phải thu", "is-trinh"]
                : so(x.ChoDuyet) > 0 ? ["Còn phiếu chờ duyệt", "is-trinh"]
                : !dt && !hd ? ["Chưa có hợp đồng / doanh thu", "is-trinh"]
                : ["Đủ điều kiện quyết toán", "is-chot"];
            return { x: x, xong: xong, dt: dt, chi: chi, ln: ln, phaiThu: phaiThu, tt: tt, du: tt[1] === "is-chot" };
        }).filter(function (o) {
            if (S.qtLoc === "XONG" && !o.xong) return false;
            if (S.qtLoc === "DU" && !o.du) return false;
            if (S.qtLoc === "DANG" && o.xong) return false;
            return !q || bdau((o.x.MaDuAn || "") + " " + (o.x.TenDuAn || "") + " " + (o.x.SoHopDong || "")).indexOf(q) >= 0;
        }).sort(function (a, b) { return Number(b.du) - Number(a.du) || b.dt - a.dt; });
    }
    function veQuyetToan() {
        var ds = dsQuyetToan(), t = { hd: 0, dt: 0, tt: 0, chi: 0, ln: 0, pt: 0 };
        var dong = ds.map(function (o) {
            var x = o.x; t.hd += so(x.GiaTriHD); t.dt += o.dt; t.tt += so(x.ThucThuLK); t.chi += o.chi; t.ln += o.ln; t.pt += o.phaiThu;
            return "<tr><td><b>" + E(x.MaDuAn || "") + "</b><small class='tln-ai'>" + E(x.TenDuAn || "") + "</small></td><td>" + trieu(x.GiaTriHD) + "</td><td>" + trieu(o.dt) + "</td><td>" + trieu(x.ThucThuLK) + "</td>" +
                "<td>" + trieu(o.chi) + "</td><td class='" + (o.ln < 0 ? "is-am" : "") + "'>" + trieu(o.ln) + "</td><td>" + (o.dt ? pt(o.ln * 100 / o.dt) : "—") + "</td><td>" + (o.phaiThu ? trieu(o.phaiThu) : "—") + "</td>" +
                "<td><span class='tcq-nhanTT " + o.tt[1] + "'>" + o.tt[0] + "</span></td>" +
                "<td><a class='tcq-nut tln-nho' href='/ChiPhiDuAn/IndexNew?duAnId=" + encodeURIComponent(x.DuAnId) + "' title='Chi phí dự án'><i class='fas fa-external-link-alt'></i></a></td></tr>";
        }).join("") || "<tr><td colspan='10' class='tcq-rong'>Không có dữ liệu</td></tr>";
        var loc = [["XONG", "Đã kết thúc"], ["DU", "Đủ điều kiện quyết toán"], ["DANG", "Đang thực hiện"], ["", "Tất cả"]];
        return "<div class='tcq-loc tth-loc'><div class='lc-switch' role='tablist' aria-label='Lọc dự án'>" + loc.map(function (l) { return "<button type='button' data-tth-qt='" + l[0] + "' class='" + (S.qtLoc === l[0] ? "active" : "") + "'>" + l[1] + "</button>"; }).join("") +
            "</div><input type='search' class='tcq-o tth-tim' data-tth-tim placeholder='Tìm mã, tên dự án, số hợp đồng…' value='" + E(S.qtTim) + "' /></div>" +
            khoi("fa-file-signature", "Quyết toán tài chính dự án", "(triệu đồng · luỹ kế từ đầu dự án đến hết năm " + S.nam + " · " + ds.length + " dự án)",
                "<div class='tcq-bang-cuon'><table class='tcq-bang is-trai tln-bang tth-rong'><thead><tr><th>Dự án</th><th>Giá trị HĐ</th><th>Doanh thu</th><th>Thực thu</th><th>Chi phí</th><th>Lợi nhuận</th><th>Biên LN</th><th>Phải thu</th><th>Tình trạng</th><th></th></tr></thead>" +
                "<tbody>" + dong + "</tbody><tfoot><tr><td>Tổng cộng</td><td>" + trieu(t.hd) + "</td><td>" + trieu(t.dt) + "</td><td>" + trieu(t.tt) + "</td><td>" + trieu(t.chi) + "</td><td>" + trieu(t.ln) + "</td><td>" + (t.dt ? pt(t.ln * 100 / t.dt) : "—") + "</td><td>" + trieu(t.pt) + "</td><td></td><td></td></tr></tfoot></table></div>" +
                "<p class='tcq-chu'>Đủ điều kiện quyết toán = dự án đã kết thúc (tiến độ 100% hoặc quá ngày kết thúc), đã thu đủ giá trị hợp đồng và các đợt thu, không còn phiếu chờ duyệt, có hợp đồng hoặc doanh thu. Phải thu = lớn nhất của: công nợ phải thu, đợt thu đến hạn chưa thu, giá trị HĐ − thực thu. Lợi nhuận luỹ kế chưa trừ dự phòng thuế.</p>");
    }
    function veKhac() {
        var lk = [
            ["/ThongKeQuanLyChi/Index", "fa-chart-pie", "Thống kê phiếu chi", "Theo nguồn chi · phiếu chi"],
            ["/KeToan/TongQuanTaiChinh", "fa-chart-line", "Tổng quan tài chính (kế toán)", "Thu – chi theo tháng, cơ cấu tài khoản"],
            ["/KeToan/BaoCaoTaiChinh", "fa-file-alt", "Báo cáo tài chính (kế toán)", "B01 · B02 · lưu chuyển tiền tệ theo sổ kế toán"],
            ["/QuanLyDuAn/DashboardTaiChinh", "fa-project-diagram", "Lãi lỗ – Phân phối dự án", "Lãi lỗ từng dự án, chi thưởng"],
            ["/ChiPhiDuAn/LoiNhuanPhanPhoi", "fa-chart-pie", "Lợi nhuận – Phân phối", "Phương án phân phối theo kỳ, chia phòng ban"],
            ["/QuanLyChi/Index?xem=doichieu", "fa-balance-scale", "Đối chiếu chi phí", "Chi phí thực tế theo dự án × nguồn"],
            ["/DashBoardTaiChinh/Index?sheet=congno#dieu-hanh", "fa-file-invoice", "Công nợ", "Phải thu · phải trả · tuổi nợ"],
            ["/ThongKeLoiNhuanBanHang/Index", "fa-shopping-cart", "Bảng tổng hợp lợi nhuận", "Lợi nhuận bán hàng"],
            ["/ChiPhiDuAn/KeHoachTaiChinh", "fa-calculator", "Kế hoạch chi phí năm", "Kế hoạch chung · NS01 · NS02 · phòng ban"]];
        return "<div class='tth-lk'>" + lk.map(function (x) {
            return "<a class='tth-o' href='" + x[0] + "'><span class='tcq-ico'><i class='fas " + x[1] + "'></i></span><span><b>" + x[2] + "</b><small>" + x[3] + "</small></span></a>";
        }).join("") + "</div>";
    }
    function xuat() {
        var $b = S.$r.find(".tcq-than table").first(); if (!$b.length) return;
        var r = [];
        $b.find("tr").each(function () { var a = []; $(this).children().each(function () { a.push($(this).text().replace(/\s+/g, " ").trim()); for (var k = 1; k < (+this.getAttribute("colspan") || 1); k++) a.push(""); }); r.push(a); });
        var ten = (TAB.filter(function (t) { return t[0] === S.tab; })[0] || ["", ""])[1];
        var csv = "﻿" + [["Tổng hợp – Đối chiếu – Quyết toán · " + ten + " · năm " + S.nam + " (triệu đồng)"]].concat(r).map(function (x) { return x.map(function (v) { v = String(v == null ? "" : v); return /[",;\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; }).join(","); }).join("\r\n");
        var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" }));
        a.download = "TaiChinh_" + S.tab + "_" + S.nam + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }
    function mount(sel, o) {
        S.$r = $(sel); if (!S.$r.length) return;
        if (o && +o.nam > 2000) S.nam = +o.nam;
        if (o && TAB.some(function (t) { return t[0] === o.tab; })) S.tab = o.tab;
        khung(); tai();
        S.$r.on("change", "[data-tth-nam]", function () { S.nam = +this.value; tai(); })
            .on("click", "[data-tth-tab]", function () { S.tab = this.getAttribute("data-tth-tab"); $(this).addClass("active").siblings().removeClass("active"); S.$r.find("[data-tth=xuat]").prop("hidden", S.tab === "khac"); ve(); })
            .on("click", "[data-tth-qt]", function () { S.qtLoc = this.getAttribute("data-tth-qt"); ve(); })
            .on("input", "[data-tth-tim]", function () { var v = this.value, pos = this.selectionStart; S.qtTim = v; clearTimeout(S.tTim); S.tTim = setTimeout(function () { ve(); var i = S.$r.find("[data-tth-tim]")[0]; if (i) { i.focus(); try { i.setSelectionRange(pos, pos); } catch (e) { } } }, 250); })
            .on("click", "[data-tth=xuat]", xuat);
    }
    w.SBTcTongHop = { mount: mount };
})(window, window.jQuery);
