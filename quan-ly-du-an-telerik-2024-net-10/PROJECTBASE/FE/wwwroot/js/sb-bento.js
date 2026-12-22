/* =====================================================================================================
   sb-bento.js (06/12/2026 — Giai đoạn 3, kế hoạch DOCUMENTS/KeHoach_NangCap_ERP_06-12.md mục 6.1 «Bento Dashboard»)
   Tab «Điều hành» ở Trang chủ (Views/NghiepVu/XuLyCongViec/Index.cshtml, ?tab=dieuhanh) — CHỈ ĐỌC, chỉ dùng endpoint sẵn có:
     - POST /ChiPhiDuAn/LaiLoApi/dh-tonghop  (sp_DUAN_DieuHanhTaiChinh — nguồn chung với Dashboard tài chính › Điều hành)
         · kỳ = tháng chọn  → Doanh thu / Chi phí / Lãi lỗ tháng / Phải thu lũy kế / nhắc việc đỏ
         · 6 tháng tới tháng chọn → cột Lãi/lỗ theo tháng (doanh thu ghi nhận − chi phí)
     - POST /ChiPhiDuAn/LaiLoApi/khcp-ds     (sp_DUAN_KHCP_TheoDoi) → dự án theo tình trạng chi phí + cảnh báo vượt/sắp vượt
     - POST /ChamCongNhanVien/ChamNhanhApi/hn-tongquan (sp_CL_CHAMNHANH, chỉ đọc) → nhân sự hôm nay + thời vụ theo dự án + tự khai chờ duyệt
     - GET  /ThongKeSoGioCong/GetCanhBaoDuyet (bộ đếm «Chờ tôi duyệt» của header)
   Quyền: BE quyết (cùng quyền màn gốc, không quyền mới). Ô lỗi/thiếu quyền → ẩn; ô được phép mà rỗng → «Không có dữ liệu».
   Mọi ô bấm được → màn liên quan. Số tabular-nums, màu theo biến theme, thẻ trắng viền 1px bo 10px, khe 10px, lấp đầy cách chân 26px, điện thoại 1 cột.
   API: SBBento.mount(el)  ·  SBBento.tai()
   ===================================================================================================== */
