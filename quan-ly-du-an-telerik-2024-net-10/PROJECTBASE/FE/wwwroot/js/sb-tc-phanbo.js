/* 12/12/2026 — «Quản lý Tài chính › 01. Tổng quan › Phân bổ chi phí» (SBTcPhanBo.mount(host, {nam})) — màn điều hành kiểu công ty lớn:
   MỘT bảng dự án × tháng cho kế toán · tài chính · ceo · ban giám đốc (quyền Xem dòng SYS_MENU chiphiduan_phanbochiphicontroller, admin bật/tắt).
     · Đầu màn: 4 ô số năm (tổng chi phí vào dự án · nhân công · chi phí chung · trực tiếp + thưởng) + so tháng gần nhất với tháng trước (▲▼).
     · «Cần xử lý» (quản lý theo ngoại lệ): lương chưa vào dự án, chi phí chung chưa phân bổ, tháng chưa khoá / ước tính, dự án vượt kế hoạch,
       dự án có chi phí mà chưa có doanh thu — mỗi mục link sâu về màn gốc.
     · Bảng: dải trạng thái tháng (đã chi khoá · tạm tính · ước tính), lọc thành phần, tìm không dấu, «Chỉ ngoại lệ»; bấm ô → nguồn của ô + link sâu.
   CHỈ ĐỌC — số từ nguồn dùng chung sp_TC_VanHanh_TinhThang (cùng Vận hành tháng / Lời lãi), qua /ChiPhiDuAn/LaiLoApi/pbcp-doc → sp_TC_PhanBoCP.
   Không có lương từng người (chi tiết người ở Sổ lương, quyền riêng). DOCUMENTS/TaiChinh/phanbo_chiphi_tonghop_12-12.sql */
