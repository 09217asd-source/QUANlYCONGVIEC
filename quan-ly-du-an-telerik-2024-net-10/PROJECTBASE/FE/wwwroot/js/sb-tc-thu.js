/* 13/12/2026 — «Quản lý Tài chính › 03. Thu – Chi › Thu»: tab Tổng quan · Kế hoạch thu · Thu thực tế trong /QuanLyThu/Index
   (DOCUMENTS/TaiChinh/DeXuat_ThuChi_PhanThu_5Hinh_13-12.md, Đợt A — chủ dự án «Đồng ý» 13/12).
   Một nguồn: kế hoạch thu = đợt thu dự án; thực thu = phiếu thu + đợt đã thu (như fn_DUAN_ThucThu / Điều hành tài chính).
   Cầu nối POST /QuanLyThu/TongQuanThuApi/{tong|ls|kh-quy|trinh|da-thu|duyet|mokhoa} (quyền «Quản lý thu»: Xem / Cập nhật / Duyệt).
   Sửa ô quý → tạo / chỉnh đợt «Kế hoạch thu Qx/năm» (lịch sử + phục hồi ở Kế hoạch thu dự án). Phiếu thu vẫn ở tab «Phiếu thu». */
(function (w, $) {
    "use strict";
    if (!$) return;
    var API = "/QuanLyThu/TongQuanThuApi/";
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function tr(v) { return (so(v) / 1e6).toLocaleString("vi-VN", { minimumFractionDigits: 2, maximumFractionDigits: 2 }); }
    function pt(a, b) { return b ? (so(a) * 100 / so(b)).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + "%" : "–"; }
    function ngay(s) { if (!s) return "–"; var p = String(s).slice(0, 10).split("-"); return p.length === 3 ? p[2] + "/" + p[1] + "/" + p[0] : s; }
    function bo(s) { return (w.sbBoDau ? w.sbBoDau(String(s || "")) : String(s || "")).toLowerCase(); }
    function bao(m, loi) { if (loi) { (w.showErrorNotify || alert)(m); } else if (w.showSuccessNotify) w.showSuccessNotify(m); }
    function api(lenh, body) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { if (r && r.IsSuccess) return r.Data; return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ.").promise(); });
    }
    var TT_DOT = { DATHU: "Đã thu", MOTPHAN: "Thu một phần", DENHAN: "Đến hạn", QUAHAN: "Quá hạn", CHUA: "Chưa đến hạn" };
    var TT_KH = { NHAP: "Đang lập", TRINH: "Chờ duyệt", DUYET: "Đã duyệt" };

    /* ---------- dữ liệu dùng chung 3 tab ---------- */
    var S = { nam: new Date().getFullYear(), d: null, hen: null, cho: [], quyen: { sua: false, duyet: false }, pane: {}, seq: 0 };
    function nap(ep) {
        if (S.d && !ep) return $.Deferred().resolve(S.d).promise();
        var n = ++S.seq;
        return api("tong", { Nam: S.nam }).then(function (d) {
            if (n !== S.seq) return $.Deferred().reject("").promise();
            d = d || {}; d.DuAn = d.DuAn || []; d.Dot = d.Dot || []; d.Thang = d.Thang || []; d.Viec = d.Viec || {};
            S.d = d; return d;
        });
    }
    function veLai() { Object.keys(S.pane).forEach(function (k) { if (S.pane[k].$o.is(":visible") || S.pane[k].da) S.pane[k].ve(); }); }
    function lamMoi() { S.d = null; Object.keys(S.pane).forEach(function (k) { S.pane[k].da = false; }); Object.keys(S.pane).forEach(function (k) { if (S.pane[k].$o.is(":visible")) S.pane[k].tai(); }); }
    function tong(ds, f) { return ds.reduce(function (a, x) { return a + so(f(x)); }, 0); }
    function chonNam() {
        var y = new Date().getFullYear(), h = "";
        for (var i = y + 1; i >= y - 3; i--) h += '<option value="' + i + '"' + (i === S.nam ? " selected" : "") + ">" + i + "</option>";
        return '<label class="tct-nhan">Năm <select class="tct-o" data-tct-nam aria-label="Năm">' + h + "</select></label>";
    }
    function dau(ic, ten, phu, them) {
        return '<div class="tct-dau"><div class="tct-ten"><span class="tct-ico"><i class="fas ' + ic + '" aria-hidden="true"></i></span><div><b>' + E(ten) + " năm " + S.nam + "</b><small>" + E(phu) + "</small></div></div>" +
            '<div class="tct-nuts">' + chonNam() + '<button type="button" class="tct-nut" data-tct-lammoi><i class="fas fa-sync-alt" aria-hidden="true"></i>Làm mới</button>' +
            '<button type="button" class="tct-nut" data-tct-excel><i class="fas fa-file-excel" aria-hidden="true"></i>Xuất Excel</button>' + (them || "") + "</div></div>";
    }
    function the(ic, ten, gt, phu, lop, bam) {
        return '<div class="tct-the ' + (lop || "") + (bam ? " is-bam" : "") + '"' + (bam ? ' role="button" tabindex="0" data-tct-bam="' + bam + '"' : "") + '><span class="tct-the-ico"><i class="fas ' + ic + '" aria-hidden="true"></i></span><div style="min-width:0"><small>' + E(ten) + "</small><b>" + gt + "</b>" + (phu ? '<i class="phu">' + phu + "</i>" : "") + "</div></div>";
    }
    function xuatExcel($o, ten) {
        var $b = $o.find("table.tct-bang").first(); if (!$b.length) return;
        var html = '<html><head><meta charset="utf-8"></head><body>' + $b[0].outerHTML.replace(/<input[^>]*value="([^"]*)"[^>]*>/g, "$1") + "</body></html>";
        var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob(["﻿" + html], { type: "application/vnd.ms-excel" }));
        a.download = ten + "_" + S.nam + ".xls"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
    }
    function nhom(ds, khoa, ten) {
        var m = {}, o = [];
        ds.forEach(function (x) { var k = x[khoa] || "_", t = x[ten] || "Chưa xác định"; if (!m[k]) { m[k] = { ten: t, n: 0, kh: 0, tt: 0 }; o.push(m[k]); } m[k].n++; m[k].kh += so(x.KeHoach); m[k].tt += so(x.DaThu); });
        return o.sort(function (a, b) { return b.kh - a.kh || b.tt - a.tt; });
    }
    function bangNhom(tieuDe, cot1, rows, coTT) {
        var tk = tong(rows, function (r) { return r.kh; }), tt = tong(rows, function (r) { return r.tt; }), h = "";
        rows.forEach(function (r) { h += "<tr><td>" + E(r.ten) + '</td><td class="c">' + (r.n == null ? "" : r.n) + '</td><td class="s">' + tr(r.kh) + "</td>" + (coTT ? '<td class="s">' + tr(r.tt) + '</td><td class="s">' + pt(r.tt, r.kh) + "</td>" : '<td class="s">' + pt(r.kh, tk) + "</td>") + "</tr>"; });
        if (!rows.length) h = '<tr><td colspan="5" class="rong">Không có dữ liệu</td></tr>';
        return '<div class="tct-khoi"><h3>' + tieuDe + '</h3><div class="tct-cuon"><table class="tct-bang"><thead><tr><th>' + cot1 + "</th><th>Số dự án</th><th>Kế hoạch thu (tr)</th>" + (coTT ? "<th>Đã thu (tr)</th><th>Tỷ lệ</th>" : "<th>Tỷ trọng</th>") + "</tr></thead><tbody>" + h +
            '<tr class="tong"><td>Tổng cộng</td><td class="c">' + tong(rows, function (r) { return r.n || 0; }) + '</td><td class="s">' + tr(tk) + "</td>" + (coTT ? '<td class="s">' + tr(tt) + '</td><td class="s">' + pt(tt, tk) + "</td>" : '<td class="s">' + (tk ? "100%" : "–") + "</td>") + "</tr></tbody></table></div></div>";
    }
    function quyRows(d) {
        return [1, 2, 3, 4].map(function (q) {
            return { ten: "Quý " + ["I", "II", "III", "IV"][q - 1], n: null, kh: tong(d.DuAn, function (x) { return x["Q" + q]; }),
                tt: tong(d.Thang.filter(function (t) { return Math.ceil(t.T / 3) === q; }), function (t) { return t.TT; }) };
        });
    }

    /* ============================== Tab 1: Tổng quan ============================== */
    function tq($o) {
        var loc = { tim: "", tt: "", phong: "" };
        function ve() {
            var d = S.d, kh = tong(d.DuAn, function (x) { return x.KeHoach; }), da = tong(d.DuAn, function (x) { return x.DaThu; }), cl = da - kh;
            var con = tong(d.DuAn, function (x) { return Math.max(0, so(x.KeHoach) - so(x.DaThu)); });
            var phong = nhom(d.DuAn, "PhongId", "Phong"), optP = '<option value="">Tất cả</option>' + phong.map(function (p) { return '<option value="' + E(p.ten) + '">' + E(p.ten) + "</option>"; }).join("");
            var h = dau("fa-coins", "Tổng quan Thu", "Kế hoạch thu (đợt thu dự án) và thực tế đã thu (phiếu thu + đợt đã thu)") +
                '<div class="tct-kpi">' + the("fa-bullseye", "Kế hoạch thu", tr(kh) + " <em>triệu</em>") + the("fa-coins", "Thực tế đã thu", tr(da) + " <em>triệu</em>", "", "is-tot") +
                the("fa-chart-bar", "Chênh lệch thu", tr(cl) + " <em>triệu</em>", kh ? "(" + pt(cl, kh) + ")" : "", cl < 0 ? "is-xau" : "is-tot") +
                the("fa-chart-pie", "Tỷ lệ thực hiện", pt(da, kh)) + the("fa-database", "Còn phải thu (theo kế hoạch)", tr(con) + " <em>triệu</em>", "", "", "tt") + "</div>" +
                '<div class="tct-khoi"><h3><i class="fas fa-clipboard-list" aria-hidden="true"></i>Kế hoạch và thực tế thu theo dự án</h3>' +
                '<div class="tct-loc"><input class="tct-o is-tim" data-l="tim" placeholder="Tìm mã dự án, tên dự án…" value="' + E(loc.tim) + '" aria-label="Tìm dự án" />' +
                '<label class="tct-nhan">Trạng thái <select class="tct-o" data-l="tt"><option value="">Tất cả</option><option value="QUAHAN">Có đợt quá hạn</option><option value="DENHAN">Có đợt đến hạn</option><option value="CON">Còn phải thu</option><option value="DU">Đã thu đủ</option></select></label>' +
                '<label class="tct-nhan">Phòng phụ trách <select class="tct-o" data-l="phong">' + optP + "</select></label></div>" +
                '<div class="tct-cuon" data-bang></div></div>' +
                '<div class="tct-3">' +
                '<div class="tct-khoi"><h3><i class="fas fa-chart-bar" aria-hidden="true"></i>Tiến độ thu theo tháng (kế hoạch – thực tế)</h3>' + bieuDo(d.Thang.map(function (t) { return { n: "T" + (t.T < 10 ? "0" : "") + t.T, kh: t.KH, tt: t.TT }; }), "") + "</div>" +
                '<div class="tct-khoi"><h3><i class="fas fa-chart-pie" aria-hidden="true"></i>Cơ cấu thu theo phòng</h3>' + vong(phong, da) + "</div>" +
                '<div class="tct-khoi"><h3><i class="fas fa-tasks" aria-hidden="true"></i>Công việc cần thực hiện</h3>' + viec(d) + "</div></div>";
            $o.html('<div class="tct">' + h + "</div>");
            $o.find('[data-l="tt"]').val(loc.tt); $o.find('[data-l="phong"]').val(loc.phong);
            veBang();
        }
        function veBang() {
            var d = S.d, q = bo(loc.tim);
            var ds = d.DuAn.filter(function (x) {
                if (q && bo(x.Ma + " " + x.Ten).indexOf(q) < 0) return false;
                if (loc.phong && (x.Phong || "") !== loc.phong) return false;
                if (loc.tt === "QUAHAN" && !x.SoQuaHan) return false;
                if (loc.tt === "DENHAN" && !x.SoDenHan) return false;
                if (loc.tt === "CON" && so(x.KeHoach) <= so(x.DaThu)) return false;
                if (loc.tt === "DU" && (so(x.KeHoach) <= 0 || so(x.KeHoach) > so(x.DaThu))) return false;
                return true;
            });
            var h = "", i = 0;
            ds.forEach(function (x) {
                var cl = so(x.DaThu) - so(x.KeHoach), con = Math.max(0, -cl);
                var tt = x.SoQuaHan ? "QUAHAN" : (so(x.KeHoach) > 0 && con === 0 ? "DATHU" : (x.SoDenHan ? "DENHAN" : (so(x.DaThu) > 0 ? "MOTPHAN" : "CHUA")));
                h += "<tr><td class='c'>" + (++i) + "</td><td class='ma'>" + E(x.Ma) + "</td><td class='ten'>" + E(x.Ten) + "</td><td>" + E(x.Phong || "–") + '</td><td class="s">' + tr(x.GiaTriHD) + '</td><td class="s">' + tr(x.KeHoach) +
                    '</td><td class="s">' + tr(x.DaThu) + '</td><td class="s ' + (cl < 0 ? "am" : "duong") + '">' + tr(cl) + '</td><td class="s">' + pt(x.DaThu, x.KeHoach) + '</td><td class="s">' + tr(con) +
                    '</td><td class="c"><span class="tct-tt ' + tt + '">' + (tt === "DATHU" ? "Đã thu đủ" : tt === "CHUA" ? "Đang thu" : TT_DOT[tt]) + '</span></td><td class="c" style="white-space:nowrap">' +
                    '<button type="button" class="tct-nut is-nho" data-tct-mo="tt" data-da="' + x.Id + '"><i class="fas fa-file-invoice-dollar" aria-hidden="true"></i>Thu đợt</button> ' +
                    '<button type="button" class="tct-nut is-nho" data-tct-mo="kh" data-da="' + x.Id + '"><i class="fas fa-pen" aria-hidden="true"></i>Kế hoạch</button></td></tr>';
            });
            if (!ds.length) h = '<tr><td colspan="12" class="rong">Không có dữ liệu</td></tr>';
            var tk = tong(ds, function (x) { return x.KeHoach; }), td = tong(ds, function (x) { return x.DaThu; });
            $o.find("[data-bang]").html('<table class="tct-bang"><thead><tr><th>STT</th><th>Mã dự án</th><th>Tên dự án</th><th>Phòng phụ trách</th><th>Giá trị HĐ (tr)</th><th>Kế hoạch thu (tr)</th><th>Thực tế đã thu (tr)</th><th>Chênh lệch (tr)</th><th>Tỷ lệ</th><th>Còn phải thu (tr)</th><th>Trạng thái</th><th>Thao tác</th></tr></thead><tbody>' + h +
                '<tr class="tong"><td colspan="4" class="c">Tổng cộng</td><td class="s">' + tr(tong(ds, function (x) { return x.GiaTriHD; })) + '</td><td class="s">' + tr(tk) + '</td><td class="s">' + tr(td) + '</td><td class="s">' + tr(td - tk) + '</td><td class="s">' + pt(td, tk) + '</td><td class="s">' +
                tr(tong(ds, function (x) { return Math.max(0, so(x.KeHoach) - so(x.DaThu)); })) + "</td><td colspan='2'></td></tr></tbody></table>");
        }
        $o.on("input", '[data-l="tim"]', function () { loc.tim = this.value; clearTimeout(S.hen); S.hen = setTimeout(veBang, 200); })
          .on("change", "select[data-l]", function () { loc[this.getAttribute("data-l")] = this.value; veBang(); });
        return ve;
    }
    function bieuDo(ds, q) {
        var max = Math.max.apply(null, ds.map(function (x) { return Math.max(so(x.kh), so(x.tt)); }).concat([1]));
        var c = ds.map(function (x) { return '<div class="tct-bd-cot" title="' + E(x.n) + ": KH " + tr(x.kh) + " tr · TT " + tr(x.tt) + ' tr"><span class="kh" style="height:' + (so(x.kh) * 100 / max) + '%"></span><span class="tt" style="height:' + (so(x.tt) * 100 / max) + '%"></span></div>'; }).join("");
        return '<div class="tct-chu"><span><i style="background:var(--chart-1,#2563eb)"></i>Kế hoạch thu</span><span><i style="background:var(--chart-3,#16a34a)"></i>Thực tế đã thu</span></div>' +
            '<div class="tct-bd ' + q + '">' + c + '</div><div class="tct-bd-nhan ' + q + '">' + ds.map(function (x) { return "<span>" + E(x.n) + "</span>"; }).join("") + "</div>";
    }
    var MAU = ["#2563eb", "#60a5fa", "#2dd4bf", "#16a34a", "#f59e0b", "#a855f7", "#ef4444", "#64748b"];
    function mau(i) { return "var(--chart-" + (i % 8 + 1) + "," + MAU[i % 8] + ")"; }
    function vong(ds, tongTT) {
        var co = ds.filter(function (x) { return x.tt > 0; }), g = [], a = 0;
        co.forEach(function (x, i) { var b = a + x.tt * 100 / (tongTT || 1); g.push(mau(i) + " " + a + "% " + b + "%"); a = b; });
        var bg = g.length ? "conic-gradient(" + g.join(",") + ")" : "var(--bg-input,#eef0f3)";
        return '<div class="tct-vong-k"><div class="tct-vong" style="background:' + bg + '"><b>' + tr(tongTT) + "<small>triệu</small></b></div><div class='tct-vong-ds'>" +
            (co.length ? co.map(function (x, i) { return '<div><span><i class="fas fa-square" style="color:' + mau(i) + '" aria-hidden="true"></i> ' + E(x.ten) + "</span><b>" + pt(x.tt, tongTT) + "</b></div>"; }).join("") : "<span class='text-muted'>Chưa có số đã thu</span>") + "</div></div>";
    }
    function viec(d) {
        var v = d.Viec || {}, cham = d.DuAn.filter(function (x) { return x.SoQuaHan > 0; }).length;
        function b(ic, ten, so_, mo, canh) { return '<button type="button" class="' + (canh ? "is-canh" : "") + '" data-tct-viec="' + mo + '"><i class="fas ' + ic + '" aria-hidden="true"></i><span>' + ten + "</span><b>" + so_ + '</b><i class="fas fa-chevron-right" aria-hidden="true" style="width:auto;color:var(--text-muted,#6b7280)"></i></button>'; }
        return '<div class="tct-viec">' + b("fa-pen", "Dự án đang chạy chưa có kế hoạch thu", (v.DuAnChuaKh || 0) + " dự án", "kh", v.DuAnChuaKh > 0) +
            b("fa-plus", "Ghi nhận thu mới (phiếu thu)", "", "phieu") +
            b("fa-link", "Phiếu thu dự án chưa gắn đợt", (v.PhieuChuaGan || 0) + " phiếu", "ds", v.PhieuChuaGan > 0) +
            b("fa-calendar-alt", "Đợt thu đến hạn (7 ngày)", (v.DotDenHan || 0) + " đợt", "tt-den", v.DotDenHan > 0) +
            b("fa-exclamation-triangle", "Dự án chậm thu so với kế hoạch", cham + " dự án", "tt-qua", cham > 0) + "</div>";
    }

    /* ============================== Tab 2: Kế hoạch thu ============================== */
    function kh($o) {
        var loc = { tim: "", nhom: "", tinh: "", phong: "", gat: "da" }, sua = {};
        function choSua() { return S.quyen.sua && S.d.TrangThai === "NHAP"; }
        function ve() {
            var d = S.d, tk = tong(d.DuAn, function (x) { return x.KeHoach; }), truoc = so(d.ThucThuNamTruoc);
            var nhoms = nhom(d.DuAn, "NhomId", "Nhom"), tinhs = nhom(d.DuAn, "TinhId", "Tinh"), phongs = nhom(d.DuAn, "PhongId", "Phong");
            function opt(ds) { return '<option value="">Tất cả</option>' + ds.map(function (p) { return '<option value="' + E(p.ten) + '">' + E(p.ten) + "</option>"; }).join(""); }
            var tt = d.TrangThai || "NHAP", nutTT = "";
            if (tt === "NHAP" && S.quyen.sua) nutTT += '<button type="button" class="tct-nut" data-kh-tt="trinh"><i class="fas fa-paper-plane" aria-hidden="true"></i>Trình duyệt</button>';
            if (tt !== "DUYET" && S.quyen.duyet) nutTT += '<button type="button" class="tct-nut" data-kh-tt="duyet"><i class="fas fa-check" aria-hidden="true"></i>Duyệt</button>';
            if (tt !== "NHAP" && S.quyen.duyet) nutTT += '<button type="button" class="tct-nut" data-kh-tt="mokhoa"><i class="fas fa-unlock" aria-hidden="true"></i>Mở lại</button>';
            var h = dau("fa-clipboard-check", "Kế hoạch Thu", "Kế hoạch thu = đợt thu của dự án; quý theo hạn thu dự kiến") +
                '<div class="tct-kpi">' + the("fa-bullseye", "Tổng kế hoạch thu", tr(tk) + " <em>triệu</em>") + the("fa-layer-group", "Số dự án", d.DuAn.filter(function (x) { return so(x.KeHoach) > 0; }).length + " <em>dự án</em>") +
                the("fa-chart-bar", "Thực hiện năm trước", tr(truoc) + " <em>triệu</em>") + the("fa-chart-line", "Tăng so với " + (S.nam - 1), truoc ? ((tk - truoc) >= 0 ? "+" : "") + pt(tk - truoc, truoc) : "–", "", tk >= truoc ? "is-tot" : "is-xau") + "</div>" +
                '<div class="tct-gat" role="tablist">' + [["da", "Theo dự án"], ["nhom", "Theo nhóm dự án"], ["quy", "Theo quý"], ["tinh", "Theo tỉnh"]].map(function (g) { return '<button type="button" role="tab" data-gat="' + g[0] + '" class="' + (loc.gat === g[0] ? "on" : "") + '">' + g[1] + "</button>"; }).join("") + "</div>" +
                '<div data-gat-o="da"' + (loc.gat === "da" ? "" : ' hidden') + '><div class="tct-khoi"><h3><i class="fas fa-list" aria-hidden="true"></i>Kế hoạch thu theo từng dự án</h3>' +
                '<div class="tct-loc"><input class="tct-o is-tim" data-l="tim" placeholder="Tìm mã, tên dự án…" value="' + E(loc.tim) + '" aria-label="Tìm dự án" />' +
                '<label class="tct-nhan">Nhóm dự án <select class="tct-o" data-l="nhom">' + opt(nhoms) + '</select></label><label class="tct-nhan">Tỉnh/Thành <select class="tct-o" data-l="tinh">' + opt(tinhs) +
                '</select></label><label class="tct-nhan">Phòng phụ trách <select class="tct-o" data-l="phong">' + opt(phongs) + '</select></label></div><div class="tct-cuon" data-bang></div></div></div>' +
                '<div data-gat-o="nhom"' + (loc.gat === "nhom" ? "" : " hidden") + ">" + bangNhom('<i class="fas fa-layer-group" aria-hidden="true"></i>Kế hoạch thu theo nhóm dự án', "Nhóm dự án", nhoms) + "</div>" +
                '<div data-gat-o="quy"' + (loc.gat === "quy" ? "" : " hidden") + ">" + bangNhom('<i class="fas fa-calendar-alt" aria-hidden="true"></i>Kế hoạch thu theo quý', "Quý", quyRows(d)) + "</div>" +
                '<div data-gat-o="tinh"' + (loc.gat === "tinh" ? "" : " hidden") + ">" + bangNhom('<i class="fas fa-map-marker-alt" aria-hidden="true"></i>Kế hoạch thu theo tỉnh/thành', "Tỉnh/Thành", tinhs) + "</div>" +
                '<div class="tct-chan"><span><i class="fas fa-info-circle" aria-hidden="true"></i> ' + (choSua() ? "Sửa ô Quý I – Quý IV rồi bấm «Lưu kế hoạch». Tăng quý tạo / cộng vào đợt «Kế hoạch thu Qx»; giảm chỉ trong phần đợt đó — đợt khác sửa ở Kế hoạch thu dự án." :
                    tt !== "NHAP" ? "Kế hoạch thu năm " + S.nam + " " + (tt === "DUYET" ? "đã duyệt" : "đang chờ duyệt") + " — mở lại để sửa." : "Bạn chỉ có quyền xem kế hoạch thu.") + "</span>" +
                '<span class="tct-nuts"><span class="tct-nhanTT ' + tt + '">' + TT_KH[tt] + "</span>" + nutTT +
                (choSua() ? '<button type="button" class="tct-nut is-chinh" data-kh-luu disabled><i class="fas fa-check" aria-hidden="true"></i>Lưu kế hoạch</button>' : "") + "</span></div>";
            $o.html('<div class="tct">' + h + "</div>");
            ["nhom", "tinh", "phong"].forEach(function (k) { $o.find('[data-l="' + k + '"]').val(loc[k]); });
            veBang();
        }
        function veBang() {
            var d = S.d, q = bo(loc.tim), ds = d.DuAn.filter(function (x) {
                return (!q || bo(x.Ma + " " + x.Ten).indexOf(q) >= 0) && (!loc.nhom || (x.Nhom || "") === loc.nhom) && (!loc.tinh || (x.Tinh || "") === loc.tinh) && (!loc.phong || (x.Phong || "") === loc.phong);
            });
            var sOk = choSua(), h = "", i = 0;
            function o(x, k) {
                var v = sua[x.Id + "|" + k.slice(1)]; v = v == null ? so(x[k]) : v;
                return sOk ? '<input class="tct-o" inputmode="decimal" data-sq="' + x.Id + "|" + k.slice(1) + '" value="' + (v / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + '" aria-label="' + E(x.Ma) + " " + k + '" />' : tr(v);
            }
            ds.forEach(function (x) {
                var c = [1, 2, 3, 4].reduce(function (a, k) { var v = sua[x.Id + "|" + k]; return a + (v == null ? so(x["Q" + k]) : v); }, 0);
                h += "<tr><td class='c'>" + (++i) + "</td><td class='ma'>" + E(x.Ma) + "</td><td class='ten'>" + E(x.Ten) + "</td><td>" + E(x.Nhom || "–") + "</td><td>" + E(x.Tinh || "–") + '</td><td class="s">' + tr(x.GiaTriHD) + "</td>" +
                    ["Q1", "Q2", "Q3", "Q4"].map(function (k) { return '<td class="s">' + o(x, k) + "</td>"; }).join("") + '<td class="s"><b>' + tr(c) + "</b></td><td>" + E(x.Phong || "–") + "</td>" +
                    '<td class="c">' + (x.SoDot ? '<button type="button" class="tct-nut is-nho" data-tct-mo="tt" data-da="' + x.Id + '">' + x.SoDot + " đợt</button>" : "–") + "</td></tr>";
            });
            if (!ds.length) h = '<tr><td colspan="13" class="rong">Không có dữ liệu</td></tr>';
            var tq = [1, 2, 3, 4].map(function (k) { return tong(ds, function (x) { var v = sua[x.Id + "|" + k]; return v == null ? x["Q" + k] : v; }); });
            $o.find("[data-bang]").html('<table class="tct-bang"><thead><tr><th rowspan="2">STT</th><th rowspan="2">Mã dự án</th><th rowspan="2">Tên dự án</th><th rowspan="2">Nhóm dự án</th><th rowspan="2">Tỉnh/Thành</th><th rowspan="2">Giá trị HĐ (tr)</th><th colspan="5">Kế hoạch thu (triệu đồng)</th><th rowspan="2">Phòng phụ trách</th><th rowspan="2">Đợt thu</th></tr><tr><th>Quý I</th><th>Quý II</th><th>Quý III</th><th>Quý IV</th><th>Cả năm</th></tr></thead><tbody>' + h +
                '<tr class="tong"><td colspan="5" class="c">Tổng cộng</td><td class="s">' + tr(tong(ds, function (x) { return x.GiaTriHD; })) + "</td>" + tq.map(function (v) { return '<td class="s">' + tr(v) + "</td>"; }).join("") + '<td class="s">' + tr(tq[0] + tq[1] + tq[2] + tq[3]) + "</td><td colspan='2'></td></tr></tbody></table>");
        }
        function soNhap(s) { var t = String(s || "").trim().replace(/\./g, "").replace(",", "."); if (t === "") return 0; var n = Number(t); return isFinite(n) && n >= 0 ? Math.round(n * 1e6) : NaN; }
        $o.on("click", "[data-gat]", function () { loc.gat = this.getAttribute("data-gat"); $o.find("[data-gat]").removeClass("on").filter(this).addClass("on"); $o.find("[data-gat-o]").attr("hidden", true).filter('[data-gat-o="' + loc.gat + '"]').removeAttr("hidden"); })
          .on("input", '[data-l="tim"]', function () { loc.tim = this.value; clearTimeout(S.hen); S.hen = setTimeout(veBang, 200); })
          .on("change", "select[data-l]", function () { loc[this.getAttribute("data-l")] = this.value; veBang(); })
          .on("change", "input[data-sq]", function () {
              var k = this.getAttribute("data-sq"), p = k.split("|"), x = S.d.DuAn.filter(function (a) { return a.Id === p[0]; })[0], v = soNhap(this.value);
              if (isNaN(v)) { bao("Số tiền không hợp lệ (đơn vị triệu, ≥ 0).", true); this.value = ""; return; }
              if (x && v === so(x["Q" + p[1]])) delete sua[k]; else sua[k] = v;
              $o.find("[data-kh-luu]").prop("disabled", !Object.keys(sua).length); veBang();
          })
          .on("click", "[data-kh-luu]", function () {
              var ds = Object.keys(sua).map(function (k) { var p = k.split("|"); return { DuAnId: p[0], Quy: +p[1], SoTien: sua[k] }; });
              if (!ds.length) return;
              var $b = $(this).prop("disabled", true);
              api("kh-quy", { Nam: S.nam, Ds: ds }).then(function (r) { sua = {}; bao("Đã lưu kế hoạch thu (" + so(r && r.SoDot) + " đợt)."); lamMoi(); }, function (m) { bao(m, true); $b.prop("disabled", false); });
          })
          .on("click", "[data-kh-tt]", function () {
              var l = this.getAttribute("data-kh-tt"), body = { Nam: S.nam };
              if (l === "mokhoa") { var ly = w.prompt ? w.prompt("Lý do mở lại kế hoạch thu năm " + S.nam + ":") : ""; if (!ly) return; body.LyDo = ly; }
              else if (!w.confirm((l === "trinh" ? "Trình duyệt" : "Duyệt") + " kế hoạch thu năm " + S.nam + "?")) return;
              api(l, body).then(function () { bao("Đã cập nhật trạng thái kế hoạch thu."); lamMoi(); }, function (m) { bao(m, true); });
          });
        S.khBoSua = function () { sua = {}; };
        return { ve: ve, loc: loc };
    }

    /* ============================== Tab 3: Thu thực tế ============================== */
    function tt($o) {
        var loc = { tim: "", nhom: "", tinh: "", phong: "", han: "", chiHan: false, mo: {} }, chon = null;
        function ve() {
            var d = S.d, kh = tong(d.Dot, function (x) { return x.SoTien; }), da = tong(d.DuAn, function (x) { return x.DaThu; }), v = d.Viec || {};
            var nhoms = nhom(d.DuAn, "NhomId", "Nhom"), tinhs = nhom(d.DuAn, "TinhId", "Tinh"), phongs = nhom(d.DuAn, "PhongId", "Phong");
            function opt(ds) { return '<option value="">Tất cả</option>' + ds.map(function (p) { return '<option value="' + E(p.ten) + '">' + E(p.ten) + "</option>"; }).join(""); }
            var h = dau("fa-file-invoice-dollar", "Tiến độ Thu thực tế", "Theo từng đợt thu: hạn, trạng thái, hoá đơn GTGT, ngày tiền về") +
                '<div class="tct-kpi">' + the("fa-bullseye", "Kế hoạch thu", tr(kh) + " <em>triệu</em>") + the("fa-coins", "Đã thu thực tế", tr(da) + " <em>triệu</em>", "", "is-tot") + the("fa-chart-bar", "Tỷ lệ thực hiện", pt(da, kh)) +
                the("fa-clock", "Đến hạn thu", (v.DotDenHan || 0) + " đợt · " + tr(v.TienDenHan) + " <em>tr</em>", "", "is-canh", "den") + the("fa-exclamation-triangle", "Quá hạn thu", (v.DotQuaHan || 0) + " đợt · " + tr(v.TienQuaHan) + " <em>tr</em>", "", "is-xau", "qua") +
                the("fa-database", "Còn phải thu", tr(Math.max(0, kh - tong(d.Dot, function (x) { return x.DaThu; }))) + " <em>triệu</em>") + "</div>" +
                '<div class="tct-loc tct-khoi" style="margin:0"><input class="tct-o is-tim" data-l="tim" placeholder="Tìm mã dự án, tên dự án, số HĐ…" value="' + E(loc.tim) + '" aria-label="Tìm" />' +
                '<label class="tct-nhan">Nhóm dự án <select class="tct-o" data-l="nhom">' + opt(nhoms) + '</select></label><label class="tct-nhan">Tỉnh/Thành <select class="tct-o" data-l="tinh">' + opt(tinhs) + "</select></label>" +
                '<label class="tct-nhan">Phòng phụ trách <select class="tct-o" data-l="phong">' + opt(phongs) + '</select></label><label class="tct-nhan">Đến hạn <select class="tct-o" data-l="han"><option value="">Tất cả</option><option value="DENHAN">Đến hạn</option><option value="QUAHAN">Quá hạn</option><option value="CHUA">Chưa đến hạn</option><option value="DATHU">Đã thu</option></select></label>' +
                '<label class="tct-nhan"><input type="checkbox" data-l="chiHan"' + (loc.chiHan ? " checked" : "") + " /> Chỉ hiện đến hạn / quá hạn</label></div>" +
                '<div class="tct-2c"><div class="tct-khoi"><div class="tct-cuon" data-bang></div></div><div class="tct-khoi" data-form></div></div>' +
                '<div class="tct-3">' + bangNhom('<i class="fas fa-layer-group" aria-hidden="true"></i>Thu theo nhóm dự án', "Nhóm dự án", nhoms, true) +
                '<div class="tct-khoi"><h3><i class="fas fa-calendar-alt" aria-hidden="true"></i>Thu theo quý</h3>' + bieuDo(quyRows(d).map(function (r) { return { n: r.ten, kh: r.kh, tt: r.tt }; }), "is-q") + "</div>" +
                bangNhom('<i class="fas fa-map-marker-alt" aria-hidden="true"></i>Thu theo tỉnh/thành', "Tỉnh/Thành", tinhs, true) + "</div>";
            $o.html('<div class="tct">' + h + "</div>");
            ["nhom", "tinh", "phong", "han"].forEach(function (k) { $o.find('[data-l="' + k + '"]').val(loc[k]); });
            veBang(); veForm();
        }
        function veBang() {
            var d = S.d, q = bo(loc.tim), h = "";
            var ds = d.DuAn.filter(function (x) {
                if (loc.nhom && (x.Nhom || "") !== loc.nhom) return false;
                if (loc.tinh && (x.Tinh || "") !== loc.tinh) return false;
                if (loc.phong && (x.Phong || "") !== loc.phong) return false;
                var dots = d.Dot.filter(function (o) { return o.DuAnId === x.Id; });
                if (q && bo(x.Ma + " " + x.Ten + " " + dots.map(function (o) { return (o.SoHopDong || "") + " " + (o.SoHoaDon || ""); }).join(" ")).indexOf(q) < 0) return false;
                if (loc.han && !dots.some(function (o) { return o.TT === loc.han || (loc.han === "DATHU" && o.TT === "DATHU"); })) return false;
                if (loc.chiHan && !dots.some(function (o) { return o.TT === "DENHAN" || o.TT === "QUAHAN"; })) return false;
                return true;
            });
            ds.forEach(function (x) {
                var dots = d.Dot.filter(function (o) { return o.DuAnId === x.Id; }), kh = tong(dots, function (o) { return o.SoTien; }), da = so(x.DaThu), mo = !!loc.mo[x.Id];
                var tl = kh ? Math.min(100, da * 100 / kh) : 0;
                h += '<tr class="cha" data-cha="' + x.Id + '"><td><i class="fas fa-chevron-' + (mo ? "down" : "right") + '" aria-hidden="true"></i> ' + E(x.Ma) + " – " + E(x.Ten) + '</td><td class="c">' + dots.length + ' đợt</td><td class="s">' + tr(kh) + '</td><td colspan="2"><span class="tct-thanh"><span style="width:' + tl + '%"></span></span>' + pt(da, kh) +
                    '</td><td class="s">' + tr(da) + '</td><td class="s">' + tr(Math.max(0, kh - da)) + '</td><td colspan="3"></td></tr>';
                if (mo) dots.forEach(function (o) {
                    var daThu = o.TT === "DATHU";
                    h += '<tr class="con' + (chon && chon.Id === o.Id ? " is-chon" : "") + '"><td>' + E(o.TenDot || ("Đợt " + o.SoDot)) + '</td><td class="c">' + (o.SoDot || "") + '</td><td class="s">' + tr(o.SoTien) + "</td><td class='c " + (o.TT === "QUAHAN" ? "am" : "") + "'>" + ngay(o.Han) +
                        '</td><td class="c"><span class="tct-tt ' + o.TT + '">' + TT_DOT[o.TT] + '</span></td><td class="s">' + tr(o.DaThu) + '</td><td class="s">' + tr(Math.max(0, so(o.SoTien) - so(o.DaThu))) + "</td><td class='c'>" + E(o.SoHoaDon || "–") + "</td><td class='c'>" + ngay(o.NgayThu) + "</td><td class='c'>" +
                        (!daThu && !o.CoPhieu && S.quyen.sua ? '<button type="button" class="tct-nut is-nho is-chinh" data-thu="' + o.Id + '"><i class="fas fa-plus" aria-hidden="true"></i>Thu</button> <button type="button" class="tct-nut is-nho" data-lap-phieu="' + o.Id + '" title="Lập phiếu thu cho đợt này"><i class="fas fa-receipt" aria-hidden="true"></i>Phiếu</button>' : daThu ? '<i class="fas fa-check-circle duong" aria-label="Đã thu"></i>' : "–") + "</td></tr>";
                });
            });
            if (!ds.length) h = '<tr><td colspan="10" class="rong">Không có dữ liệu</td></tr>';
            var kh = tong(d.Dot, function (o) { return o.SoTien; }), da = tong(ds, function (x) { return x.DaThu; });
            $o.find("[data-bang]").html('<table class="tct-bang"><thead><tr><th>Dự án / Đợt thu</th><th>Đợt</th><th>Kế hoạch thu (tr)</th><th>Hạn thu</th><th>Trạng thái</th><th>Đã thu (tr)</th><th>Còn phải thu (tr)</th><th>Hoá đơn GTGT</th><th>Ngày thu</th><th>Thao tác</th></tr></thead><tbody>' + h +
                '<tr class="tong"><td>Tổng cộng</td><td></td><td class="s">' + tr(kh) + '</td><td colspan="2" class="c">' + pt(da, kh) + '</td><td class="s">' + tr(da) + '</td><td class="s">' + tr(Math.max(0, kh - da)) + "</td><td colspan='3'></td></tr></tbody></table>");
        }
        function veForm() {
            var $f = $o.find("[data-form]");
            var dots = S.d.Dot.filter(function (o) { return o.TT !== "DATHU" && !o.CoPhieu; });
            if (!S.quyen.sua) { $f.html('<h3><i class="fas fa-file-invoice-dollar" aria-hidden="true"></i>Nhập thu thực tế</h3><p class="goi text-muted">Bạn chỉ có quyền xem.</p>'); return; }
            var homNay = new Date().toISOString().slice(0, 10);
            var opt = '<option value="">— Chọn đợt thu —</option>' + dots.map(function (o) { var da = S.d.DuAn.filter(function (x) { return x.Id === o.DuAnId; })[0] || {}; return '<option value="' + o.Id + '"' + (chon && chon.Id === o.Id ? " selected" : "") + ">" + E((da.Ma || "") + " – " + (o.TenDot || "Đợt " + o.SoDot) + " (" + tr(o.SoTien) + " tr)") + "</option>"; }).join("");
            $f.html('<h3><i class="fas fa-file-invoice-dollar" aria-hidden="true"></i>Nhập thu thực tế</h3><div class="tct-form">' +
                '<label><span>Dự án / Đợt thu <em>*</em></span><select class="tct-o" data-f="DotId">' + opt + "</select></label>" +
                '<label><span>Số hoá đơn GTGT</span><input class="tct-o" data-f="SoHoaDon" maxlength="50" value="' + E(chon && chon.SoHoaDon || "") + '" /></label>' +
                '<label><span>Ngày hoá đơn</span><input class="tct-o" type="date" data-f="NgayHoaDon" value="' + E(chon && chon.NgayXuatHoaDon ? String(chon.NgayXuatHoaDon).slice(0, 10) : "") + '" /></label>' +
                '<label><span>Ngày thu tiền <em>*</em></span><input class="tct-o" type="date" data-f="NgayThu" value="' + homNay + '" max="' + homNay + '" /></label>' +
                '<label><span>Số tiền thu (tr)</span><input class="tct-o" disabled value="' + (chon ? tr(chon.SoTien) : "") + '" /></label>' +
                '<label><span>Ghi chú</span><input class="tct-o" data-f="GhiChu" maxlength="500" /></label>' +
                '<p class="goi mb-0">Ghi nhận đợt đã thu đủ (ngày tiền về). Thu bằng phiếu thu có định khoản: dùng tab «Phiếu thu» rồi gắn đợt ở Kế hoạch thu dự án.</p>' +
                '<div class="tct-nuts"><button type="button" class="tct-nut" data-f-huy>Huỷ</button><button type="button" class="tct-nut is-chinh" data-f-luu><i class="fas fa-check" aria-hidden="true"></i>Lưu thu</button></div></div>');
            if (w.sbNgayVi) try { w.sbNgayVi($f[0]); } catch (e) { }
        }
        function chonDot(id) { chon = S.d.Dot.filter(function (o) { return o.Id === id; })[0] || null; if (chon) loc.mo[chon.DuAnId] = true; veBang(); veForm(); }
        $o.on("click", "tr.cha", function () { var id = this.getAttribute("data-cha"); loc.mo[id] = !loc.mo[id]; veBang(); })
          .on("click", "[data-thu]", function (e) { e.stopPropagation(); chonDot(this.getAttribute("data-thu")); var f = $o.find("[data-form]")[0]; if (f && f.scrollIntoView) f.scrollIntoView({ block: "nearest", behavior: "smooth" }); })
          .on("change", '[data-f="DotId"]', function () { chonDot(this.value); })
          .on("click", "[data-f-huy]", function () { chon = null; veBang(); veForm(); })
          .on("click", "[data-f-luu]", function () {
              var $f = $o.find("[data-form]"), body = {};
              $f.find("[data-f]").each(function () { body[this.getAttribute("data-f")] = this.value; });
              if (!body.DotId) { bao("Chọn đợt thu.", true); return; }
              if (!body.NgayThu) { bao("Nhập ngày thu tiền.", true); return; }
              var $b = $(this).prop("disabled", true);
              api("da-thu", body).then(function () { chon = null; bao("Đã ghi nhận thu thực tế."); lamMoi(); }, function (m) { bao(m, true); $b.prop("disabled", false); });
          })
          .on("input", '[data-l="tim"]', function () { loc.tim = this.value; clearTimeout(S.hen); S.hen = setTimeout(veBang, 200); })
          .on("change", "select[data-l]", function () { loc[this.getAttribute("data-l")] = this.value; veBang(); })
          .on("change", 'input[data-l="chiHan"]', function () { loc.chiHan = this.checked; veBang(); });
        return { ve: ve, loc: loc, chonDuAn: function (id) { loc.mo = {}; loc.mo[id] = true; } };
    }


    /* ============================== Tab 4: Công nợ phải thu (Đợt C) ==============================
       Mọi đợt còn phải thu của mọi năm (sp_TC_Thu congno): tuổi nợ theo hạn + bước hồ sơ «Theo dõi thu & hồ sơ lưu» (TC_THU_THEODOI).
       Sửa hồ sơ ghi qua /QuanLyThu/TheoDoiThuApi/luu sẵn có (lịch sử + phục hồi ở sổ theo dõi). Sổ theo dõi đầy đủ (đính kèm, lịch chi,
       khoản không gắn đợt, in nhãn) vẫn mở ở nút gạt «Sổ theo dõi thu & hồ sơ lưu». */
    var TUOI = { KH: "Kế hoạch, chưa nghiệm thu", CHUA: "Chưa đến hạn", D30: "Quá hạn 1–30 ngày", D60: "Quá hạn 31–60 ngày", D90: "Quá hạn 61–90 ngày", T90: "Quá hạn trên 90 ngày" };
    var TUOI_LOP = { KH: "CHUA", CHUA: "CHUA", D30: "DENHAN", D60: "QUAHAN", D90: "QUAHAN", T90: "QUAHAN" };
    var BUOC = ["Gửi hồ sơ", "Xuất hoá đơn", "Thu tiền", "Thu hồi bản lưu", "Hoàn tất"];
    function apiTD(lenh, body) {
        return $.ajax({ url: "/QuanLyThu/TheoDoiThuApi/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { if (r && r.IsSuccess) return r.Data; return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                function () { return $.Deferred().reject("Mất kết nối máy chủ.").promise(); });
    }
    function cn($o) {
        var ds = null, loc = { tim: "", phong: "", tuoi: "", buoc: "", mo: {}, gat: "cn" }, chon = null, taiKhoan = null, ifr = false;
        function napCn(ep) { if (ds && !ep) return $.Deferred().resolve(ds).promise(); return api("congno", {}).then(function (d) { ds = d || []; ds.forEach(function (o) { if (o.PhatSinh === false) o.Tuoi = "KH"; }); return ds; }); }   // 16/12: đợt chưa nghiệm thu / chưa đề nghị = kế hoạch, không cộng vào công nợ
        function ve() {
            var t = { tong: 0, n: 0 }; Object.keys(TUOI).forEach(function (k) { t[k] = 0; t["n" + k] = 0; });
            ds.forEach(function (o) { if (o.Tuoi !== "KH") { t.tong += so(o.ConNo); t.n++; } t[o.Tuoi] += so(o.ConNo); t["n" + o.Tuoi]++; });
            var qua = t.D30 + t.D60 + t.D90 + t.T90, phongs = {}, h;
            ds.forEach(function (o) { if (o.Phong) phongs[o.Phong] = 1; });
            h = '<div class="tct-dau"><div class="tct-ten"><span class="tct-ico"><i class="fas fa-hand-holding-usd" aria-hidden="true"></i></span><div><b>Công nợ phải thu</b><small>Đợt đã nghiệm thu, xuất hoá đơn hoặc gửi đề nghị mà chưa thu đủ; đợt mới là kế hoạch để riêng</small></div></div>' +
                '<div class="tct-nuts"><button type="button" class="tct-nut" data-cn-lammoi><i class="fas fa-sync-alt" aria-hidden="true"></i>Làm mới</button><button type="button" class="tct-nut" data-tct-excel><i class="fas fa-file-excel" aria-hidden="true"></i>Xuất Excel</button></div></div>' +
                '<div class="tct-gat" role="tablist"><button type="button" role="tab" data-cn-gat="cn" class="' + (loc.gat === "cn" ? "on" : "") + '">Công nợ theo đợt thu</button><button type="button" role="tab" data-cn-gat="so" class="' + (loc.gat === "so" ? "on" : "") + '">Sổ theo dõi thu &amp; hồ sơ lưu</button></div>' +
                '<div data-cn-o="cn"' + (loc.gat === "cn" ? "" : " hidden") + '>' +
                '<div class="tct-kpi">' + the("fa-database", "Tổng còn phải thu", tr(t.tong) + " <em>triệu</em>", t.n + " đợt", "", "TAT") + the("fa-calendar-alt", "Kế hoạch, chưa nghiệm thu", tr(t.KH) + " <em>tr</em>", t.nKH + " đợt", "", "KH") + the("fa-clock", "Chưa đến hạn", tr(t.CHUA) + " <em>tr</em>", t.nCHUA + " đợt", "", "CHUA") +
                the("fa-exclamation-circle", "Quá hạn 1–30 ngày", tr(t.D30) + " <em>tr</em>", t.nD30 + " đợt", "is-canh", "D30") + the("fa-exclamation-triangle", "Quá hạn 31–90 ngày", tr(t.D60 + t.D90) + " <em>tr</em>", (t.nD60 + t.nD90) + " đợt", "is-xau", "D3190") +
                the("fa-skull-crossbones", "Quá hạn trên 90 ngày", tr(t.T90) + " <em>tr</em>", t.nT90 + " đợt", "is-xau", "T90") + the("fa-percentage", "Tỷ lệ quá hạn", pt(qua, t.tong), "", qua ? "is-xau" : "is-tot") + "</div>" +
                '<div class="tct-loc tct-khoi" style="margin:0"><input class="tct-o is-tim" data-l="tim" placeholder="Tìm dự án, khách hàng, số HĐ, hoá đơn, người phụ trách…" value="' + E(loc.tim) + '" aria-label="Tìm" />' +
                '<label class="tct-nhan">Phòng phụ trách <select class="tct-o" data-l="phong"><option value="">Tất cả</option>' + Object.keys(phongs).sort().map(function (p) { return '<option value="' + E(p) + '">' + E(p) + "</option>"; }).join("") + "</select></label>" +
                '<label class="tct-nhan">Tuổi nợ <select class="tct-o" data-l="tuoi"><option value="">Tất cả</option>' + Object.keys(TUOI).map(function (k) { return '<option value="' + k + '">' + TUOI[k] + "</option>"; }).join("") + '<option value="D3190">Quá hạn 31–90 ngày</option><option value="NO">Đã thành công nợ</option><option value="QUA">Đã quá hạn</option></select></label>' +
                '<label class="tct-nhan">Bước hồ sơ <select class="tct-o" data-l="buoc"><option value="">Tất cả</option><option value="_">Chưa theo dõi</option>' + BUOC.map(function (b) { return '<option value="' + b + '">' + b + "</option>"; }).join("") + "</select></label></div>" +
                '<div class="tct-2c"><div class="tct-khoi"><div class="tct-cuon" data-bang></div></div><div class="tct-khoi" data-ct></div></div></div>' +
                '<div data-cn-o="so"' + (loc.gat === "so" ? "" : " hidden") + '><div data-cn-so></div></div>';
            $o.html('<div class="tct">' + h + "</div>");
            ["phong", "tuoi", "buoc"].forEach(function (k) { $o.find('[data-l="' + k + '"]').val(loc[k]); });
            if (loc.gat === "so") moSo();
            veBang(); veCt();
        }
        function moSo() {
            if (ifr) return; ifr = true;
            $o.find("[data-cn-so]").html('<iframe src="/QuanLyThu/TheoDoiThu?sbembed=1" title="Sổ theo dõi thu & hồ sơ lưu" style="width:100%;border:0;height:calc(100vh - 230px);min-height:640px"></iframe>');
        }
        function khop(o) {
            var q = bo(loc.tim);
            if (q && bo([o.Ma, o.Ten, o.KhachHang, o.SoHopDong, o.SoHoaDon, o.NguoiPhuTrachTen, o.TenDot].join(" ")).indexOf(q) < 0) return false;
            if (loc.phong && (o.Phong || "") !== loc.phong) return false;
            if (loc.tuoi === "QUA" && !quaHan(o)) return false;
            if (loc.tuoi === "NO" && o.Tuoi === "KH") return false;
            if (loc.tuoi === "D3190" && o.Tuoi !== "D60" && o.Tuoi !== "D90") return false;
            if (loc.tuoi && loc.tuoi !== "QUA" && loc.tuoi !== "NO" && loc.tuoi !== "D3190" && o.Tuoi !== loc.tuoi) return false;
            if (loc.buoc === "_" && o.TheoDoiId) return false;
            if (loc.buoc && loc.buoc !== "_" && o.Buoc !== loc.buoc) return false;
            return true;
        }
        function quaHan(o) { return o.Tuoi !== "CHUA" && o.Tuoi !== "KH"; }
        function no(o) { return o.Tuoi === "KH" ? 0 : so(o.ConNo); }
        function veBang() {
            var loc2 = ds.filter(khop), nhomDa = {}, thuTu = [];
            loc2.forEach(function (o) { if (!nhomDa[o.DuAnId]) { nhomDa[o.DuAnId] = { o: o, ds: [] }; thuTu.push(nhomDa[o.DuAnId]); } nhomDa[o.DuAnId].ds.push(o); });
            var h = "";
            thuTu.forEach(function (g) {
                var con = tong(g.ds, no), qua = tong(g.ds.filter(quaHan), function (x) { return x.ConNo; }), mo = loc.mo[g.o.DuAnId] !== false;
                h += '<tr class="cha" data-cn-cha="' + g.o.DuAnId + '"><td colspan="3"><i class="fas fa-chevron-' + (mo ? "down" : "right") + '" aria-hidden="true"></i> ' + E(g.o.Ma) + " – " + E(g.o.Ten) + (g.o.KhachHang ? ' <small class="text-muted">· ' + E(g.o.KhachHang) + "</small>" : "") +
                    '</td><td class="s">' + tr(tong(g.ds, function (x) { return x.SoTien; })) + '</td><td class="s">' + tr(tong(g.ds, function (x) { return x.DaThu; })) + '</td><td class="s"><b>' + tr(con) + '</b></td><td class="s ' + (qua ? "am" : "") + '">' + (qua ? tr(qua) : "–") + '</td><td colspan="3">' + E(g.o.Phong || "") + "</td></tr>";
                if (mo) g.ds.forEach(function (o) {
                    h += '<tr class="con' + (chon && chon.Id === o.Id ? " is-chon" : "") + '" data-cn-dot="' + o.Id + '" tabindex="0"><td>' + E(o.TenDot || ("Đợt " + o.SoDot)) + (o.SoHopDong ? ' <small class="text-muted">HĐ ' + E(o.SoHopDong) + "</small>" : "") + "</td><td class='c " + (quaHan(o) ? "am" : "") + "'>" + ngay(o.Han) +
                        "</td><td class='c'><span class=\"tct-tt " + TUOI_LOP[o.Tuoi] + '">' + (quaHan(o) ? "Quá " + o.SoNgayQua + " ngày" : o.Tuoi === "KH" ? "Chưa nghiệm thu" : "Chưa đến hạn") + '</span></td><td class="s">' + tr(o.SoTien) + '</td><td class="s">' + tr(o.DaThu) + '</td><td class="s">' + (o.Tuoi === "KH" ? "–" : "<b>" + tr(o.ConNo) + "</b>") + "</td><td></td>" +
                        "<td class='c'>" + (o.Buoc ? E(o.Buoc) : '<span class="text-muted">Chưa theo dõi</span>') + "</td><td>" + E(o.NguoiPhuTrachTen || "–") + "</td><td class='c'>" + E(o.SoHoaDon || "–") + "</td></tr>";
                });
            });
            if (!thuTu.length) h = '<tr><td colspan="10" class="rong">Không có dữ liệu</td></tr>';
            var c = tong(loc2, no), q2 = tong(loc2.filter(quaHan), function (x) { return x.ConNo; });
            $o.find("[data-bang]").html('<table class="tct-bang"><thead><tr><th>Dự án / Đợt thu</th><th>Hạn thu</th><th>Tuổi nợ</th><th>Phải thu (tr)</th><th>Đã thu (tr)</th><th>Còn nợ (tr)</th><th>Quá hạn (tr)</th><th>Bước hồ sơ</th><th>Người phụ trách</th><th>Hoá đơn</th></tr></thead><tbody>' + h +
                '<tr class="tong"><td colspan="3">Tổng cộng (' + loc2.length + ' đợt)</td><td class="s">' + tr(tong(loc2, function (x) { return x.SoTien; })) + '</td><td class="s">' + tr(tong(loc2, function (x) { return x.DaThu; })) + '</td><td class="s">' + tr(c) + '</td><td class="s">' + tr(q2) + "</td><td colspan='3'></td></tr></tbody></table>");
        }
        function o2v(s) { return s ? String(s).slice(0, 10) : ""; }
        function veCt() {
            var $c = $o.find("[data-ct]");
            if (!chon) { $c.html('<h3><i class="fas fa-file-invoice" aria-hidden="true"></i>Chi tiết công nợ</h3><p class="goi text-muted">Chọn một đợt thu ở bảng để xem và cập nhật hồ sơ thanh toán.</p>'); return; }
            var o = chon, sua = S.quyen.sua;
            var b = BUOC.indexOf(o.Buoc || ""), buoc = BUOC.map(function (x, i) { return '<span class="tct-tt ' + (o.Buoc && i < b ? "DATHU" : i === b ? "DENHAN" : "CHUA") + '">' + (i + 1) + ". " + x + "</span>"; }).join(" ");
            var tkOpt = '<option value="">— Chọn —</option>' + (taiKhoan || []).map(function (t) { return '<option value="' + t.Id + '">' + E(t.HoTen || t.UserName) + "</option>"; }).join("");
            $c.html('<h3><i class="fas fa-file-invoice" aria-hidden="true"></i>' + E(o.Ma) + " · " + E(o.TenDot || ("Đợt " + o.SoDot)) + "</h3>" +
                '<div class="tct-form">' +
                "<label><span>Khách hàng</span><b>" + E(o.KhachHang || "–") + "</b></label>" +
                "<label><span>" + (o.Tuoi === "KH" ? "Dự kiến thu" : "Còn phải thu") + "</span><b class='" + (quaHan(o) ? "am" : "") + "'>" + tien(o.ConNo) + "</b></label>" +
                "<label><span>Hạn thu</span><b>" + ngay(o.Han) + " · " + TUOI[o.Tuoi] + "</b></label>" +
                "<label><span>Nghiệm thu</span><b>" + ngay(o.NgayNghiemThu) + "</b></label>" +
                '<div style="grid-column:1/-1;display:flex;flex-wrap:wrap;gap:4px">' + buoc + "</div>" +
                (sua ? '<label><span>Người phụ trách</span><select class="tct-o" data-h="NguoiPhuTrachId">' + tkOpt + "</select></label>" +
                    '<label><span>Ngày gửi hồ sơ</span><input class="tct-o" type="date" data-h="NgayGuiHoSo" value="' + o2v(o.NgayGuiHoSo) + '" /></label>' +
                    '<label><span>Số hoá đơn</span><input class="tct-o" data-h="SoHoaDon" maxlength="50" value="' + E(o.SoHoaDon || "") + '" /></label>' +
                    '<label><span>Ngày hoá đơn</span><input class="tct-o" type="date" data-h="NgayXuatHoaDon" value="' + o2v(o.NgayXuatHoaDon) + '" /></label>' +
                    '<label><span>Bản lưu</span><select class="tct-o" data-h="BanLuu"><option value="0">Không cần</option><option value="1">Chờ thu hồi</option><option value="2">Đã thu hồi</option></select></label>' +
                    '<label><span>Việc cần làm</span><input class="tct-o" data-h="ViecCanLam" maxlength="500" value="' + E(o.ViecCanLam || "") + '" /></label>' +
                    '<label><span>Hạn xử lý</span><input class="tct-o" type="date" data-h="HanXuLy" value="' + o2v(o.HanXuLy) + '" /></label>' +
                    '<label><span>Ghi chú</span><input class="tct-o" data-h="GhiChu" maxlength="1000" value="' + E(o.TheoDoiGhiChu || "") + '" /></label>'
                    : "<label><span>Người phụ trách</span><b>" + E(o.NguoiPhuTrachTen || "–") + "</b></label><label><span>Gửi hồ sơ</span><b>" + ngay(o.NgayGuiHoSo) + "</b></label><label><span>Hoá đơn</span><b>" + E(o.SoHoaDon || "–") + "</b></label>") +
                (o.TheoDoiId ? '<p class="goi mb-0"><i class="fas fa-paperclip" aria-hidden="true"></i> ' + (o.SoTep || 0) + " tệp hồ sơ — đính kèm / lịch sử ở «Sổ theo dõi thu &amp; hồ sơ lưu».</p>" : '<p class="goi mb-0">Đợt chưa có dòng theo dõi — Lưu hồ sơ sẽ tạo dòng mới.</p>') +
                '<div class="tct-nuts">' + (sua ? '<button type="button" class="tct-nut is-chinh" data-cn-luu><i class="fas fa-check" aria-hidden="true"></i>Lưu hồ sơ</button>' : "") +
                (!o.CoPhieu && S.quyen.sua ? '<button type="button" class="tct-nut" data-lap-phieu="' + o.Id + '"><i class="fas fa-receipt" aria-hidden="true"></i>Lập phiếu thu</button>' : "") +
                '<button type="button" class="tct-nut" data-cn-tt="' + o.DuAnId + '"><i class="fas fa-file-invoice-dollar" aria-hidden="true"></i>Thu thực tế</button></div></div>');
            $c.find('[data-h="BanLuu"]').val(String(o.BanLuu || 0));
            if (sua) {
                var datTk = function () { var $s = $c.find('[data-h="NguoiPhuTrachId"]'); if (o.NguoiPhuTrachTen) { var x = (taiKhoan || []).filter(function (t) { return (t.HoTen || "") === o.NguoiPhuTrachTen; })[0]; if (x) $s.val(x.Id); } };
                if (taiKhoan) datTk(); else apiTD("chon", {}).then(function (d) { taiKhoan = (d && d.TaiKhoan) || []; if (chon === o) veCt(); }, function () { taiKhoan = []; });
            }
            if (w.sbNgayVi) try { w.sbNgayVi($c[0]); } catch (e) { }
        }
        $o.on("click", "[data-cn-gat]", function () { loc.gat = this.getAttribute("data-cn-gat"); $o.find("[data-cn-gat]").removeClass("on").filter(this).addClass("on"); $o.find("[data-cn-o]").attr("hidden", true).filter('[data-cn-o="' + loc.gat + '"]').removeAttr("hidden"); if (loc.gat === "so") moSo(); })
          .on("click", "[data-cn-lammoi]", function () { chon = null; ifr = false; napCn(true).then(ve, function (m) { bao(m, true); }); })
          .on("click keydown", "[data-tct-bam]", function (e) {
              if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return;
              e.stopImmediatePropagation(); var v = this.getAttribute("data-tct-bam"); loc.tuoi = v === "TAT" ? "" : v; $o.find('[data-l="tuoi"]').val(loc.tuoi); veBang();
          })
          .on("click", "tr.cha[data-cn-cha]", function () { var id = this.getAttribute("data-cn-cha"); loc.mo[id] = loc.mo[id] === false; veBang(); })
          .on("click keydown", "tr[data-cn-dot]", function (e) {
              if (e.type === "keydown" && e.key !== "Enter") return;
              var id = this.getAttribute("data-cn-dot"); chon = ds.filter(function (x) { return x.Id === id; })[0] || null; veBang(); veCt();
          })
          .on("click", "[data-cn-tt]", function () { var t = S.pane.tt; if (t && t.r.chonDuAn) t.r.chonDuAn(this.getAttribute("data-cn-tt")); S.moTab("tt"); if (t && t.da) t.ve(); })
          .on("click", "[data-cn-luu]", function () {
              var o = chon; if (!o) return;
              var body = { Id: o.TheoDoiId || null, DuAnId: o.DuAnId, DotThanhToanId: o.Id, NoiDung: "Thu " + (o.TenDot || ("đợt " + o.SoDot)) + " — " + (o.Ma || ""), KhachHang: o.KhachHang || null, Tinh: o.Tinh || null, TrangThai: 1 };
              $o.find("[data-ct] [data-h]").each(function () { body[this.getAttribute("data-h")] = this.value || null; });
              if (body.NgayGuiHoSo && body.NgayGuiHoSo > new Date().toISOString().slice(0, 10)) { bao("Ngày gửi hồ sơ không được ở tương lai.", true); return; }
              var $b = $(this).prop("disabled", true), giu = o.Id;
              // «luu» ghi đè cả dòng → giữ các trường không có trên khung này từ dòng theo dõi hiện có
              var docCu = o.TheoDoiId ? apiTD("ds", { TrangThai: 0 }).then(function (d) { return (d || []).filter(function (x) { return x.Id === o.TheoDoiId; })[0] || null; }) : $.Deferred().resolve(null).promise();
              docCu.then(function (cu) {
                  if (cu) {
                      body.NoiDung = cu.NoiDung || body.NoiDung; body.SoTien = cu.SoTienNhap; body.NgayThuTien = cu.NgayThuTienNhap; body.SoTienDaThu = cu.SoTienDaThuNhap;
                      body.BaoLanh = cu.BaoLanh; body.NgayThuHoiBanLuu = cu.NgayThuHoiBanLuu; body.TrangThai = cu.TrangThai || 1; body.KhachHang = cu.KhachHangNhap; body.Tinh = cu.Tinh;
                      if (!body.NguoiPhuTrachId) body.NguoiPhuTrachTen = cu.NguoiPhuTrachTen;
                  }
                  return apiTD("luu", body);
              }).then(function () { bao("Đã lưu hồ sơ thanh toán."); ifr = false; return napCn(true); })
                .then(function () { chon = ds.filter(function (x) { return x.Id === giu; })[0] || null; ve(); }, function (m) { if (m) bao(m, true); $b.prop("disabled", false); });
          })
          .on("input", '[data-l="tim"]', function () { loc.tim = this.value; clearTimeout(S.hen); S.hen = setTimeout(veBang, 200); })
          .on("change", "select[data-l]", function () { loc[this.getAttribute("data-l")] = this.value; veBang(); });
        return { ve: ve, nap: napCn };
    }
    function tien(v) { return so(v).toLocaleString("vi-VN") + " đ"; }

    /* ============================== khởi tạo ============================== */
    var DUNG = { tq: tq, kh: kh, tt: tt, cn: cn };
    function khoi($o, ten, opt) {
        opt = opt || {};
        S.quyen.sua = !!opt.sua; S.quyen.duyet = !!opt.duyet; S.moTab = opt.moTab || function () { };
        var r = DUNG[ten]($o), ve = typeof r === "function" ? r : r.ve;
        var p = S.pane[ten] = { $o: $o, r: r, da: false, ve: ve };
        p.tai = function () {
            $o.html('<div class="tct-cho"><i class="fas fa-spinner fa-spin" aria-hidden="true"></i>Đang tải…</div>');
            (ten === "cn" ? r.nap(true) : nap()).then(function () { p.da = true; ve(); }, function (m) { if (m) $o.html('<div class="tct-cho is-loi"><i class="fas fa-exclamation-circle" aria-hidden="true"></i>' + E(m) + "</div>"); });
        };
        $o.on("change", "[data-tct-nam]", function () { S.nam = +this.value; if (S.khBoSua) S.khBoSua(); lamMoi(); })
          .on("click", "[data-tct-lammoi]", function () { lamMoi(); })
          .on("click", "[data-lap-phieu]", function (e) { e.stopPropagation(); if (w.themThongTin) w.themThongTin(this.getAttribute("data-lap-phieu")); })
          .on("click", "[data-tct-excel]", function () { xuatExcel($o, { tq: "TongQuanThu", kh: "KeHoachThu", tt: "ThuThucTe", cn: "CongNoPhaiThu" }[ten]); })
          .on("click", "[data-tct-mo]", function () { var t = this.getAttribute("data-tct-mo"), id = this.getAttribute("data-da"); if (t === "tt" && S.pane.tt && S.pane.tt.r.chonDuAn) S.pane.tt.r.chonDuAn(id); if (t === "kh" && S.pane.kh) { var x = S.d.DuAn.filter(function (a) { return a.Id === id; })[0]; if (x) S.pane.kh.r.loc.tim = x.Ma; } S.moTab(t); if (S.pane[t] && S.pane[t].da) S.pane[t].ve(); })
          .on("click keydown", "[data-tct-bam],[data-tct-viec]", function (e) {
              if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return;
              var v = this.getAttribute("data-tct-bam") || this.getAttribute("data-tct-viec");
              if (v === "phieu") { if (w.themThongTin) w.themThongTin(); return; }
              if (v === "ds") { S.moTab("ds"); return; }
              if (v === "kh") { S.moTab("kh"); return; }
              var t = S.pane.tt; if (t) { t.r.loc.han = v === "den" || v === "tt-den" ? "DENHAN" : v === "qua" || v === "tt-qua" ? "QUAHAN" : ""; t.r.loc.chiHan = false; }
              S.moTab("tt"); if (t && t.da) t.ve();
          });
        p.tai();
        return { tai: function () { if (!p.da) p.tai(); else ve(); } };
    }
    w.SBTcThu = { khoi: khoi };
})(window, window.jQuery);
