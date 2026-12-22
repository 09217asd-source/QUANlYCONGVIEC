/* 13/12/2026 — «Quản lý Tài chính › 03. Thu – Chi › Chi» Chi-A: tab Tổng quan chi · Chi phí thực tế (+ Chi-B «Kế hoạch chi») trong /QuanLyChi/Index
   (DOCUMENTS/TaiChinh/DeXuat_ThuChi_PhanChi_4Hinh_13-12.md). CHỈ ĐỌC — một nguồn số:
     · biến phí thực tế = fn_DUAN_ChiPhiThucTe · định phí thực tế = lương đã phân bổ (DUAN_PHANBO_CHIPHINHANSU)
     · kế hoạch biến phí = kế hoạch chi phí dự án bản mới nhất (toàn kỳ) · kế hoạch định phí = Kế hoạch tài chính năm
       (/ChiPhiDuAn/LaiLoApi/tckh-doc, tính bằng SBTcKeHoach.tinh — cùng công thức màn Kế hoạch tài chính; không có quyền thì ẩn)
     · thu (Tổng quan Thu – Chi) = /QuanLyThu/TongQuanThuApi/tong (không có quyền Quản lý thu thì ẩn)
   Cầu nối POST /QuanLyChi/TongQuanChiApi/{tong|ds} (quyền Xem «Quản lý chi»). Dùng chung khung .tct của sb-tc-thu.css. */