(function (w, $) {
    "use strict";
    if (!$) return;
    var BE = "/ChiPhiDuAn/LaiLoApi/";
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function tien(v) { return Math.round(so(v)).toLocaleString("vi-VN"); }
    function trieu(v) { var n = so(v) / 1e6; return (Math.abs(n) >= 100 ? Math.round(n) : Math.round(n * 10) / 10).toLocaleString("vi-VN"); }
    function ty(v) { return Math.abs(so(v)) >= 1e9 ? (so(v) / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ" : trieu(v) + " tr"; }
    function bdau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function api(ten, body) {
        return $.ajax({ url: BE + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { if (r && r.Success) return r.Result; return $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : "Mất kết nối máy chủ.").promise(); });
    }
    var TP = [["tat", "Tất cả", "fa-layer-group"], ["Nc", "Nhân công", "fa-user-clock"], ["Cpc", "Chi phí chung", "fa-building"], ["Tt", "Trực tiếp", "fa-receipt"], ["Th", "Thưởng", "fa-gift"]];
    var TT = { KHOA: ["Đã chi · khoá", "is-khoa", "fa-lock"], TAMTINH: ["Tạm tính", "is-tam", "fa-hourglass-half"], UOCTINH: ["Ước tính", "is-uoc", "fa-pencil-ruler"] };
    var LK = {
        soLuong: "/Luong/SoLuong?sbph=luong&sheet=cpda",
        vanHanh: "/DashBoardTaiChinh/Index#van-hanh",
        cp: function (id) { return "/ChiPhiDuAn/IndexNew?duAnId=" + encodeURIComponent(id); },
        thuong: function (id) { return "/DashBoardTaiChinh/Index?duan=" + encodeURIComponent(id) + "#tai-chinh-du-an"; }
    };
    var nay = new Date();
    var S = { $r: null, nam: nay.getFullYear(), tp: "tat", tim: "", ngoaiLe: false, seq: 0, d: null, sx: "tong" };
    try { var nho = JSON.parse(localStorage.getItem("sbTcPhanBo") || "{}"); if (nho.tp) S.tp = nho.tp; if (nho.ngoaiLe) S.ngoaiLe = true; } catch (e) { /* bỏ qua */ }
    function luuNho() { try { localStorage.setItem("sbTcPhanBo", JSON.stringify({ tp: S.tp, ngoaiLe: S.ngoaiLe })); } catch (e) { /* bỏ qua */ } }

    function giaTri(o) { if (!o) return 0; return S.tp === "tat" ? so(o.Nc) + so(o.Cpc) + so(o.Tt) + so(o.Th) : so(o[S.tp]); }

    function dsNam() { var o = []; for (var y = nay.getFullYear(); y >= 2024; y--) o.push("<option value='" + y + "'" + (y === S.nam ? " selected" : "") + ">" + y + "</option>"); return o.join(""); }
    function khung() {
        S.$r.html("<div class='tcq tpb'>" +
            "<div class='tcq-dau'><div class='tcq-ten'><span class='tcq-ico'><i class='fas fa-sitemap'></i></span><div><b>Phân bổ chi phí</b>" +
            "<small>Chi phí đã vào từng dự án theo tháng — nhân công · chi phí chung · trực tiếp · thưởng</small></div></div>" +
            "<div class='tcq-phai'><button type='button' class='tcq-nut' data-tpb='tai' title='Tính lại từ dữ liệu mới nhất'><i class='fas fa-sync-alt'></i> Tải lại</button>" +
            "<button type='button' class='tcq-nut' data-tpb='xuat'><i class='fas fa-file-excel'></i> Xuất Excel</button></div></div>" +
            "<div class='tpb-than'><div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp số liệu…</div></div></div>");
    }
    function tai() {
        var my = ++S.seq, y = S.nam;
        S.$r.find(".tpb-than").html("<div class='tcq-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tổng hợp phân bổ chi phí năm " + y + "…</div>");
        api("pbcp-doc", { Nam: y }).done(function (d) { if (my !== S.seq) return; S.d = chuanBi(d || {}); ve(); })
            .fail(function (m) { if (my !== S.seq) return; S.d = null; S.$r.find(".tpb-than").html("<div class='tcq-cho is-loi'><i class='fas fa-exclamation-triangle'></i> " + E(m) + "</div>"); });
    }

    /* gom số: theo dự án × tháng; ngoại lệ từng dự án */
    function chuanBi(d) {
        var da = {}, den = so(d.ThangDen);
        (d.DuAn || []).forEach(function (x) { da[String(x.DuAnId).toLowerCase()] = { id: x.DuAnId, ma: x.Ma || "", ten: x.Ten || "", dv: x.DonVi || "", kh: x.KeHoach == null ? null : so(x.KeHoach), t: {}, tong: {} }; });
        (d.O || []).forEach(function (o) {
            var k = String(o.D).toLowerCase(), x = da[k]; if (!x) return;
            x.t[o.T] = o;
            ["Nc", "Cpc", "Tt", "Th", "Dt", "Gio"].forEach(function (c) { x.tong[c] = so(x.tong[c]) + so(o[c]); });
        });
        var ds = Object.keys(da).map(function (k) { return da[k]; });
        ds.forEach(function (x) {
            x.cp = so(x.tong.Nc) + so(x.tong.Cpc) + so(x.tong.Tt) + so(x.tong.Th);
            x.nl = [];
            if (x.kh != null && x.kh > 0 && x.cp > x.kh) x.nl.push(["vuot", "Vượt kế hoạch " + Math.round((x.cp / x.kh - 1) * 100) + "%"]);
            if (x.kh == null && x.cp >= 5e6) x.nl.push(["khkh", "Chưa có kế hoạch"]);
            if (x.cp >= 5e6 && so(x.tong.Dt) <= 0) x.nl.push(["kdt", "Có chi phí, chưa có doanh thu"]);
        });
        var th = {}; (d.Thang || []).forEach(function (t) { th[t.T] = t; });
        return { goc: d, den: den, ds: ds, th: th };
    }

    function tongThang(m, c) { var s = 0; S.d.ds.forEach(function (x) { var o = x.t[m]; if (o) s += c ? so(o[c]) : so(o.Nc) + so(o.Cpc) + so(o.Tt) + so(o.Th); }); return s; }

    function the(lop, ico, ten, gt, phu, title) {
        return "<div class='tcq-the " + lop + "'" + (title ? " title='" + E(title) + "'" : "") + "><span class='tcq-the-ico'><i class='fas " + ico + "'></i></span><div class='tcq-the-so'><small>" + ten +
            "</small><b>" + gt + "</b>" + (phu ? "<em class='tpb-phu'>" + phu + "</em>" : "") + "</div></div>";
    }
    function thangDu() { return S.nam === nay.getFullYear() ? S.d.den - 1 : S.d.den; }   // tháng đang chạy chưa đủ số → không so / không tính ngoại lệ
    function soSanh(c) {
        var m = thangDu(); if (m < 2) return "";
        var a = tongThang(m, c), b = tongThang(m - 1, c); if (!a && !b) return "";
        var lech = b ? (a - b) / Math.abs(b) * 100 : 100;
        var cls = Math.abs(lech) < 1 ? "is-bang" : lech > 0 ? "is-tang" : "is-giam";
        return "T" + m + ": " + ty(a) + " <span class='tpb-ss " + cls + "'>" + (cls === "is-bang" ? "＝" : (lech > 0 ? "▲" : "▼") + " " + Math.abs(Math.round(lech)) + "%") + "</span> so T" + (m - 1);
    }

    function canXuLy() {
        var d = S.d, th = d.th, nl = [], bench = 0, bT = [], cpcCon = 0, cT = [], uoc = [], tam = [], cpcRong = [], du = thangDu();
        for (var m = 1; m <= du; m++) {
            var t = th[m]; if (!t) continue;
            if (so(t.NcBench) > 0) { bench += so(t.NcBench); bT.push(m); }
            var con = so(t.CpcTong) - so(t.CpcDaPB); if (con > 1000) { cpcCon += con; cT.push(m); }
            if (so(t.SoDongCpc) === 0) cpcRong.push(m);
            if (t.TrangThai === "UOCTINH") uoc.push(m);
            if (t.TrangThai === "TAMTINH") tam.push(m);
        }
        var dsT = function (a) { return a.length > 4 ? "T" + a.slice(0, 3).join(", T") + "… (" + a.length + " tháng)" : "T" + a.join(", T"); };
        if (bench > 0) nl.push(["is-canh", "fa-user-slash", "Lương chưa vào dự án", ty(bench), dsT(bT) + " — nhân sự không có giờ công dự án (bench / nội bộ)", LK.soLuong, "Mở Sổ lương › Lương → chi phí dự án"]);
        if (cpcCon > 0) nl.push(["is-canh", "fa-building", "Chi phí chung chưa phân bổ", ty(cpcCon), dsT(cT) + " — chưa có cơ sở phân bổ", LK.vanHanh, "Mở Vận hành tháng"]);
        if (cpcRong.length) nl.push(["is-canh", "fa-building", "Chưa nhập chi phí chung công ty", cpcRong.length + " tháng", dsT(cpcRong) + " — thuê văn phòng, điện nước, phần mềm… chưa có nên dự án chưa gánh chi phí chung", LK.vanHanh, "Nhập ở Vận hành tháng"]);
        if (uoc.length) nl.push(["is-canh", "fa-pencil-ruler", "Tháng chưa ghi nhận lương → dự án", uoc.length + " tháng", dsT(uoc) + " — số đang là ước tính", LK.soLuong, "Ghi nhận tháng ở Sổ lương"]);
        if (tam.length) nl.push(["", "fa-hourglass-half", "Tháng tạm tính (chưa chi lương)", tam.length + " tháng", dsT(tam) + " — khoá khi chi lương", LK.soLuong, "Mở Sổ lương"]);
        var vuot = d.ds.filter(function (x) { return x.nl.some(function (n) { return n[0] === "vuot"; }); }).length;
        var kdt = d.ds.filter(function (x) { return x.nl.some(function (n) { return n[0] === "kdt"; }); }).length;
        if (vuot) nl.push(["is-xau", "fa-exclamation-circle", "Dự án vượt kế hoạch chi phí", vuot + " dự án", "Chi phí trong năm lớn hơn kế hoạch chi phí mới nhất", "#ngoaile", "Lọc các dự án này"]);
        if (kdt) nl.push(["is-canh", "fa-file-invoice-dollar", "Có chi phí, chưa có doanh thu", kdt + " dự án", "Chi phí ≥ 5 triệu trong năm nhưng chưa ghi nghiệm thu / thực thu", "#ngoaile", "Lọc các dự án này"]);
        if (!nl.length) return "<div class='tpb-on'><i class='fas fa-check-circle'></i> Không có ngoại lệ — mọi tháng đã ghi nhận, chi phí chung đã phân bổ, không dự án vượt kế hoạch.</div>";
        return "<div class='tpb-nl'>" + nl.map(function (n) {
            var noi = n[5].charAt(0) === "#";
            return "<a class='tpb-nlo " + n[0] + "' href='" + (noi ? "javascript:void(0)" : n[5]) + "'" + (noi ? " data-tpb='ngoaile'" : "") + " title='" + E(n[6]) + "'>" +
                "<i class='fas " + n[1] + "'></i><span><b>" + E(n[2]) + " <em>" + E(n[3]) + "</em></b><small>" + E(n[4]) + "</small></span><i class='fas fa-chevron-right tpb-di'></i></a>";
        }).join("") + "</div>";
    }

    function ve() {
        var d = S.d; if (!d) return;
        var tong = { Nc: 0, Cpc: 0, Tt: 0, Th: 0 };
        d.ds.forEach(function (x) { Object.keys(tong).forEach(function (c) { tong[c] += so(x.tong[c]); }); });
        var tat = tong.Nc + tong.Cpc + tong.Tt + tong.Th, pt = function (v) { return tat ? Math.round(v / tat * 100) + "% tổng" : ""; };
        var h = "<div class='tcq-kpi tpb-kpi'>" +
            the("is-ln", "fa-sitemap", "Tổng chi phí vào dự án · năm " + S.nam, ty(tat), soSanh(null), d.ds.length + " dự án có chi phí") +
            the("is-chi", "fa-user-clock", "Nhân công (lương → dự án)", ty(tong.Nc), pt(tong.Nc) + (soSanh("Nc") ? " · " + soSanh("Nc") : "")) +
            the("is-tl", "fa-building", "Chi phí chung đã phân bổ", ty(tong.Cpc), pt(tong.Cpc) + " · cách chia: " + ({ GIO: "giờ công", NHANCONG: "chi phí nhân công", DOANHTHU: "doanh thu" }[d.goc.CachPhanBo] || "giờ công")) +
            the("is-thu", "fa-receipt", "Trực tiếp + thưởng dự án", ty(tong.Tt + tong.Th), "trực tiếp " + ty(tong.Tt) + " · thưởng đã chốt " + ty(tong.Th)) + "</div>" +
            "<section class='tcq-khoi tpb-khoi'><header><b><i class='fas fa-bell'></i> Cần xử lý <em>— quản lý theo ngoại lệ, bấm để mở chỗ xử lý</em></b></header>" + canXuLy() + "</section>" +
            "<section class='tcq-khoi tpb-khoi'><header><b><i class='fas fa-table'></i> Dự án × tháng <em>— đơn vị: triệu đồng · bấm ô xem nguồn</em></b></header>" +
            "<div class='tcq-loc tpb-loc'><div class='lc-switch' role='tablist' aria-label='Thành phần'>" +
            TP.map(function (t) { return "<button type='button' role='tab' data-tpb-tp='" + t[0] + "' class='" + (S.tp === t[0] ? "active" : "") + "'><i class='fas " + t[2] + " mr-1'></i>" + t[1] + "</button>"; }).join("") +
            "</div><input type='search' class='tcq-o tpb-tim' placeholder='Tìm mã / tên dự án / đơn vị…' value='" + E(S.tim) + "' aria-label='Tìm dự án'>" +
            "<label class='tcq-nhan tpb-chk'><input type='checkbox' data-tpb='chingoaile'" + (S.ngoaiLe ? " checked" : "") + "> Chỉ dự án có ngoại lệ</label>" +
            "<label class='tcq-nhan'>Năm:<select class='tcq-o' data-tpb='nam'>" + dsNam() + "</select></label></div>" +
            "<div class='tpb-bang'></div></section>";
        S.$r.find(".tpb-than").html(h);
        veBang();
    }

    function veBang() {
        var d = S.d, q = bdau(S.tim);
        var ds = d.ds.filter(function (x) {
            if (S.ngoaiLe && !x.nl.length) return false;
            if (q && bdau(x.ma + " " + x.ten + " " + x.dv).indexOf(q) < 0) return false;
            return S.tp === "tat" ? x.cp !== 0 : so(x.tong[S.tp]) !== 0;
        }).map(function (x) { x._g = S.tp === "tat" ? x.cp : so(x.tong[S.tp]); return x; })
            .sort(function (a, b) { return S.sx === "nl" ? (b.nl.length - a.nl.length) || (b._g - a._g) : b._g - a._g; });
        var qr = w.SBChamNhanh && typeof w.SBChamNhanh.qrNho === "function";
        var dau = "<tr><th>#</th><th class='tpb-da'>Dự án <small>" + ds.length + " dự án</small></th>";
        var dai = "<tr class='tpb-dai'><th></th><th class='tpb-da'><small>Trạng thái tháng</small></th>";
        for (var m = 1; m <= 12; m++) {
            var t = d.th[m], tt = m > d.den ? null : TT[(t || {}).TrangThai] || TT.UOCTINH;
            dau += "<th class='tpb-th" + (m > d.den ? " is-sau" : "") + "'>T" + m + "</th>";
            dai += "<th class='tpb-th'>" + (tt ? "<span class='tpb-tt " + tt[1] + "' title='T" + m + ": " + E(tt[0]) + (t && so(t.SoTamTinh) ? " · " + so(t.SoTamTinh) + " người tạm tính" : "") + "'><i class='fas " + tt[2] + "'></i></span>" : "") + "</th>";
        }
        dau += "<th class='tpb-tong'>Cả năm</th><th>Kế hoạch</th><th>% KH</th><th class='tpb-nlc'>Ngoại lệ</th></tr>";
        dai += "<th></th><th></th><th></th><th></th></tr>";
        var tongCot = {}, tongNam = 0, tongKh = 0;
        var than = ds.map(function (x, i) {
            var r = "<tr data-da='" + E(x.id) + "'><td>" + (i + 1) + "</td><td class='tpb-da'><div class='tpb-dat'>" + (qr ? "<span class='tpb-qr'>" + w.SBChamNhanh.qrNho(x.id) + "</span>" : "") +
                "<a href='" + LK.cp(x.id) + "' title='Mở Chi phí dự án'><b>" + (window.SBDuAnAnh ? SBDuAnAnh.html(x.id, x.ma, { kieu: "phu", ten: x.ten }) : "") + E(x.ma || "—") + "</b><small>" + E(x.ten) + (x.dv ? " · " + E(x.dv) : "") + "</small></a></div></td>";
            for (var m = 1; m <= 12; m++) {
                var o = x.t[m], v = giaTri(o);
                tongCot[m] = so(tongCot[m]) + v;
                r += "<td class='tpb-o" + (v ? " is-co" : "") + (m > d.den ? " is-sau" : "") + "'" + (v ? " data-th='" + m + "' tabindex='0' title='T" + m + ": " + tien(v) + " đ — bấm xem nguồn'" : "") + ">" + (v ? trieu(v) : "") + "</td>";
            }
            tongNam += x._g; if (x.kh) tongKh += x.kh;
            var pk = x.kh ? Math.round(x.cp / x.kh * 100) : null;
            r += "<td class='tpb-tong'><b>" + trieu(x._g) + "</b></td><td>" + (x.kh == null ? "<small>—</small>" : trieu(x.kh)) + "</td>" +
                "<td class='" + (pk != null && pk > 100 ? "is-xau" : pk != null && pk >= 85 ? "is-canh" : "") + "'>" + (pk == null ? "" : pk + "%") + "</td>" +
                "<td class='tpb-nlc'>" + x.nl.map(function (n) { return "<span class='tpb-chip is-" + n[0] + "'>" + E(n[1]) + "</span>"; }).join("") + "</td></tr>";
            return r;
        }).join("");
        if (!ds.length) than = "<tr><td colspan='18' class='tcq-rong'>" + (S.d.ds.length ? "Không có dự án khớp bộ lọc." : "Không có dữ liệu chi phí phân bổ năm " + S.nam + ".") + "</td></tr>";
        var chan = "<tr><td></td><td class='tpb-da'>Tổng " + (S.tp === "tat" ? "" : TP.filter(function (t) { return t[0] === S.tp; })[0][1].toLowerCase()) + "</td>";
        for (var k = 1; k <= 12; k++) chan += "<td>" + (tongCot[k] ? trieu(tongCot[k]) : "") + "</td>";
        chan += "<td class='tpb-tong'>" + trieu(tongNam) + "</td><td>" + (tongKh ? trieu(tongKh) : "") + "</td><td></td><td></td></tr>";
        if (S.tp === "tat" || S.tp === "Nc") {
            chan += "<tr class='tpb-bench'><td></td><td class='tpb-da' title='Lương nhân sự trong tháng không có giờ công dự án — chưa tính vào dự án nào'><a href='" + LK.soLuong + "'>Lương chưa vào dự án <i class='fas fa-external-link-alt'></i></a></td>";
            var bt = 0;
            for (var n = 1; n <= 12; n++) { var b = so((d.th[n] || {}).NcBench); bt += b; chan += "<td>" + (b ? trieu(b) : "") + "</td>"; }
            chan += "<td class='tpb-tong'>" + trieu(bt) + "</td><td></td><td></td><td></td></tr>";
        }
        S.$r.find(".tpb-bang").html("<div class='tcq-bang-cuon tpb-cuon'><table class='tcq-bang tpb-t'><thead>" + dau + dai + "</thead><tbody>" + than + "</tbody><tfoot>" + chan + "</tfoot></table></div>" +
            "<div class='tpb-chu'><span><span class='tpb-tt is-khoa'><i class='fas fa-lock'></i></span> Đã chi lương · khoá</span><span><span class='tpb-tt is-tam'><i class='fas fa-hourglass-half'></i></span> Tạm tính (chưa chi)</span>" +
            "<span><span class='tpb-tt is-uoc'><i class='fas fa-pencil-ruler'></i></span> Ước tính (chưa ghi nhận)</span><span>Số cùng nguồn Vận hành tháng · Lời lãi · P&amp;L — tính lúc " + E(String(d.goc.LucTinh || "").replace("T", " ").slice(0, 16)) + "</span></div>");
    }

    function hop(x, m) {
        var o = x.t[m] || {}, t = S.d.th[m] || {}, tt = TT[t.TrangThai] || TT.UOCTINH;
        var dong = [["Nhân công (lương → dự án)", o.Nc, so(o.Gio) ? so(o.Gio).toLocaleString("vi-VN") + " giờ công" : "", LK.soLuong, "Sổ lương"],
            ["Chi phí chung đã phân bổ", o.Cpc, "chia theo " + ({ GIO: "giờ công", NHANCONG: "chi phí nhân công", DOANHTHU: "doanh thu" }[S.d.goc.CachPhanBo] || "giờ công"), LK.vanHanh, "Vận hành tháng"],
            ["Chi phí trực tiếp", o.Tt, "phiếu chi, đề nghị thanh toán, định kỳ…", LK.cp(x.id), "Chi phí dự án"],
            ["Thưởng dự án đã chốt", o.Th, "", LK.thuong(x.id), "Tài chính dự án"]];
        var tong = so(o.Nc) + so(o.Cpc) + so(o.Tt) + so(o.Th);
        var $h = $("<div class='tcq-nen tpb-nen'><div class='tcq-hop' role='dialog' aria-modal='true' aria-label='Nguồn chi phí'><header><b><i class='fas fa-sitemap'></i> " + E(x.ma) + " · T" + m + "/" + S.nam +
            "</b><button type='button' class='tcq-x' aria-label='Đóng'>✕</button></header><div class='tcq-hop-than'><p class='tln-chu'>" + E(x.ten) + "</p>" +
            "<p><span class='tcq-nhanTT " + (tt[1] === "is-khoa" ? "is-chot" : tt[1] === "is-tam" ? "is-trinh" : "is-nhap") + "'><i class='fas " + tt[2] + " mr-1'></i>" + E(tt[0]) + "</span></p>" +
            "<table class='tcq-bang tpb-ct'><tbody>" + dong.map(function (r) {
                return "<tr><td><b>" + r[0] + "</b>" + (r[2] ? "<small>" + E(r[2]) + "</small>" : "") + "</td><td>" + tien(r[1]) + "</td><td><a href='" + r[3] + "' title='Mở " + r[4] + "'>" + r[4] + " <i class='fas fa-external-link-alt'></i></a></td></tr>";
            }).join("") + "</tbody><tfoot><tr><td>Tổng chi phí vào dự án</td><td>" + tien(tong) + "</td><td></td></tr>" +
            (so(o.Dt) ? "<tr><td>Doanh thu tháng</td><td>" + tien(o.Dt) + "</td><td></td></tr>" : "") + "</tfoot></table></div>" +
            "<footer><button type='button' class='tcq-nut tcq-x2'>Đóng</button></footer></div></div>").appendTo("body");
        var dong2 = function () { $h.remove(); $(document).off("keydown.tpbhop"); };
        $h.on("click", ".tcq-x, .tcq-x2", dong2).on("click", function (e) { if (e.target === $h[0]) dong2(); });
        $(document).on("keydown.tpbhop", function (e) { if (e.key === "Escape") dong2(); });
        $h.find(".tcq-x").trigger("focus");
    }

    function xuat() {
        var d = S.d; if (!d) return;
        var hang = [["Mã dự án", "Tên dự án", "Đơn vị", "Thành phần"].concat([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(function (m) { return "T" + m; })).concat(["Cả năm", "Kế hoạch"])];
        d.ds.forEach(function (x) {
            [["Nc", "Nhân công"], ["Cpc", "Chi phí chung"], ["Tt", "Trực tiếp"], ["Th", "Thưởng"]].forEach(function (c) {
                if (!so(x.tong[c[0]])) return;
                var r = [x.ma, x.ten, x.dv, c[1]];
                for (var m = 1; m <= 12; m++) r.push(so((x.t[m] || {})[c[0]]));
                r.push(so(x.tong[c[0]])); r.push(c[0] === "Nc" && x.kh != null ? x.kh : ""); hang.push(r);
            });
        });
        var b = ["", "Lương chưa vào dự án", "", "Nhân công"]; for (var m = 1; m <= 12; m++) b.push(so((d.th[m] || {}).NcBench)); hang.push(b);
        var ten = "PhanBoChiPhi_" + S.nam + ".xlsx";
        var lam = function () { var ws = w.XLSX.utils.aoa_to_sheet(hang), wb = w.XLSX.utils.book_new(); w.XLSX.utils.book_append_sheet(wb, ws, "Phân bổ " + S.nam); w.XLSX.writeFile(wb, ten); };
        if (w.XLSX) return lam();
        $.ajax({ url: "/lib/sheetjs/xlsx.full.min.js", dataType: "script", cache: true }).done(lam).fail(function () { alert("Không tải được thư viện xuất Excel."); });
    }

    function gan() {
        S.$r.on("click", "[data-tpb='tai']", tai)
            .on("click", "[data-tpb='xuat']", xuat)
            .on("change", "select[data-tpb='nam']", function () { S.nam = +this.value || S.nam; history.replaceState(null, "", location.pathname + "?nam=" + S.nam); tai(); })
            .on("click", "[data-tpb-tp]", function () { S.tp = $(this).attr("data-tpb-tp"); luuNho(); S.$r.find("[data-tpb-tp]").removeClass("active"); $(this).addClass("active"); veBang(); })
            .on("input", ".tpb-tim", function () { S.tim = this.value; veBang(); })
            .on("change", "[data-tpb='chingoaile']", function () { S.ngoaiLe = this.checked; luuNho(); veBang(); })
            .on("click", "a[data-tpb='ngoaile']", function () { S.ngoaiLe = true; S.sx = "nl"; luuNho(); S.$r.find("[data-tpb='chingoaile']").prop("checked", true); veBang(); var t = S.$r.find(".tpb-bang")[0]; if (t) t.scrollIntoView({ behavior: "smooth", block: "start" }); })
            .on("click keydown", "td.tpb-o[data-th]", function (e) {
                if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return;
                e.preventDefault();
                var id = String($(this).closest("tr").attr("data-da")).toLowerCase(), x = S.d.ds.filter(function (z) { return String(z.id).toLowerCase() === id; })[0];
                if (x) hop(x, +$(this).attr("data-th"));
            });
    }

    w.SBTcPhanBo = {
        mount: function (host, o) {
            S.$r = $(host); if (!S.$r.length) return;
            if (o && o.nam) S.nam = o.nam;
            khung(); gan(); tai();
        }
    };
})(window, window.jQuery);