(function ($, w, d) {
    "use strict";
    if (w.SBBento) return;

    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function so(v) { var n = +v; return isFinite(n) ? n : 0; }
    function tien(v) { return v == null || v === "" ? "—" : Math.round(so(v)).toLocaleString("vi-VN"); }
    function gon(v) {
        if (v == null || v === "") return "—"; var a = Math.abs(so(v)), s = so(v) < 0 ? "−" : "";
        return a >= 1e9 ? s + (a / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ"
            : a >= 1e6 ? s + (a / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr"
            : s + Math.round(a).toLocaleString("vi-VN");
    }
    function hai(n) { return ("0" + n).slice(-2); }
    function isoNgay(dt) { return dt.getFullYear() + "-" + hai(dt.getMonth() + 1) + "-" + hai(dt.getDate()); }
    function homNay() { return isoNgay(new Date()); }

    function lai(url, body, kieu) {   // kieu: "lailo" (Success/Result) | "cn" (IsSuccess/Data)
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(body || {}), dataType: "json", global: false })
            .then(function (r) {
                var okk = kieu === "cn" ? r && r.IsSuccess : r && r.Success;
                if (okk) return kieu === "cn" ? r.Data : r.Result;
                return $.Deferred().reject((r && r.Message) || "Không đọc được dữ liệu.").promise();
            }, function () { return $.Deferred().reject("Không kết nối được máy chủ.").promise(); });
    }
    // luôn «xong» (lỗi → {loi}) để $.when không dừng ở ô đầu tiên lỗi
    function em(p) { return p.then(function (x) { return { ok: true, d: x }; }, function (m) { return $.Deferred().resolve({ ok: false, loi: m }).promise(); }); }

    /* ---------- bố cục: 3 hàng, mỗi ô có trọng số; ô ẩn → ô còn lại chia lại 12 cột ---------- */
    var HANG = [
        [["lailo", 6], ["doanhthu", 2], ["chiphi", 2], ["phaithu", 2]],
        [["tinhtrang", 7], ["canhbao", 5]],
        [["nhansu", 3], ["thoivu", 5], ["duyet", 4]]
    ];
    var TT = {   // trùng nhãn sb-khcp.js
        VUOT: ["Vượt kế hoạch", "bad"], PS_KHONG_KH: ["Phát sinh chưa có KH", "bad"], SAP_VUOT: ["Sắp vượt (≥ 80%)", "warn"],
        TRONG_NS: ["Trong ngân sách", "ok"], CHUA_PS: ["Có KH · chưa phát sinh", "mute"], CHUA_KH: ["Chưa có kế hoạch", "mute"]
    };

    var S = { $r: null, thang: homNay().slice(0, 7), seq: 0, kq: {}, hang: HANG, gon: false };
    /* 12/12/2026 khuya — chủ dự án «Gộp (Điều hành) vào Ban Giám đốc»: trang Tổng quan (/Home/DashboardTong, nhúng trong Trang chủ) gắn Bento
       với mount(el, { bo: [ô bỏ], gon: true }) — bỏ hàng tài chính (đã có ở Tổng quan / tab Tài chính), không đầu trang, không tự lấp đáy.
       Trong khung nhúng: chuyển trang / mở tab Trang chủ đi qua cửa sổ chính (T). */
    var T = w; try { if (w.top !== w && w.top.location.host === w.location.host) T = w.top; } catch (e) { }

    function khung() {
        S.$r.html(
            "<div class='sbbt' aria-live='polite'>" +
            "<div class='sbbt-dau'>" +
            "<b class='sbbt-tieude'><i class='fas fa-th-large' aria-hidden='true'></i> Tổng quan</b>" +
            "<label class='sbbt-ky'><span>Kỳ</span><input type='month' class='form-control sbbt-thang' aria-label='Tháng' value='" + E(S.thang) + "' max='" + homNay().slice(0, 7) + "'></label>" +
            "<label class='sbbt-ky sbbt-dv' hidden title='Đơn vị làm việc — số liệu theo đơn vị đang chọn (đổi đơn vị = đổi đơn vị làm việc của tài khoản)'><span>Đơn vị</span><select class='form-control sbbt-donvi' aria-label='Đơn vị'></select></label>" +
            "<button type='button' class='btn btn-light sbbt-nap' title='Tải lại số liệu' aria-label='Tải lại số liệu'><i class='fas fa-sync-alt' aria-hidden='true'></i></button>" +
            "<button type='button' class='btn btn-light sbbt-xuat' title='Xuất số liệu đang xem ra Excel'><i class='fas fa-file-excel' aria-hidden='true'></i><span>Xuất</span></button>" +
            "<a class='btn btn-light sbbt-tc' href='/DashBoardTaiChinh#dieu-hanh' title='Mở Dashboard tài chính › Điều hành'><i class='fas fa-chart-line' aria-hidden='true'></i><span>Dashboard tài chính</span></a>" +
            "</div>" +
            "<p class='sbbt-ghi'>Số liệu chỉ đọc, cùng nguồn với Dashboard tài chính (Điều hành), Kế hoạch chi phí ↔ thực tế và Chấm công nhanh. Bấm vào ô để mở màn liên quan.</p>" +
            "<div class='sbbt-luoi'>" + S.hang.map(function (h) { return h.map(function (o) { return "<section class='sbbt-o' data-o='" + o[0] + "' data-w='" + o[1] + "'><div class='sbbt-cho'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</div></section>"; }).join(""); }).join("") +
            "<div class='sbbt-trong' hidden><i class='far fa-folder-open' aria-hidden='true'></i><span>Không có dữ liệu điều hành trong phạm vi quyền của bạn.</span></div></div>" +
            "</div>");
        S.$r.on("change", ".sbbt-thang", function () { var v = this.value; if (/^\d{4}-\d{2}$/.test(v) && v !== S.thang) { S.thang = v; tai(); } });
        S.$r.on("click", ".sbbt-nap", function () { tai(); });
        S.$r.on("click", ".sbbt-xuat", xuat);
        S.$r.on("change", ".sbbt-donvi", function () {   // 06/12: đổi đơn vị làm việc (endpoint sẵn có, RLS lọc theo đơn vị đang chọn) rồi quay lại tab Điều hành
            var id = this.value, sel = this; if (!id) return;
            sel.disabled = true;
            $.post("/TaiKhoan/ChuyenDonVi", { donViId: id }).done(function (r) {
                if (r && r.IsSuccess) { try { Object.keys(sessionStorage).forEach(function (k) { if (k.indexOf("sbkDonVi:") === 0) sessionStorage.removeItem(k); }); } catch (e) { } location.href = "/?tab=dieuhanh"; return; }
                sel.disabled = false; (w.showErrorNotify || alert)(r && r.Message ? r.Message : "Không chuyển được đơn vị");
            }).fail(function () { sel.disabled = false; (w.showErrorNotify || alert)("Không chuyển được đơn vị"); });
        });
        napDonVi();
        S.$r.on("click keydown", "[data-di]", function (e) {
            if (e.type === "keydown" && (e.target !== this || this.tagName === "BUTTON" || (e.key !== "Enter" && e.key !== " "))) return;
            if ($(e.target).closest("a[href]").length && !$(e.target).closest("a[href]").is(this)) return;
            e.preventDefault(); e.stopPropagation();
            di(this.getAttribute("data-di"), this);
        });
    }

    /* ---------- đi tới màn liên quan ---------- */
    function napJs(ten, url) { return w[ten] ? $.Deferred().resolve().promise() : $.ajax({ url: url, dataType: "script", cache: true }); }
    function di(k, el) {
        var a = el.getAttribute("data-a") || "";
        if (k === "url") { T.location.href = a; return; }
        if (k === "home") {   // 09/12: inbox phê duyệt gộp về Trang chủ › «Đang chờ bạn»
            if (T.sbHomeTabMo) T.sbHomeTabMo("home", true); else if (T !== w) { T.location.href = "/?tab=home"; return; }
            try { T.scrollTo({ top: 0, behavior: "smooth" }); } catch (e) { T.scrollTo(0, 0); }
            setTimeout(function () { var c = T.document.getElementById("sbhtCho"); if (c && c.scrollIntoView) c.scrollIntoView({ block: "center", behavior: "smooth" }); }, 300);
            return;
        }
        if (k === "duanco") {   // 14/12 Workforce Đợt F: «Dự án có cờ» (sb-duan-suckhoe.js)
            if (!w.SBSucKhoe) $("<link rel='stylesheet' href='/css/sb-duan-suckhoe.css?v=1414wff'>").appendTo("head");
            napJs("SBSucKhoe", "/js/sb-duan-suckhoe.js?v=1414wff").done(function () { if (w.SBSucKhoe) w.SBSucKhoe.duAnCo(); }); return;
        }
        if (k === "khcp") { napJs("SBKhcp", "/js/sb-khcp.js").done(function () { if (w.SBKhcp) w.SBKhcp.mo({ tinhTrang: a }); }); return; }
        if (k === "khcp-da") { napJs("SBKhcp", "/js/sb-khcp.js").done(function () { if (w.SBKhcp) w.SBKhcp.moDuAn(a, el.getAttribute("data-t") || ""); }); return; }
        if (k === "chamcong") {
            var tab = T.document.querySelector("#sbHeroTabs [data-htab=chamcong]");
            if (tab && !tab.hidden && T.sbHomeTabMo) { T.sbHomeTabMo("chamcong", true); T.scrollTo({ top: 0, behavior: "smooth" }); return; }
            if (w.SBChamNhanh) w.SBChamNhanh.mo({ tab: "tq" }); else if (T !== w) T.location.href = "/ChamCongNhanVien"; return;
        }
        if (k === "thoivu") { if (w.SBChamNhanh) w.SBChamNhanh.mo({ duAnId: a, tab: el.getAttribute("data-t") || "dd" }); else T.location.href = "/ChamCongNhanVien"; return; }
        // 06/12 khuya — dự án có người chấm công tuần này mà chưa báo cáo → bảng «Báo cáo dự án — tổng hợp» lọc sẵn
        if (k === "baocao") { napJs("SBDaXem", "/js/sb-duan-xem.js?v=1313av").done(function () { if (w.SBDaXem && w.SBDaXem.chonBaoCao) w.SBDaXem.chonBaoCao({ loc: "CCCHUA" }); }); return; }
        if (k === "duyet") { var t = T.document.getElementById("sbApprovalTrigger"); if (t && t.offsetParent) { t.click(); return; } T.location.href = a || "/"; }
    }

    /* ---------- tải ---------- */
    function tai() {
        var my = ++S.seq, y = +S.thang.slice(0, 4), m = +S.thang.slice(5, 7);
        var dau = new Date(y, m - 1, 1), cuoi = new Date(y, m, 0), dau6 = new Date(y, m - 6, 1);
        S.$r.find(".sbbt-o").prop("hidden", false).html("<div class='sbbt-cho'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</div>");
        S.$r.find(".sbbt-trong").prop("hidden", true);
        S.kq = {};
        chia();
        var api = "/ChiPhiDuAn/LaiLoApi/", cn = "/ChamCongNhanVien/ChamNhanhApi/";
        var pThang = em(lai(api + "dh-tonghop", { TuNgay: isoNgay(dau), DenNgay: isoNgay(cuoi) }, "lailo"));
        var p6 = em(lai(api + "dh-tonghop", { TuNgay: isoNgay(dau6), DenNgay: isoNgay(cuoi) }, "lailo"));
        var pKh = em(lai(api + "khcp-ds", {}, "lailo"));
        var pHn = em(lai(cn + "hn-tongquan", { Ngay: homNay() }, "cn"));
        var pDy = em($.ajax({ url: "/ThongKeSoGioCong/GetCanhBaoDuyet", type: "GET", dataType: "json", cache: false, global: false })
            .then(function (r) { var ok = r && (r.IsSuccess === true || r.isSuccess === true); return ok ? (r.Data || r.data) : $.Deferred().reject("x").promise(); }));
        // 06/12 khuya — báo cáo dự án tuần này (sp_DUAN_BaoCaoTienDo DS bảng 2 = chấm công tuần); không quyền Tiến độ dự án → bỏ qua
        var hn0 = new Date(), dt0 = new Date(hn0.getFullYear(), hn0.getMonth(), hn0.getDate()); dt0.setDate(dt0.getDate() - ((dt0.getDay() || 7) - 1));
        var pBc = em($.ajax({ url: "/TienDoDuAn/BctdApi/bctd", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false,
            data: JSON.stringify({ ThaoTac: "DS", Json: JSON.stringify({ TuNgay: isoNgay(dt0), CCTuNgay: isoNgay(dt0), CCDenNgay: homNay() }) }) })
            .then(function (r) {
                var B = r && r.IsSuccess !== false && r.Data && (r.Data.B || r.Data.b); if (!B || B.length < 3) return $.Deferred().reject("x").promise();
                var cc = {}; (B[2] || []).forEach(function (c) { if (so(c.SoNguoi) > 0) cc[String(c.DuAnId).toLowerCase()] = 1; });
                return (B[1] || []).filter(function (x) { var c = x.BaoCaoCuoi ? new Date(x.BaoCaoCuoi) : null; return cc[String(x.DuAnId).toLowerCase()] && !(c && c >= dt0); }).length;
            }));
        pBc.done(function (a) { if (my !== S.seq) return; S.kq.bc = a; veCanhBao(); });
        // vẽ từng nhóm khi có, không chờ nhóm chậm nhất
        $.when(pThang, p6).done(function (a, b) { if (my !== S.seq) return; S.kq.thang = a; S.kq.sau = b; veTaiChinh(); veCanhBao(); xong(); });
        pKh.done(function (a) { if (my !== S.seq) return; S.kq.kh = a; veTinhTrang(); veCanhBao(); xong(); });
        pHn.done(function (a) { if (my !== S.seq) return; S.kq.hn = a; veNhanSu(); veThoiVu(); veCanhBao(); veDuyet(); xong(); });
        pDy.done(function (a) { if (my !== S.seq) return; S.kq.dy = a; veDuyet(); xong(); });
        // 06/12: gộp «Lương chờ duyệt» vào ô Chờ tôi duyệt — quy trình duyệt lương sẵn có (ld-ds → ChoToi mọi tháng; chỉ đọc; không quyền → bỏ qua)
        var pL = em($.ajax({ url: "/Luong/TncnApi/ld-ds", type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify({ Nam: y, Thang: m, HanhDong: "DS" }) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject("x").promise(); }));
        pL.done(function (a) { if (my !== S.seq) return; S.kq.luong = a; veDuyet(); xong(); });
    }

    function o(k) { return S.$r.find(".sbbt-o[data-o='" + k + "']"); }
    function an(k) { o(k).prop("hidden", true).empty(); }
    function the(k, html, di, a, tieuDe) {
        var $o = o(k).prop("hidden", false);
        $o.html(html);
        if (di) $o.attr({ "data-di": di, "data-a": a || "", role: "link", tabindex: 0, title: tieuDe || "" }).addClass("is-bam");
        else $o.removeAttr("data-di data-a role tabindex title").removeClass("is-bam");
    }
    function dau(icon, ten, phu) { return "<div class='sbbt-nhan'><i class='" + icon + "' aria-hidden='true'></i><span>" + E(ten) + "</span>" + (phu ? "<em>" + phu + "</em>" : "") + "</div>"; }
    function rong(icon, ten) { return dau(icon, ten) + "<div class='sbbt-rong'>Không có dữ liệu</div>"; }
    function tang(nay, truoc, nguoc) {   // ▲/▼ % so kỳ trước; nguoc = tăng là xấu (chi phí)
        if (!truoc) return "";
        var p = Math.round((nay - truoc) * 1000 / Math.abs(truoc)) / 10, len = p >= 0, xau = nguoc ? len : !len;
        return "<span class='sbbt-tang " + (p === 0 ? "" : xau ? "xau" : "tot") + "' title='So với kỳ trước'>" + (len ? "▲ " : "▼ ") + Math.abs(p).toLocaleString("vi-VN") + "%</span>";
    }

    /* ---------- 1. tài chính: Lãi/lỗ · Doanh thu · Chi phí TT · Phải thu ---------- */
    function veTaiChinh() {
        var a = S.kq.thang, b = S.kq.sau;
        var t = a && a.ok && a.d && a.d.Tong, muc = t ? so(t.MucXem) : 0;
        if (!t || muc < 1) { ["lailo", "doanhthu", "chiphi", "phaithu"].forEach(an); return; }
        var nhanKy = "T" + (+S.thang.slice(5)) + "/" + S.thang.slice(0, 4);
        // Lãi/lỗ: cần quyền xem lương (MucXem ≥ 2) như Dashboard tài chính
        if (muc >= 2) {
            var th = (b && b.ok && b.d && b.d.Thang) || [];
            var cot = th.map(function (r) { var dt = so(r.NghiemThu) > 0 ? so(r.NghiemThu) : so(r.ThucThu); return { n: "T" + r.Thang, v: dt - so(r.ChiPhi), dt: dt, cp: so(r.ChiPhi), ky: hai(r.Thang) + "/" + r.Nam }; });
            var ln = so(t.LoiNhuanKy), truoc = cot.length > 1 ? cot[cot.length - 2].v : null;
            the("lailo", dau("fas fa-balance-scale", "Lãi / lỗ " + nhanKy, tang(ln, truoc)) +
                "<div class='sbbt-so " + (ln < 0 ? "am" : "duong") + "' title='" + E(tien(ln)) + " ₫'>" + E(tien(ln)) + " <small>₫</small></div>" +
                "<div class='sbbt-phu'>" + (t.BienLoiNhuanKy != null ? "Biên lợi nhuận " + E(so(t.BienLoiNhuanKy).toLocaleString("vi-VN")) + "%" : "Chưa có doanh thu trong kỳ") + "</div>" +
                cot6(cot), "url", "/DashBoardTaiChinh#dieu-hanh", "Mở Dashboard tài chính › Điều hành (dòng tiền theo tháng)");
        } else an("lailo");
        var dt = so(t.DoanhThuKy), cp = so(t.ChiPhiKy);
        the("doanhthu", dau("fas fa-file-invoice-dollar", "Doanh thu") +
            "<div class='sbbt-so' title='" + E(tien(dt)) + " ₫'>" + E(gon(dt)) + "</div><div class='sbbt-phu'>" + tang(dt, so(t.DoanhThuKyTruoc)) + " Thực thu " + E(gon(t.ThucThuKy)) + "</div>",
            "url", "/QuanLyThu/Index", "Mở Quản lý thu");
        the("chiphi", dau("fas fa-coins", "Chi phí TT") +
            "<div class='sbbt-so' title='" + E(tien(cp)) + " ₫'>" + E(gon(cp)) + "</div><div class='sbbt-phu'>" + tang(cp, so(t.ChiPhiKyTruoc), true) + " Chờ duyệt " + E(gon(t.ChoDuyet)) + "</div>",
            "url", "/ChiPhiDuAn/IndexNew", "Mở Chi phí dự án");
        the("phaithu", dau("fas fa-hand-holding-usd", "Phải thu") +
            "<div class='sbbt-so' title='" + E(tien(t.PhaiThu)) + " ₫'>" + E(gon(t.PhaiThu)) + "</div><div class='sbbt-phu'>Lũy kế đến " + E(nhanKy) + "</div>",
            "url", "/QuanLyThu/Index#theo-doi-thu", "Mở Quản lý thu › Theo dõi thu");
    }
    function cot6(cot) {
        if (!cot.length) return "";
        var max = 1; cot.forEach(function (c) { max = Math.max(max, Math.abs(c.v)); });
        return "<div class='sbbt-6' aria-label='Lãi lỗ 6 tháng'>" + cot.map(function (c) {
            var h = Math.max(2, Math.round(Math.abs(c.v) / max * 100));
            return "<div class='sbbt-6c' title='" + E(c.ky + ": doanh thu " + tien(c.dt) + " − chi phí " + tien(c.cp) + " = " + tien(c.v) + " ₫") + "'>" +
                "<div class='sbbt-6t'><i class='" + (c.v < 0 ? "am" : "duong") + "' style='height:" + h + "%'></i></div><span>" + E(c.n) + "</span></div>";
        }).join("") + "</div>";
    }

    /* ---------- 2. dự án theo tình trạng chi phí ---------- */
    function veTinhTrang() {
        var a = S.kq.kh; if (!a || !a.ok) { an("tinhtrang"); return; }
        var ds = (a.d && a.d.DuAn) || [];
        if (!ds.length) { the("tinhtrang", rong("fas fa-tasks", "Dự án theo tình trạng chi phí")); return; }
        var dem = {}; ds.forEach(function (r) { dem[r.TinhTrang] = (dem[r.TinhTrang] || 0) + 1; });
        var max = 1; Object.keys(TT).forEach(function (k) { max = Math.max(max, dem[k] || 0); });
        the("tinhtrang", dau("fas fa-tasks", "Dự án theo tình trạng chi phí", "<span class='sbbt-dem'>" + ds.length + " dự án</span>" +
                "<button type='button' class='btn btn-sm btn-light border' data-di='duanco' title='Dự án vượt / sắp vượt kế hoạch, quỹ giờ, dự báo vượt hoặc chưa dự trù' style='margin-left:8px;min-height:var(--sb-nut,41px);min-width:max-content'><i class='fas fa-flag' aria-hidden='true'></i> Có cờ</button>") +   // 14/12 Workforce Đợt F
            "<div class='sbbt-cot'>" + Object.keys(TT).filter(function (k) { return dem[k]; }).map(function (k) {
                return "<button type='button' class='sbbt-cot-d " + TT[k][1] + "' data-di='khcp' data-a='" + k + "' title='Mở danh sách dự án: " + E(TT[k][0]) + "'>" +
                    "<span class='sbbt-cot-n'>" + E(TT[k][0]) + "</span><span class='sbbt-cot-t'><i style='width:" + Math.max(3, Math.round((dem[k] || 0) * 100 / max)) + "%'></i></span><b>" + (dem[k] || 0) + "</b></button>";
            }).join("") + "</div>");
    }

    /* ---------- 3. cảnh báo hôm nay ---------- */
    function veCanhBao() {
        var kh = S.kq.kh, th = S.kq.thang, hn = S.kq.hn, l = [];
        var coNguon = (kh && kh.ok) || (th && th.ok && th.d && th.d.Tong && so(th.d.Tong.MucXem) >= 1) || (hn && hn.ok);
        if (!kh || !th || !hn) { if (!coNguon) return; }   // còn chờ nguồn khác
        if (kh && kh.ok) ((kh.d && kh.d.DuAn) || []).filter(function (r) { return r.TinhTrang === "VUOT" || r.TinhTrang === "PS_KHONG_KH" || r.TinhTrang === "SAP_VUOT"; })
            .sort(function (x, y) { return (x.TinhTrang === "SAP_VUOT") - (y.TinhTrang === "SAP_VUOT") || so(y.TongThucTe) - so(x.TongThucTe); }).slice(0, 4)
            .forEach(function (r) {
                l.push({ md: r.TinhTrang === "SAP_VUOT" ? "warn" : "bad", t: (r.MaDuAn || r.TenDuAn || "Dự án") + " · " + (r.TyLeDung != null ? so(r.TyLeDung).toLocaleString("vi-VN") + "% kế hoạch" : TT[r.TinhTrang][0]),
                    p: r.TenDuAn, di: "khcp-da", a: r.DuAnId, x: r.TenDuAn });
            });
        if (th && th.ok && th.d) ((th.d.Nhac) || []).filter(function (x) { return x.MucDo === "DO"; }).slice(0, 4).forEach(function (x) {
            l.push({ md: "bad", t: (x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TieuDe || ""), p: x.NoiDung, di: "url", a: x.Url || "/DashBoardTaiChinh#dieu-hanh" });
        });
        if (hn && hn.ok && hn.d && hn.d.Tong && so(hn.d.Tong.ChuaCham) > 0 && hn.d.Ngay === homNay())
            l.push({ md: "warn", t: so(hn.d.Tong.ChuaCham) + " nhân viên chưa chấm công hôm nay", di: "chamcong" });
        if (S.kq.bc && S.kq.bc.ok && S.kq.bc.d > 0)
            l.push({ md: "warn", t: S.kq.bc.d + " dự án có người chấm công tuần này nhưng chưa báo cáo", p: "Mở Báo cáo dự án — tổng hợp, lọc «Có người làm, chưa báo cáo» để xem / nhắc chủ trì", di: "baocao" });
        if (!coNguon) { an("canhbao"); return; }
        if (!l.length) { the("canhbao", dau("fas fa-exclamation-triangle", "Cảnh báo hôm nay") + "<div class='sbbt-rong ok'><i class='fas fa-check-circle' aria-hidden='true'></i> Không có cảnh báo</div>"); return; }
        the("canhbao", dau("fas fa-exclamation-triangle", "Cảnh báo hôm nay", "<span class='sbbt-dem'>" + l.length + "</span>") +
            "<ul class='sbbt-ds'>" + l.slice(0, 7).map(function (x) {
                return "<li><button type='button' class='sbbt-cb " + x.md + "' data-di='" + x.di + "' data-a='" + E(x.a || "") + "' data-t='" + E(x.x || "") + "' title='" + E(x.p || x.t) + "'>" +
                    "<i class='fas " + (x.md === "bad" ? "fa-exclamation-circle" : "fa-exclamation-triangle") + "' aria-hidden='true'></i><span>" + E(x.t) + "</span></button></li>";
            }).join("") + "</ul>");
    }

    /* ---------- 4. nhân sự hôm nay ---------- */
    function veNhanSu() {
        var a = S.kq.hn; if (!a || !a.ok || !a.d) { an("nhansu"); return; }
        var t = a.d.Tong || {};
        if (!so(t.NhanVien)) { the("nhansu", rong("fas fa-user-clock", "Nhân sự hôm nay")); return; }
        var o2 = [["Chưa chấm", t.ChuaCham, "xau"], ["Đi muộn", t.DiMuon, "canh"], ["Thiếu giờ ra", t.ThieuRa, "canh"], ["Nghỉ phép", t.NghiPhep, ""], ["Xin nghỉ chờ duyệt", t.XinNghi, "canh"], ["Làm tại nhà", t.LamTaiNha, ""]];
        the("nhansu", dau("fas fa-user-clock", "Nhân sự hôm nay") +
            "<div class='sbbt-so'>" + so(t.DaCham) + "<small>/" + so(t.NhanVien) + "</small></div><div class='sbbt-phu'>đã chấm công · ca " + E(a.d.CaBatDau || "") + "–" + E(a.d.CaKetThuc || "") + "</div>" +
            "<dl class='sbbt-dl'>" + o2.filter(function (x) { return so(x[1]); }).map(function (x) { return "<div class='" + x[2] + "'><dt>" + E(x[0]) + "</dt><dd>" + so(x[1]) + "</dd></div>"; }).join("") + "</dl>",
            "chamcong", "", "Mở Chấm công hôm nay");
    }

    /* ---------- 5. thời vụ theo dự án ---------- */
    function veThoiVu() {
        var a = S.kq.hn; if (!a || !a.ok || !a.d) { an("thoivu"); return; }
        var ds = a.d.DuAn || [];
        if (!ds.length) { the("thoivu", rong("fas fa-hard-hat", "Thời vụ theo dự án")); return; }
        var cho = ds.reduce(function (s, x) { return s + so(x.ChoDuyet); }, 0), nl = ds.reduce(function (s, x) { return s + so(x.NhanLuc); }, 0);
        var dk = ds.reduce(function (s, x) { return s + so(x.DangKyCho); }, 0);
        var dau1 = ds.filter(function (x) { return so(x.ChoDuyet); })[0];
        the("thoivu", dau("fas fa-hard-hat", "Thời vụ theo dự án", "<span class='sbbt-dem'>" + nl + " nhân lực</span>") +
            "<div class='sbbt-chip'>" + ds.slice().sort(function (x, y) { return so(y.NhanLuc) - so(x.NhanLuc); }).slice(0, 8).map(function (x) {
                return "<button type='button' data-di='thoivu' data-a='" + E(x.Id) + "' data-t='" + (so(x.ChoDuyet) || so(x.DangKyCho) ? "duyet" : "dd") + "' title='" + E((x.MaDuAn || "") + " — " + (x.TenDuAn || "") + ": " + so(x.NhanLuc) + " nhân lực · " + so(x.DaVao) + " đã vào · " + so(x.DiemDanh) + " điểm danh") + "'>" +
                    "<b>" + E(x.MaDuAn || x.TenDuAn) + "</b><span>" + so(x.DaVao) + "/" + so(x.NhanLuc) + "</span>" + (so(x.ChoDuyet) ? "<em>" + so(x.ChoDuyet) + "</em>" : "") + "</button>";
            }).join("") + "</div>" +
            "<button type='button' class='sbbt-dong " + (cho ? "canh" : "") + "' data-di='thoivu' data-a='" + E(dau1 ? dau1.Id : (ds[0] || {}).Id) + "' data-t='duyet'>" +
            "<span>Tự khai chờ duyệt</span><b>" + cho + "</b>" + (dk ? "<small>· " + dk + " đăng ký mới</small>" : "") + "<i class='fas fa-chevron-right' aria-hidden='true'></i></button>");
    }

    /* ---------- 6. chờ tôi duyệt ---------- */
    function veDuyet() {
        var a = S.kq.dy, hn = S.kq.hn;
        if (!a) return;
        var nhom = (a.ok && a.d && (a.d.Nhom || a.d.nhom)) || [], l = [];
        nhom.forEach(function (g) { var n = so(g.SoLuong != null ? g.SoLuong : g.soLuong); if (n) l.push({ t: g.TenGoi || g.tenGoi, n: n, url: g.Url || g.url || "" }); });
        if (hn && hn.ok && hn.d) {
            if (so(hn.d.SoBoSungCho)) l.push({ t: "Bổ sung công", n: so(hn.d.SoBoSungCho), di: "chamcong" });
            var sl = (hn.d.DuAn || []).reduce(function (s, x) { return s + so(x.ChoDuyet); }, 0);
            if (sl) l.push({ t: "Sản lượng thời vụ", n: sl, di: "thoivu", a: ((hn.d.DuAn || []).filter(function (x) { return so(x.ChoDuyet); })[0] || {}).Id, tab: "duyet" });
        }
        var lg = S.kq.luong;
        if (lg && lg.ok && lg.d && lg.d.LaNguoiDuyet) ((lg.d.ChoToi) || []).forEach(function (x) {
            l.push({ t: (x.Loai === "MOKHOA" ? "Mở khoá lương " : "Lương ") + "T" + x.Thang + "/" + x.Nam, n: 1,
                url: "/KeToan/SoLuong?sbph=ketoan&sheet=ns3341&nam=" + x.Nam + "&thang=" + x.Thang + "&duyet=1" });
        });
        if (!a.ok && !l.length) { an("duyet"); return; }
        var tong = l.reduce(function (s, x) { return s + x.n; }, 0);
        if (!l.length) { the("duyet", dau("fas fa-user-check", "Chờ tôi duyệt") + "<div class='sbbt-rong ok'><i class='fas fa-check-circle' aria-hidden='true'></i> Không có việc chờ duyệt</div>"); return; }
        // 09/12: danh sách phê duyệt đã gộp về Trang chủ › «Đang chờ bạn» (một nơi) — ô Điều hành chỉ còn số tổng + link sâu
        the("duyet", dau("fas fa-user-check", "Chờ tôi duyệt", "<span class='sbbt-dem xau'>" + tong + "</span>") +
            "<div class='sbbt-rong'><b>" + tong + "</b> việc đang chờ bạn duyệt</div>" +
            "<div class='sbbt-phu'>Mở ở Trang chủ › Đang chờ bạn <i class='fas fa-arrow-right' aria-hidden='true'></i></div>",
            "home", "", "Mở Trang chủ › Đang chờ bạn");
    }

    /* ---------- chia cột + lấp đầy ---------- */
    function chia() {
        S.hang.forEach(function (h) {
            var hien = h.filter(function (x) { return !o(x[0]).prop("hidden"); }), tong = hien.reduce(function (s, x) { return s + x[1]; }, 0), con = 12;
            hien.forEach(function (x, i) { var sp = i === hien.length - 1 ? con : Math.max(2, Math.round(12 * x[1] / tong)); con -= sp; o(x[0])[0].style.setProperty("--sp", sp); });
        });
        S.$r.find(".sbbt-trong").prop("hidden", S.$r.find(".sbbt-o:not([hidden])").length > 0);
        lapDay();
    }
    function xong() { chia(); }
    function lapDay() {   // phần tử cuối cách mép trên chân trang 26px; màn thấp → trang cuộn (không ép ô)
        if (S.gon) return;
        var l = S.$r.find(".sbbt-luoi")[0]; if (!l || !l.offsetParent) return;
        l.style.minHeight = "";
        var f = d.querySelector("footer.main-footer"), fh = f && f.offsetParent ? f.offsetHeight : 0;
        var gh = 0;   // 06/12: dòng ghi chú đã lên trên lưới → lưới là thành phần cuối (canDay layout-2.js giãn lưới, không giãn ghi chú)
        var top = l.getBoundingClientRect().top + (w.pageYOffset || 0);
        var can = w.innerHeight - top - fh - 26 - gh;
        if (can > l.offsetHeight) l.style.minHeight = Math.floor(can) + "px";
    }

    /* ---------- 06/12: lọc «Đơn vị» (wireframe 6.1) — chỉ hiện khi tài khoản thuộc ≥ 2 đơn vị ---------- */
    function napDonVi() {
        $.ajax({ url: "/TaiKhoan/GetDonViCuaToi", type: "POST", dataType: "json", global: false }).done(function (r) {
            var ds = (r && r.IsSuccess && r.Data) || []; if (ds.length < 2 || !S.$r) return;
            var $s = S.$r.find(".sbbt-donvi").html(ds.map(function (x) {
                return "<option value='" + E(x.DonViId) + "'" + (x.IsDangChon ? " selected" : "") + ">" + E(x.TenDonVi) + (x.IsXemTatCa ? " (xem tất cả)" : "") + "</option>";
            }).join(""));
            $s.closest(".sbbt-dv").prop("hidden", false);
        });
    }

    /* ---------- 06/12: nút «Xuất» — số liệu đang hiện trên các ô ra Excel (Kendo ooxml sẵn có; không có thì CSV) ---------- */
    function xuat() {
        var hang = [["Ô", "Mục", "Giá trị"]], ky = "T" + (+S.thang.slice(5)) + "/" + S.thang.slice(0, 4);
        var dv = S.$r.find(".sbbt-dv:not([hidden]) .sbbt-donvi option:selected").text();
        S.$r.find(".sbbt-o:not([hidden])").each(function () {
            var $o = $(this), ten = $.trim($o.find(".sbbt-nhan > span").first().text());
            var $so = $o.find(".sbbt-so").first();
            if ($so.length) hang.push([ten, "Số chính", $.trim(($so.attr("title") || $so.text()).replace(/\s+/g, " "))]);
            $o.find(".sbbt-phu").each(function () { var t = $.trim($(this).text()); if (t) hang.push([ten, "Ghi chú", t]); });
            $o.find(".sbbt-dl > div").each(function () { hang.push([ten, $.trim($(this).find("dt").text()), $.trim($(this).find("dd").text())]); });
            $o.find(".sbbt-cot-d").each(function () { hang.push([ten, $.trim($(this).find(".sbbt-cot-n").text()), $.trim($(this).find("b").text())]); });
            $o.find(".sbbt-6c").each(function () { hang.push([ten, "6 tháng", $(this).attr("title") || ""]); });
            $o.find(".sbbt-chip > button").each(function () { hang.push([ten, $.trim($(this).find("b").text()), $(this).attr("title") || ""]); });
            $o.find(".sbbt-dy, .sbbt-cb, .sbbt-dong").each(function () { var b = $(this).find("b").first().text(); hang.push([ten, $.trim($(this).find("span").first().text()), $.trim(b)]); });
            $o.find(".sbbt-rong").each(function () { hang.push([ten, "", $.trim($(this).text())]); });
        });
        var ten = "TongQuanDieuHanh_" + S.thang.replace("-", "") + ".xlsx";
        if (w.kendo && kendo.ooxml && kendo.saveAs) {
            var rows = [{ cells: [{ value: "Tổng quan — kỳ " + ky + (dv ? " — " + dv : ""), bold: true, fontSize: 13, colSpan: 3 }] }, { cells: [{ value: "Xuất lúc " + new Date().toLocaleString("vi-VN"), colSpan: 3, color: "#666666" }] }]
                .concat(hang.map(function (h, i) { return { cells: h.map(function (v) { return { value: v, bold: i === 0 }; }) }; }));
            var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "Điều hành", columns: [{ width: 220 }, { width: 220 }, { width: 420 }], rows: rows }] });
            $.when(wb.toDataURLAsync ? wb.toDataURLAsync() : wb.toDataURL()).done(function (u) { kendo.saveAs({ dataURI: u, fileName: ten }); });
            return;
        }
        var csv = "\ufeff" + hang.map(function (h) { return h.map(function (v) { return '"' + String(v).replace(/"/g, '""') + '"'; }).join(","); }).join("\r\n");
        var a = d.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" })); a.download = ten.replace(".xlsx", ".csv"); d.body.appendChild(a); a.click(); setTimeout(function () { a.remove(); }, 0);
    }

    function mount(el, opt) {
        var $el = $(el); if (!$el.length) return;
        if (S.$r && S.$r[0] === $el[0]) { lapDay(); return; }
        opt = opt || {};
        if (opt.bo && opt.bo.length) S.hang = HANG.map(function (h) { return h.filter(function (x) { return opt.bo.indexOf(x[0]) < 0; }); }).filter(function (h) { return h.length; });
        S.gon = !!opt.gon;
        S.$r = $el; khung(); tai();
        if (S.gon) S.$r.find(".sbbt").addClass("is-gon");
        var hen; $(w).on("resize.sbbt", function () { clearTimeout(hen); hen = setTimeout(lapDay, 120); });
    }
    w.SBBento = { mount: mount, tai: function () { if (S.$r) tai(); }, lapDay: lapDay };
})(jQuery, window, document);