(function (w, $) {
    "use strict";
    if (!$ || w.SBTcChi) return;
    var API = "/QuanLyChi/TongQuanChiApi/";
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function tr(v) { return (so(v) / 1e6).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }); }
    function pt(a, b) { return b ? (so(a) * 100 / so(b)).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%" : "–"; }
    function ngay(s) { if (!s) return "–"; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : s; }
    function bo(s) { return (w.sbBoDau ? w.sbBoDau(String(s || "")) : String(s || "")).toLowerCase(); }
    function tong(ds, f) { return ds.reduce(function (a, x) { return a + so(f(x)); }, 0); }
    function goi(url, body, kieu) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) {
                if (kieu === "ll") return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "").promise();
                return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
            }, function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ.").promise(); });
    }
    function api(lenh, body) { return goi(API + lenh, body); }

    var S = { nam: new Date().getFullYear(), d: null, dp: null, thu: null, hen: null, pane: {}, seq: 0, moTab: function () { } };
    /* định phí kế hoạch theo tháng từ Kế hoạch tài chính năm (null = không có quyền / chưa có module) */
    function napDinhPhi() {
        var k = w.SBTcKeHoach && w.SBTcKeHoach.tinh;
        if (!k) return $.Deferred().resolve(null).promise();
        return goi("/ChiPhiDuAn/LaiLoApi/tckh-doc", { Nam: S.nam, Lenh: "DOC" }, "ll").then(function (d) {
            var ch = d.CauHinh || {}, T = [];
            for (var m = 1; m <= 12; m++) {
                var a = 0; (d.NS || []).forEach(function (r) { a += k.dongThang(ch, r, m); });
                (d.VH || []).forEach(function (v) { a += so((v.T || [])[m - 1]); });
                T.push(a);
            }
            return { T: T, TrangThai: d.TrangThai || "", DaLap: !!d.DaLap };
        }, function () { return $.Deferred().resolve(null).promise(); });
    }
    function napThu() {
        return goi("/QuanLyThu/TongQuanThuApi/tong", { Nam: S.nam }).then(function (d) { return d && d.Thang ? d.Thang : null; }, function () { return $.Deferred().resolve(null).promise(); });
    }
    function nap(ep) {
        if (S.d && !ep) return $.Deferred().resolve(S.d).promise();
        var n = ++S.seq;
        return $.when(api("tong", { Nam: S.nam }), napDinhPhi(), napThu()).then(function (d, dp, thu) {
            if (n !== S.seq) return $.Deferred().reject("").promise();
            d = d || {}; d.DuAn = d.DuAn || []; d.Thang = d.Thang || []; d.NhomChi = d.NhomChi || []; d.Viec = d.Viec || {};
            S.d = d; S.dp = dp; S.thu = thu; return d;
        });
    }
    function lamMoi() { S.d = null; Object.keys(S.pane).forEach(function (k) { S.pane[k].da = false; S.pane[k].dsCache = null; }); Object.keys(S.pane).forEach(function (k) { if (S.pane[k].$o.is(":visible")) S.pane[k].tai(); }); }
    function chonNam() {
        var y = new Date().getFullYear(), h = "";
        for (var i = y + 1; i >= y - 3; i--) h += '<option value="' + i + '"' + (i === S.nam ? " selected" : "") + ">" + i + "</option>";
        return '<label class="tct-nhan">Năm <select class="tct-o" data-tcc-nam aria-label="Năm">' + h + "</select></label>";
    }
    function dau(ic, ten, phu, them) {
        return '<div class="tct-dau"><div class="tct-ten"><span class="tct-ico"><i class="fas ' + ic + '" aria-hidden="true"></i></span><div><b>' + E(ten) + " năm " + S.nam + "</b><small>" + E(phu) + "</small></div></div>" +
            '<div class="tct-nuts">' + chonNam() + '<button type="button" class="tct-nut" data-tcc-lammoi><i class="fas fa-sync-alt" aria-hidden="true"></i>Làm mới</button>' +
            '<button type="button" class="tct-nut" data-tcc-excel><i class="fas fa-file-excel" aria-hidden="true"></i>Xuất Excel</button>' + (them || "") + "</div></div>";
    }
    function the(ic, ten, gt, phu, lop) {
        return '<div class="tct-the ' + (lop || "") + '"><span class="tct-the-ico"><i class="fas ' + ic + '" aria-hidden="true"></i></span><div style="min-width:0"><small>' + E(ten) + "</small><b>" + gt + "</b>" + (phu ? '<i class="phu">' + phu + "</i>" : "") + "</div></div>";
    }
    function xuatExcel($o, ten) {
        var $b = $o.find("[data-bang] table.tct-bang").first(); if (!$b.length) $b = $o.find("table.tct-bang").first(); if (!$b.length) return;
        var $c = $b.clone(); $c.find("input").each(function () { $(this).replaceWith(document.createTextNode(this.value || "")); });   // ô sửa tại chỗ → chữ
        var html = '<html><head><meta charset="utf-8"></head><body>' + $c[0].outerHTML + "</body></html>";
        var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob(["﻿" + html], { type: "application/vnd.ms-excel" }));
        a.download = ten + "_" + S.nam + ".xls"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }
    var MAU = ["#2563eb", "#60a5fa", "#2dd4bf", "#16a34a", "#f59e0b", "#a855f7", "#ef4444", "#64748b"];
    function mau(i) { return "var(--chart-" + (i % 8 + 1) + "," + MAU[i % 8] + ")"; }
    function vong(ds, tg) {
        var co = ds.filter(function (x) { return x.v > 0; }), g = [], a = 0;
        co.forEach(function (x, i) { var b = a + x.v * 100 / (tg || 1); g.push(mau(i) + " " + a + "% " + b + "%"); a = b; });
        var bg = g.length ? "conic-gradient(" + g.join(",") + ")" : "var(--bg-input,#eef0f3)";
        return '<div class="tct-vong-k"><div class="tct-vong" style="background:' + bg + '"><b>' + tr(tg) + "<small>triệu</small></b></div><div class='tct-vong-ds'>" +
            (co.length ? co.map(function (x, i) { return '<div><span><i class="fas fa-square" style="color:' + mau(i) + '" aria-hidden="true"></i> ' + E(x.ten) + "</span><b>" + pt(x.v, tg) + "</b></div>"; }).join("") : "<span class='text-muted'>Chưa có khoản chi</span>") + "</div></div>";
    }
    function bieuDo(ds, nhan) {
        var max = Math.max.apply(null, ds.map(function (x) { return Math.max(so(x.a), so(x.b)); }).concat([1]));
        var c = ds.map(function (x) { return '<div class="tct-bd-cot" title="' + E(x.n) + ": " + nhan[0] + " " + tr(x.a) + " tr · " + nhan[1] + " " + tr(x.b) + ' tr"><span class="kh" style="height:' + (so(x.a) * 100 / max) + '%"></span><span class="tt" style="height:' + (so(x.b) * 100 / max) + '%"></span></div>'; }).join("");
        return '<div class="tct-chu"><span><i style="background:var(--chart-1,#2563eb)"></i>' + nhan[0] + '</span><span><i style="background:var(--chart-3,#16a34a)"></i>' + nhan[1] + "</span></div>" +
            '<div class="tct-bd">' + c + '</div><div class="tct-bd-nhan">' + ds.map(function (x) { return "<span>" + E(x.n) + "</span>"; }).join("") + "</div>";
    }
    function ttMonth(m) { return so(m.BienPhi) + so(m.LuongDuAn) + so(m.LuongChung); }

    /* ============================== Tab 1: Tổng quan chi ============================== */
    function tq($o) {
        var loc = { tim: "", phong: "", tt: "" };
        function ve() {
            var d = S.d, dp = S.dp;
            var bien = tong(d.Thang, function (m) { return m.BienPhi; }), dinh = tong(d.Thang, function (m) { return so(m.LuongDuAn) + so(m.LuongChung); }), tt = bien + dinh;
            var khBien = tong(d.DuAn, function (x) { return x.KeHoach; }), khDinh = dp ? tong(dp.T, function (v) { return v; }) : null;
            var thuNam = S.thu ? tong(S.thu, function (t) { return t.TT; }) : null;
            var phong = {}, top = d.DuAn.slice().sort(function (a, b) { return (so(b.BienPhi) + so(b.DinhPhi)) - (so(a.BienPhi) + so(a.DinhPhi)); }).slice(0, 5);
            d.DuAn.forEach(function (x) { var p = x.Phong || "Chưa xác định"; phong[p] = 1; });
            var h = dau("fa-wallet", "Tổng quan chi", "Định phí (lương đã phân bổ) + biến phí (khoản chi dự án) — kế hoạch so với thực tế") +
                '<div class="tct-kpi">' +
                the("fa-bullseye", "Kế hoạch định phí", khDinh == null ? "—" : tr(khDinh) + " <em>tr</em>", dp ? (dp.DaLap ? "Kế hoạch tài chính năm" : "Chưa lập — ước theo nhân sự hiện tại") : "Cần quyền xem Kế hoạch tài chính") +
                the("fa-users", "Thực tế định phí", tr(dinh) + " <em>tr</em>", khDinh ? pt(dinh, khDinh) + " kế hoạch" : "Lương đã phân bổ theo tháng") +
                the("fa-clipboard-list", "Kế hoạch biến phí (toàn kỳ dự án)", tr(khBien) + " <em>tr</em>", d.DuAn.filter(function (x) { return so(x.KeHoach) > 0; }).length + " dự án có kế hoạch") +
                the("fa-receipt", "Thực tế biến phí", tr(bien) + " <em>tr</em>", "Khoản chi gắn dự án trong năm") +
                the("fa-coins", "Tổng chi thực tế", tr(tt) + " <em>tr</em>", "", "is-canh") +
                (thuNam == null ? "" : the("fa-balance-scale", "Thu – Chi (ước chênh lệch)", tr(thuNam - tt) + " <em>tr</em>", "Đã thu " + tr(thuNam) + " tr", thuNam - tt < 0 ? "is-xau" : "is-tot")) + "</div>" +
                '<div class="tct-khoi"><h3><i class="fas fa-calendar-alt" aria-hidden="true"></i>Chi theo quý</h3><div class="tct-cuon">' + bangQuy(d, dp) + "</div></div>" +
                '<div class="tct-khoi"><h3><i class="fas fa-clipboard-list" aria-hidden="true"></i>Chi theo dự án</h3>' +
                '<div class="tct-loc"><input class="tct-o is-tim" data-l="tim" placeholder="Tìm mã dự án, tên dự án…" value="' + E(loc.tim) + '" aria-label="Tìm dự án" />' +
                '<label class="tct-nhan">Phòng phụ trách <select class="tct-o" data-l="phong"><option value="">Tất cả</option>' + Object.keys(phong).sort().map(function (p) { return '<option value="' + E(p) + '">' + E(p) + "</option>"; }).join("") + "</select></label>" +
                '<label class="tct-nhan">Tình trạng <select class="tct-o" data-l="tt"><option value="">Tất cả</option><option value="VUOT">Vượt kế hoạch</option><option value="CHUA">Chưa có kế hoạch</option><option value="TRONG">Trong kế hoạch</option></select></label></div>' +
                '<div class="tct-cuon" data-bang></div></div>' +
                '<div class="tct-3">' +
                '<div class="tct-khoi"><h3><i class="fas fa-chart-bar" aria-hidden="true"></i>' + (S.thu ? "Thu – Chi theo tháng" : "Định phí – biến phí theo tháng") + "</h3>" +
                (S.thu ? bieuDo(d.Thang.map(function (m, i) { return { n: "T" + (m.T < 10 ? "0" : "") + m.T, a: so((S.thu[i] || {}).TT), b: ttMonth(m) }; }), ["Đã thu", "Tổng chi"])
                       : bieuDo(d.Thang.map(function (m) { return { n: "T" + (m.T < 10 ? "0" : "") + m.T, a: so(m.LuongDuAn) + so(m.LuongChung), b: m.BienPhi }; }), ["Định phí", "Biến phí"])) + "</div>" +
                '<div class="tct-khoi"><h3><i class="fas fa-chart-pie" aria-hidden="true"></i>Cơ cấu biến phí theo nhóm</h3>' + vong(d.NhomChi.map(function (x) { return { ten: x.Nhom, v: x.SoTien }; }), bien) + "</div>" +
                '<div class="tct-khoi"><h3><i class="fas fa-tasks" aria-hidden="true"></i>Việc cần xử lý</h3>' + viec(d) +
                '<h3 style="margin-top:12px"><i class="fas fa-trophy" aria-hidden="true"></i>Top 5 dự án chi nhiều</h3><div class="tct-viec">' +
                (top.length ? top.map(function (x) { return '<button type="button" data-tcc-da="' + x.Id + '"><i class="fas fa-folder" aria-hidden="true"></i><span>' + E(x.Ma) + "</span><b>" + tr(so(x.BienPhi) + so(x.DinhPhi)) + " tr</b></button>"; }).join("") : "<span class='text-muted'>Không có dữ liệu</span>") +
                "</div></div></div>";
            $o.html('<div class="tct">' + h + "</div>");
            $o.find('[data-l="phong"]').val(loc.phong); $o.find('[data-l="tt"]').val(loc.tt);
            veBang();
        }
        function bangQuy(d, dp) {
            var h = "", tk = [0, 0, 0, 0], td = [0, 0, 0, 0], tb = [0, 0, 0, 0];
            [1, 2, 3, 4].forEach(function (q) {
                var ms = d.Thang.filter(function (m) { return Math.ceil(m.T / 3) === q; });
                tk[q - 1] = dp ? dp.T.slice((q - 1) * 3, q * 3).reduce(function (a, v) { return a + v; }, 0) : 0;
                td[q - 1] = tong(ms, function (m) { return so(m.LuongDuAn) + so(m.LuongChung); });
                tb[q - 1] = tong(ms, function (m) { return m.BienPhi; });
                h += "<tr><td>Quý " + ["I", "II", "III", "IV"][q - 1] + '</td><td class="s">' + (dp ? tr(tk[q - 1]) : "—") + '</td><td class="s">' + tr(td[q - 1]) + '</td><td class="s">' + (dp ? pt(td[q - 1], tk[q - 1]) : "–") +
                    '</td><td class="s">' + tr(tb[q - 1]) + '</td><td class="s"><b>' + tr(td[q - 1] + tb[q - 1]) + "</b></td></tr>";
            });
            var s = function (a) { return a.reduce(function (x, y) { return x + y; }, 0); };
            return '<table class="tct-bang"><thead><tr><th>Quý</th><th>Định phí KH (tr)</th><th>Định phí TT (tr)</th><th>% KH</th><th>Biến phí TT (tr)</th><th>Tổng chi TT (tr)</th></tr></thead><tbody>' + h +
                '<tr class="tong"><td>Cả năm</td><td class="s">' + (dp ? tr(s(tk)) : "—") + '</td><td class="s">' + tr(s(td)) + '</td><td class="s">' + (dp ? pt(s(td), s(tk)) : "–") + '</td><td class="s">' + tr(s(tb)) + '</td><td class="s">' + tr(s(td) + s(tb)) + "</td></tr></tbody></table>";
        }
        function veBang() {
            var q = bo(loc.tim);
            var ds = S.d.DuAn.filter(function (x) {
                if (q && bo(x.Ma + " " + x.Ten).indexOf(q) < 0) return false;
                if (loc.phong && (x.Phong || "Chưa xác định") !== loc.phong) return false;
                var kh = so(x.KeHoach);
                if (loc.tt === "VUOT" && !(kh > 0 && so(x.LuyKe) > kh)) return false;
                if (loc.tt === "CHUA" && kh > 0) return false;
                if (loc.tt === "TRONG" && !(kh > 0 && so(x.LuyKe) <= kh)) return false;
                return true;
            }).sort(function (a, b) { return (so(b.BienPhi) + so(b.DinhPhi)) - (so(a.BienPhi) + so(a.DinhPhi)); });
            var h = "", i = 0;
            ds.forEach(function (x) {
                var kh = so(x.KeHoach), lk = so(x.LuyKe), vuot = kh > 0 && lk > kh;
                h += "<tr><td class='c'>" + (++i) + "</td><td class='ma'>" + E(x.Ma) + "</td><td class='ten'>" + E(x.Ten) + "</td><td>" + E(x.Phong || "–") + '</td><td class="s">' + (kh ? tr(kh) : "–") +
                    '</td><td class="s">' + tr(x.DinhPhi) + '</td><td class="s">' + tr(x.BienPhi) + '</td><td class="s"><b>' + tr(so(x.DinhPhi) + so(x.BienPhi)) + '</b></td><td class="s">' + tr(lk) +
                    '</td><td class="s ' + (vuot ? "am" : "") + '">' + (kh ? pt(lk, kh) : "–") + '</td><td class="c"><span class="tct-tt ' + (vuot ? "QUAHAN" : kh ? "DATHU" : "CHUA") + '">' + (vuot ? "Vượt kế hoạch" : kh ? "Trong kế hoạch" : "Chưa có kế hoạch") +
                    '</span></td><td class="c"><button type="button" class="tct-nut is-nho" data-tcc-da="' + x.Id + '"><i class="fas fa-list" aria-hidden="true"></i>Khoản chi</button></td></tr>';
            });
            if (!ds.length) h = '<tr><td colspan="12" class="rong">Không có dữ liệu</td></tr>';
            $o.find("[data-bang]").html('<table class="tct-bang"><thead><tr><th>STT</th><th>Mã dự án</th><th style="min-width:240px">Tên dự án</th><th>Phòng phụ trách</th><th>Kế hoạch chi phí (tr)</th><th>Định phí phân bổ năm (tr)</th><th>Biến phí năm (tr)</th><th>Tổng chi năm (tr)</th><th>Luỹ kế toàn kỳ (tr)</th><th>% kế hoạch</th><th>Tình trạng</th><th>Thao tác</th></tr></thead><tbody>' + h +
                '<tr class="tong"><td colspan="4" class="c">Tổng cộng (' + ds.length + ' dự án)</td><td class="s">' + tr(tong(ds, function (x) { return x.KeHoach; })) + '</td><td class="s">' + tr(tong(ds, function (x) { return x.DinhPhi; })) + '</td><td class="s">' + tr(tong(ds, function (x) { return x.BienPhi; })) +
                '</td><td class="s">' + tr(tong(ds, function (x) { return so(x.DinhPhi) + so(x.BienPhi); })) + '</td><td class="s">' + tr(tong(ds, function (x) { return x.LuyKe; })) + "</td><td colspan='3'></td></tr></tbody></table>");
        }
        $o.on("input", '[data-l="tim"]', function () { loc.tim = this.value; clearTimeout(S.hen); S.hen = setTimeout(veBang, 200); })
          .on("change", "select[data-l]", function () { loc[this.getAttribute("data-l")] = this.value; veBang(); })
          .on("click keydown", "[data-tcc-viec]", function (e) {
              if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return;
              var v = this.getAttribute("data-tcc-viec");
              if (v === "vuot" || v === "chua") { loc.tt = v === "vuot" ? "VUOT" : "CHUA"; $o.find('[data-l="tt"]').val(loc.tt); veBang(); $o.find("[data-bang]")[0].scrollIntoView({ block: "nearest" }); return; }
              datLocTT({ da: "", nhom: v === "tamung" ? "Công tác phí – tạm ứng" : v === "dntt" ? "Thanh toán theo đề nghị" : "", dacbiet: v });
          });
        return { ve: ve, loc: loc };
    }
    function viec(d) {
        var v = d.Viec || {};
        function b(ic, ten, n, mo, canh) { return '<button type="button" class="' + (canh ? "is-canh" : "") + '" data-tcc-viec="' + mo + '"><i class="fas ' + ic + '" aria-hidden="true"></i><span>' + ten + "</span><b>" + n + '</b><i class="fas fa-chevron-right" aria-hidden="true" style="width:auto;color:var(--text-muted,#6b7280)"></i></button>'; }
        return '<div class="tct-viec">' + b("fa-exclamation-triangle", "Dự án chi vượt kế hoạch chi phí", (v.VuotKH || 0) + " dự án", "vuot", v.VuotKH > 0) +
            b("fa-pen", "Dự án có chi nhưng chưa có kế hoạch chi phí", (v.ChuaKH || 0) + " dự án", "chua", v.ChuaKH > 0) +
            b("fa-hourglass-half", "Tạm ứng quá 30 ngày chưa quyết toán", (v.TamUngQuaHan || 0) + " khoản · " + tr(v.TienTamUngQuaHan) + " tr", "tamung", v.TamUngQuaHan > 0) +
            b("fa-file-invoice", "Đề nghị thanh toán đã duyệt chưa chi", (v.DnttChuaChi || 0) + " khoản · " + tr(v.TienDnttChuaChi) + " tr", "dntt", v.DnttChuaChi > 0) +
            b("fa-clone", "Khoản chi nghi trùng cần xác nhận", (v.NghiTrung || 0) + " khoản", "trung", v.NghiTrung > 0) + "</div>";
    }

    /* lọc tab «Chi phí thực tế» từ tab Tổng quan — tab chưa mở thì giữ lại, áp khi tạo */
    function datLocTT(o) {
        var t = S.pane.tt;
        if (t) $.extend(t.r.loc, o); else S.locCho = o;
        S.moTab("tt"); if (t && t.da) t.ve();
    }

    /* ============================== Tab 2: Chi phí thực tế ============================== */
    function tt($o) {
        var loc = $.extend({ tim: "", da: "", nhom: "", thang: "", loai: "", dacbiet: "" }, S.locCho || {}), ds = null;
        S.locCho = null;
        function napDs(ep) {
            if (ds && !ep) return $.Deferred().resolve(ds).promise();
            return api("ds", { Nam: S.nam, KemTamUng: "1" }).then(function (r) { ds = r || []; return ds; });
        }
        function ve() {
            var nhoms = {}, das = {};
            ds.forEach(function (x) { nhoms[x.Nhom] = 1; if (x.DuAnId) das[x.DuAnId] = x.Ma + " – " + (x.Ten || ""); });
            var h = dau("fa-receipt", "Chi phí thực tế", "Mọi khoản chi gắn dự án (một nguồn với Lãi lỗ, Chi phí dự án) + lương đã phân bổ — bấm dòng để mở chứng từ gốc",
                    (S.quyenThem ? '<button type="button" class="tct-nut is-chinh" data-tcc-phieu><i class="fas fa-plus" aria-hidden="true"></i>Lập phiếu chi</button>' : "")) +
                '<div class="tct-kpi" data-kpi></div>' +
                '<div class="tct-khoi"><div class="tct-loc"><input class="tct-o is-tim" data-l="tim" placeholder="Tìm nội dung, dự án, trạng thái…" value="' + E(loc.tim) + '" aria-label="Tìm" />' +
                '<label class="tct-nhan">Dự án <select class="tct-o" data-l="da" style="max-width:280px"><option value="">Tất cả</option><option value="_">Định phí chung (không dự án)</option>' + Object.keys(das).sort(function (a, b) { return das[a].localeCompare(das[b]); }).map(function (k) { return '<option value="' + k + '">' + E(das[k]) + "</option>"; }).join("") + "</select></label>" +
                '<label class="tct-nhan">Nhóm chi <select class="tct-o" data-l="nhom"><option value="">Tất cả</option>' + Object.keys(nhoms).sort().map(function (k) { return '<option value="' + E(k) + '">' + E(k) + "</option>"; }).join("") + "</select></label>" +
                '<label class="tct-nhan">Loại <select class="tct-o" data-l="loai"><option value="">Tất cả</option><option value="BIEN">Biến phí</option><option value="DINH">Định phí (lương)</option></select></label>' +
                '<label class="tct-nhan">Tháng <select class="tct-o" data-l="thang"><option value="">Cả năm</option>' + [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(function (m) { return '<option value="' + m + '">Tháng ' + m + "</option>"; }).join("") + "</select></label></div>" +
                '<div class="tct-cuon" data-bang></div></div>';
            $o.html('<div class="tct">' + h + "</div>");
            ["da", "nhom", "loai", "thang"].forEach(function (k) { $o.find('[data-l="' + k + '"]').val(loc[k]); });
            veBang();
        }
        function khop(x) {
            var q = bo(loc.tim);
            if (q && bo([x.Ma, x.Ten, x.NoiDung, x.TrangThai, x.Nhom].join(" ")).indexOf(q) < 0) return false;
            if (loc.da === "_" && x.DuAnId) return false;
            if (loc.da && loc.da !== "_" && x.DuAnId !== loc.da) return false;
            if (loc.nhom && x.Nhom !== loc.nhom) return false;
            if (loc.loai === "BIEN" && x.DinhPhi) return false;
            if (loc.loai === "DINH" && !x.DinhPhi) return false;
            if (loc.thang && +String(x.Ngay).slice(5, 7) !== +loc.thang) return false;
            if (x.TinhVao === 0 && loc.dacbiet !== "tamung") return false;   // 16/12: tạm ứng chưa quyết toán không phải chi phí, chỉ xem khi lọc việc cần xử lý
            if (loc.dacbiet === "tamung" && !(x.Nguon === "CONGTAC" && /^Tạm ứng/.test(x.TrangThai || ""))) return false;
            if (loc.dacbiet === "dntt" && !(x.Nguon === "DNTT" && /^Đã duyệt/.test(x.TrangThai || ""))) return false;
            if (loc.dacbiet === "trung" && !x.NghiTrung) return false;
            return true;
        }
        function veBang() {
            var l = ds.filter(khop), h = "", MAX = 500;
            l.slice(0, MAX).forEach(function (x, i) {
                h += '<tr><td class="c">' + (i + 1) + '</td><td class="c">' + ngay(x.Ngay) + "</td><td>" + (x.DuAnId ? E(x.Ma) : '<span class="text-muted">Định phí chung</span>') + "</td><td>" + E(x.Nhom) + "</td><td>" + E(x.NoiDung || "") +
                    (x.NghiTrung ? ' <span class="tct-tt QUAHAN">Nghi trùng</span>' : "") + "</td><td>" + E(x.TrangThai || "") + '</td><td class="s"><b>' + tr(x.SoTien) + '</b></td><td class="c">' +
                    (x.Url ? '<a class="tct-nut is-nho" href="' + E(x.Url) + '" target="_blank" rel="noopener"><i class="fas fa-external-link-alt" aria-hidden="true"></i>Mở</a>' : "") + "</td></tr>";
            });
            if (!l.length) h = '<tr><td colspan="8" class="rong">Không có dữ liệu</td></tr>';
            var bien = tong(l.filter(function (x) { return !x.DinhPhi; }), function (x) { return x.SoTien; }), dinh = tong(l.filter(function (x) { return x.DinhPhi; }), function (x) { return x.SoTien; });
            $o.find("[data-kpi]").html((loc.dacbiet === "tamung" ? the("fa-hourglass-half", "Tạm ứng chưa quyết toán", tr(bien) + " <em>tr</em>", l.length + " khoản, chưa tính vào chi phí", "is-canh") :
                the("fa-coins", "Tổng chi (theo lọc)", tr(bien + dinh) + " <em>tr</em>", l.length + " khoản", "is-canh") + the("fa-receipt", "Biến phí", tr(bien) + " <em>tr</em>") + the("fa-users", "Định phí (lương)", tr(dinh) + " <em>tr</em>")) +
                (loc.dacbiet ? the("fa-filter", "Đang lọc theo việc cần xử lý", '<button type="button" class="tct-nut is-nho" data-tcc-boloc>Bỏ lọc</button>') : ""));
            $o.find("[data-bang]").html('<table class="tct-bang"><thead><tr><th>STT</th><th>Ngày</th><th>Dự án</th><th>Nhóm chi</th><th style="min-width:260px">Nội dung</th><th>Trạng thái</th><th>Số tiền (tr)</th><th>Chứng từ</th></tr></thead><tbody>' + h +
                '<tr class="tong"><td colspan="6" class="c">Tổng cộng' + (l.length > MAX ? " (hiện " + MAX + "/" + l.length + " dòng — lọc để xem thêm)" : "") + '</td><td class="s">' + tr(bien + dinh) + "</td><td></td></tr></tbody></table>");
        }
        $o.on("input", '[data-l="tim"]', function () { loc.tim = this.value; clearTimeout(S.hen); S.hen = setTimeout(veBang, 200); })
          .on("change", "select[data-l]", function () { loc[this.getAttribute("data-l")] = this.value; veBang(); })
          .on("click", "[data-tcc-boloc]", function () { loc.dacbiet = ""; loc.nhom = ""; $o.find('[data-l="nhom"]').val(""); veBang(); })
          .on("click", "[data-tcc-phieu]", function () { if (w.themThongTin) w.themThongTin(loc.da || ""); });   // Chi-C: điền sẵn dự án đang lọc
        return { ve: ve, loc: loc, nap: napDs, xoa: function () { ds = null; } };
    }


    /* ============================== Chi-B: Kế hoạch chi — định phí phân bổ về dự án theo giờ công ============================== */
    /* nguồn: /QuanLyChi/KeHoachChiApi/{doc|ls|luu|phuchoi} (dbo.sp_TC_KeHoachChi). Tổng định phí gợi ý = Kế hoạch tài chính năm (napDinhPhi).
       Chỉ để xem lời / lỗ dự án — không đổi lương, phiếu chi, kế hoạch chi phí dự án. Lưu = quyền Cập nhật «Quản lý chi», mỗi lần có lịch sử + phục hồi. */
    function kh($o) {
        var KH = "/QuanLyChi/KeHoachChiApi/", d = null, ls = null, sua = false, cach = "TAY", moLs = false, chacPh = null;
        var loc = { tim: "", coGio: true };
        function soNhap(v) { var t = String(v == null ? "" : v).replace(/\s/g, "").replace(/\./g, "").replace(",", "."); var n = Number(t); return isFinite(n) ? n : 0; }
        function oTr(v) { return v == null || v === "" ? "" : (so(v) / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 3 }); }
        function napDs() {
            var n = ++S.seq;
            return $.when(goi(KH + "doc", { Nam: S.nam }), S.dpNam === S.nam ? S.dp : napDinhPhi()).then(function (x, dp) {
                if (n !== S.seq) return $.Deferred().reject("").promise();
                d = x || {}; d.DuAn = d.DuAn || []; S.dp = dp; S.dpNam = S.nam; sua = false; ls = null; chacPh = null;
                cach = d.Lan ? (d.Lan.CachChia === "GIOCONG" ? "GIOCONG" : "TAY") : "TAY";
                d.DuAn.forEach(function (r) { r._dp = r.DinhPhiKH == null ? null : so(r.DinhPhiKH); r._gc = r.GhiChu || ""; });
                return d;
            });
        }
        function tongKH() { var v = $o.find("[data-kh-tong]").val(); return v == null ? null : Math.round(soNhap(v) * 1e6); }
        function goiYTong() {
            if (d.Lan && d.Lan.TongDinhPhi != null) return so(d.Lan.TongDinhPhi);
            if (S.dp) return Math.round(tong(S.dp.T, function (v) { return v; }));
            return 0;
        }
        function dinhTT(r) { return so(r.LuongDuAnTT) + (so(d.GioTT) ? so(d.LuongChungTT) * so(r.GioNamTT) / so(d.GioTT) : 0); }
        function ve() {
            var coSua = !!S.quyenSua, tg = so(d.TongGio), tgy = goiYTong();
            var daPB = tong(d.DuAn, function (r) { return r._dp; }), khBien = tong(d.DuAn, function (r) { return r.KeHoach; });
            var ttDinh = tong(d.DuAn, dinhTT), ttBien = tong(d.DuAn, function (r) { return r.BienPhiTT; });
            var nguonTong = d.Lan && d.Lan.TongDinhPhi != null ? "Theo lần lưu gần nhất" : (S.dp ? (S.dp.DaLap ? "Theo Kế hoạch tài chính năm" : "Kế hoạch tài chính chưa lập — ước theo nhân sự hiện tại") : "Nhập tổng định phí năm");
            var nut = '<button type="button" class="tct-nut" data-kh-ls><i class="fas fa-history" aria-hidden="true"></i>Lịch sử</button>';
            var h = dau("fa-calendar-check", "Kế hoạch chi", "Định phí năm phân bổ về từng dự án theo giờ công — chỉ để xem lời / lỗ, không đổi lương hay phiếu chi", nut) +
                '<div class="tct-kpi">' +
                the("fa-bullseye", "Tổng định phí kế hoạch", tr(tongKH() == null ? tgy : tongKH()) + " <em>tr</em>", nguonTong) +
                the("fa-share-alt", "Đã phân bổ về dự án", tr(daPB) + " <em>tr</em>", (tongKH() == null ? tgy : tongKH()) ? pt(daPB, tongKH() == null ? tgy : tongKH()) + " tổng định phí" : "", Math.abs(daPB - (tongKH() == null ? tgy : tongKH())) > 1000 && daPB ? "is-canh" : "") +
                the("fa-users", "Định phí thực tế năm", tr(ttDinh) + " <em>tr</em>", "Lương về dự án + phần chung chia theo giờ") +
                the("fa-clipboard-list", "Kế hoạch biến phí (toàn kỳ)", tr(khBien) + " <em>tr</em>", "Kế hoạch chi phí dự án") +
                the("fa-receipt", "Biến phí thực tế năm", tr(ttBien) + " <em>tr</em>") + "</div>" +
                '<div class="tct-khoi"><h3><i class="fas fa-share-alt" aria-hidden="true"></i>Phân bổ định phí theo giờ công</h3>' +
                '<div class="tct-loc">' +
                '<label class="tct-nhan">Tổng định phí năm (tr) <input class="tct-o" data-kh-tong inputmode="decimal" style="width:160px;text-align:right" value="' + E(oTr(tgy)) + '"' + (coSua ? "" : " disabled") + ' aria-label="Tổng định phí năm (triệu đồng)" /></label>' +
                '<span class="goi">Giờ công năm ' + d.NamGio + ": <b>" + tg.toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "</b> giờ" + (d.NamGio !== d.Nam ? " (năm " + d.Nam + " chưa có giờ công)" : "") + "</span>" +
                (coSua ? '<button type="button" class="tct-nut" data-kh-chia' + (tg ? "" : " disabled") + '><i class="fas fa-magic" aria-hidden="true"></i>Phân bổ theo giờ công</button>' +
                         '<input class="tct-o" data-kh-lydo placeholder="Lý do (không bắt buộc)" style="flex:1 1 180px" aria-label="Lý do lưu" />' +
                         '<button type="button" class="tct-nut is-chinh" data-kh-luu' + (sua ? "" : " disabled") + '><i class="fas fa-save" aria-hidden="true"></i>Lưu kế hoạch</button>' : "") +
                "</div>" +
                (d.Lan ? '<p class="goi mb-2">Lưu gần nhất ' + E(ngayGio(d.Lan.Ngay)) + " · " + E(d.Lan.Nguoi || "") + " · " + ({ GIOCONG: "chia theo giờ công", TAY: "sửa tay", PHUCHOI: "phục hồi" }[d.Lan.CachChia] || "") + (d.Lan.LyDo ? " · " + E(d.Lan.LyDo) : "") + "</p>" : '<p class="goi mb-2">Năm ' + d.Nam + " chưa lưu kế hoạch phân bổ.</p>") +
                '<div data-kh-lsbox></div>' +
                '<div class="tct-loc"><input class="tct-o is-tim" data-l="tim" placeholder="Tìm mã dự án, tên dự án…" value="' + E(loc.tim) + '" aria-label="Tìm dự án" />' +
                '<label class="tct-nhan"><input type="checkbox" data-l="coGio"' + (loc.coGio ? " checked" : "") + " /> Chỉ dự án có giờ công hoặc đã phân bổ</label></div>" +
                '<div class="tct-cuon" data-bang></div></div>';
            $o.html('<div class="tct">' + h + "</div>");
            veBang(); veLs();
        }
        function ngayGio(s) { if (!s) return ""; var t = String(s); return ngay(t) + (t.length > 15 ? " " + t.slice(11, 16) : ""); }
        function dsLoc() {
            var t = bo(loc.tim);
            return d.DuAn.filter(function (r) {
                if (loc.coGio && !so(r.Gio) && !so(r._dp)) return false;
                return !t || bo(r.Ma + " " + r.Ten).indexOf(t) >= 0;
            });
        }
        function veBang() {
            var l = dsLoc(), tg = so(d.TongGio), coSua = !!S.quyenSua, h = "";
            l.forEach(function (r, i) {
                var dt = dinhTT(r), ttTong = dt + so(r.BienPhiTT);
                h += "<tr><td class='c'>" + (i + 1) + "</td><td>" + E(r.Ma) + "</td><td>" + E(r.Ten) + "</td><td>" + E(r.Phong || "") + "</td>" +
                    "<td class='s'>" + so(r.Gio).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "</td><td class='s'>" + (tg ? pt(r.Gio, tg) : "–") + "</td>" +
                    "<td class='s'>" + (coSua ? '<input class="tct-o" data-kh-o="' + r.Id + '" inputmode="decimal" style="width:120px;text-align:right" value="' + E(oTr(r._dp)) + '" aria-label="Định phí kế hoạch ' + E(r.Ma) + ' (triệu đồng)" />' : (r._dp == null ? "–" : tr(r._dp))) + "</td>" +
                    "<td class='s'>" + (r.KeHoach == null ? "–" : tr(r.KeHoach)) + "</td><td class='s'>" + tr(r.BienPhiTT) + "</td><td class='s'>" + tr(dt) + "</td><td class='s'>" + tr(ttTong) + "</td>" +
                    "<td>" + (coSua ? '<input class="tct-o" data-kh-gc="' + r.Id + '" style="min-width:160px;width:100%" value="' + E(r._gc) + '" aria-label="Ghi chú ' + E(r.Ma) + '" />' : E(r._gc)) + "</td></tr>";
            });
            var f = function (k) { return tong(l, k); };
            $o.find("[data-bang]").html('<table class="tct-bang"><thead><tr><th>STT</th><th>Mã dự án</th><th style="min-width:240px">Tên dự án</th><th>Phòng phụ trách</th><th>Giờ công ' + d.NamGio + '</th><th>Tỷ lệ</th><th>Định phí KH (tr)</th><th>KH biến phí toàn kỳ (tr)</th><th>Biến phí TT năm (tr)</th><th>Định phí TT năm (tr)</th><th>Tổng chi TT năm (tr)</th><th>Ghi chú</th></tr></thead><tbody>' +
                (h || '<tr><td colspan="12" class="c text-muted" style="padding:24px">Không có dữ liệu</td></tr>') +
                '<tr class="tong"><td colspan="4" class="c">Tổng cộng (' + l.length + ' dự án)</td><td class="s">' + f(function (r) { return r.Gio; }).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + '</td><td class="s">' + (tg ? pt(f(function (r) { return r.Gio; }), tg) : "–") + '</td><td class="s">' + tr(f(function (r) { return r._dp; })) +
                '</td><td class="s">' + tr(f(function (r) { return r.KeHoach; })) + '</td><td class="s">' + tr(f(function (r) { return r.BienPhiTT; })) + '</td><td class="s">' + tr(f(dinhTT)) + '</td><td class="s">' + tr(f(function (r) { return dinhTT(r) + so(r.BienPhiTT); })) + "</td><td></td></tr></tbody></table>");
        }
        function veLs() {
            var $b = $o.find("[data-kh-lsbox]");
            if (!moLs) { $b.empty(); return; }
            if (!ls) { $b.html('<div class="tct-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i>Đang tải lịch sử…</div>'); return; }
            $b.html('<div class="tct-khoi" style="margin-bottom:10px"><h3><i class="fas fa-history" aria-hidden="true"></i>Lịch sử lưu năm ' + d.Nam +
                '<span class="tct-nuts"><button type="button" class="tct-nut is-nho" data-kh-lsdong aria-label="Đóng lịch sử" title="Đóng"><i class="fas fa-times" aria-hidden="true"></i></button></span></h3>' +
                (ls.length ? '<div class="tct-cuon"><table class="tct-bang"><thead><tr><th>Thời điểm</th><th>Người lưu</th><th>Cách</th><th>Lý do</th><th>Tổng định phí (tr)</th><th>Đã phân bổ (tr)</th><th>Số dự án</th><th></th></tr></thead><tbody>' +
                    ls.map(function (x, i) {
                        return "<tr><td>" + E(ngayGio(x.Ngay)) + "</td><td>" + E(x.Nguoi || "") + "</td><td>" + E({ GIOCONG: "Chia theo giờ công", TAY: "Sửa tay", PHUCHOI: "Phục hồi" }[x.CachChia] || x.CachChia) + "</td><td>" + E(x.LyDo || "") +
                            "</td><td class='s'>" + (x.TongDinhPhi == null ? "–" : tr(x.TongDinhPhi)) + "</td><td class='s'>" + tr(x.DaPhanBo) + "</td><td class='c'>" + x.SoDong + "</td><td class='c'>" +
                            (i === 0 ? '<span class="text-muted">Đang dùng</span>' : S.quyenSua ? '<button type="button" class="tct-nut is-nho" data-kh-ph="' + x.Id + '">' + (chacPh === x.Id ? "Bấm lần nữa để phục hồi" : "Phục hồi") + "</button>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table></div>" : '<p class="text-muted mb-0">Chưa có lần lưu nào.</p>') + "</div>");
        }
        function napLs() { return goi(KH + "ls", { Nam: S.nam }).then(function (x) { ls = x || []; veLs(); }, function (m) { ls = []; veLs(); if (m && w.showErrorNotify) showErrorNotify(m); }); }
        function danhDau() { sua = true; $o.find("[data-kh-luu]").prop("disabled", false); }
        function veTong() { var keep = $o.find("[data-kh-tong]").val(), lydo = $o.find("[data-kh-lydo]").val(); ve(); $o.find("[data-kh-tong]").val(keep); $o.find("[data-kh-lydo]").val(lydo); }
        $o.on("input", '[data-l="tim"]', function () { loc.tim = this.value; clearTimeout(S.hen); S.hen = setTimeout(veBang, 200); })
          .on("change", '[data-l="coGio"]', function () { loc.coGio = this.checked; veBang(); })
          .on("change", "[data-kh-o]", function () { var id = this.getAttribute("data-kh-o"), r = d.DuAn.filter(function (x) { return x.Id === id; })[0]; if (!r) return; r._dp = this.value.trim() === "" ? null : Math.max(0, Math.round(soNhap(this.value) * 1e6)); cach = "TAY"; danhDau(); veTong(); })
          .on("change", "[data-kh-gc]", function () { var id = this.getAttribute("data-kh-gc"), r = d.DuAn.filter(function (x) { return x.Id === id; })[0]; if (r) { r._gc = this.value; danhDau(); } })
          .on("change", "[data-kh-tong]", function () { danhDau(); veTong(); })
          .on("click", "[data-kh-chia]", function () {
              var t = tongKH(), tg = so(d.TongGio); if (!t || !tg) { if (w.showErrorNotify) showErrorNotify("Nhập tổng định phí năm trước khi phân bổ."); return; }
              var co = d.DuAn.filter(function (r) { return so(r.Gio) > 0; }), con = t;
              d.DuAn.forEach(function (r) { if (!so(r.Gio)) r._dp = null; });
              co.forEach(function (r, i) { var v = i === co.length - 1 ? con : Math.round(t * so(r.Gio) / tg / 1000) * 1000; r._dp = Math.max(0, v); con -= r._dp; });
              cach = "GIOCONG"; danhDau(); veTong();
              if (w.showSuccessNotify) showSuccessNotify("Đã chia " + tr(t) + " tr cho " + co.length + " dự án theo giờ công — bấm «Lưu kế hoạch» để ghi.");
          })
          .on("click", "[data-kh-luu]", function () {
              var $b = $(this).prop("disabled", true);
              goi(KH + "luu", { Nam: S.nam, TongDinhPhi: tongKH(), CachChia: cach, LyDo: $o.find("[data-kh-lydo]").val() || "",
                  Dong: d.DuAn.map(function (r) { return { DuAnId: r.Id, DinhPhi: r._dp == null ? 0 : r._dp, GhiChu: r._gc || null }; }) })
                .then(function (x) { if (w.showSuccessNotify) showSuccessNotify("Đã lưu kế hoạch phân bổ định phí (" + (x && x.SoDong || 0) + " dự án)."); return napDs().then(ve); },
                      function (m) { $b.prop("disabled", false); if (m && w.showErrorNotify) showErrorNotify(m); });
          })
          .on("click", "[data-kh-ls]", function () { moLs = !moLs; veLs(); if (moLs && !ls) napLs(); })
          .on("click", "[data-kh-lsdong]", function () { moLs = false; veLs(); })
          .on("click", "[data-kh-ph]", function () {
              var id = this.getAttribute("data-kh-ph");
              if (chacPh !== id) { chacPh = id; veLs(); return; }
              goi(KH + "phuchoi", { LanId: id }).then(function () { if (w.showSuccessNotify) showSuccessNotify("Đã phục hồi kế hoạch theo lần đã chọn."); return napDs().then(function () { ve(); moLs = true; return napLs(); }); },
                  function (m) { chacPh = null; veLs(); if (m && w.showErrorNotify) showErrorNotify(m); });
          });
        return { ve: ve, nap: napDs, xoa: function () { d = null; } };
    }

    /* ============================== khởi tạo ============================== */
    var DUNG = { tq: tq, tt: tt, kh: kh };
    function khoi($o, ten, opt) {
        opt = opt || {};
        S.moTab = opt.moTab || S.moTab; S.quyenThem = !!opt.them; S.quyenSua = !!opt.sua;
        var r = DUNG[ten]($o);
        var p = S.pane[ten] = { $o: $o, r: r, da: false, ve: r.ve };
        p.tai = function () {
            $o.html('<div class="tct-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i>Đang tải…</div>');
            if (r.xoa) r.xoa();
            (ten === "tt" ? r.nap(true) : ten === "kh" ? r.nap() : nap()).then(function () { p.da = true; r.ve(); }, function (m) { if (m) $o.html('<div class="tct-cho is-loi"><i class="fas fa-exclamation-circle" aria-hidden="true"></i>' + E(m) + "</div>"); });
        };
        $o.on("change", "[data-tcc-nam]", function () { S.nam = +this.value; lamMoi(); })
          .on("click", "[data-tcc-lammoi]", function () { lamMoi(); })
          .on("click", "[data-tcc-excel]", function () { xuatExcel($o, ten === "tq" ? "TongQuanChi" : ten === "kh" ? "KeHoachChi" : "ChiPhiThucTe"); })
          .on("click", "[data-tcc-da]", function () {
              datLocTT({ da: this.getAttribute("data-tcc-da"), dacbiet: "", nhom: "" });
          });
        p.tai();
        return { tai: function () { if (!p.da) p.tai(); else r.ve(); } };
    }
    w.SBTcChi = { khoi: khoi };
})(window, window.jQuery);
