/* sb-ky-nhan.js (09/12/2026 — chủ dự án) — HIỆN RÕ THỜI GIAN ĐANG CHẤM trên tiêu đề màn chấm công.
 *
 * Opt-in: chỉ xử lý phần tử có [data-sb-kynhan] (thường là <h1 class="header-title">). Thiếu → không làm gì.
 * TỰ NHẬN ô lọc thời gian của màn (không cần cấu hình), theo thứ tự:
 *   #NgayChamCongFilterNew (ngày)  → «— Tháng M/yyyy · ngày dd/MM/yyyy»
 *   #ThangFilter (tháng)           → «— Tháng M/yyyy»
 *   #tuNgayFilter + #denNgayFilter → «— từ dd/MM/yyyy đến dd/MM/yyyy» (cùng ngày → «— ngày dd/MM/yyyy»)
 *   không có ô nào                 → ngày hôm nay
 * Có thể ép ô khác bằng giá trị data-sb-kynhan = "#MotFilterKhac".
 * CHỈ THÊM một <span class="sbcl-tieude-ky"> vào cuối tiêu đề + bám sự kiện change — không đụng bố cục.
 */
(function (w, d) {
    "use strict";
    if (w.SBKyNhan) return;

    function css() {
        if (d.getElementById("sbkn-css")) return;
        var s = d.createElement("style"); s.id = "sbkn-css";
        s.textContent = ".sbcl-tieude-ky{font-weight:600;font-size:.82em;color:var(--primary-color,#1769aa);white-space:nowrap}";
        d.head.appendChild(s);
    }
    function f2(n) { return ("0" + n).slice(-2); }
    function fmt(dt) { return f2(dt.getDate()) + "/" + f2(dt.getMonth() + 1) + "/" + dt.getFullYear(); }
    function thangTxt(dt) { return "Tháng " + (dt.getMonth() + 1) + "/" + dt.getFullYear(); }
    var SELS = ["#NgayChamCongFilterNew", "#ThangFilter", "#tuNgayFilter", "#denNgayFilter"];
    function pick(sel) { var $ = w.jQuery; if (!$) return null; var e = $(sel); if (!e.length) return null; return e.data("kendoDatePicker") || e.data("kendoDateTimePicker") || null; }
    function co(sel) { var $ = w.jQuery; return !!($ && $(sel).length); }
    function val(sel) { var k = pick(sel); if (k) return k.value(); var $ = w.jQuery, e = $ && $(sel); if (e && e.length && e.val()) { var v = new Date(e.val()); return isNaN(v) ? null : v; } return null; }

    function nhan(h) {
        var custom = (h.getAttribute("data-sb-kynhan") || "").trim();
        var txt;
        if (custom && custom.charAt(0) === "#") { var dc = val(custom) || new Date(); txt = "— " + thangTxt(dc); }
        else if (co("#NgayChamCongFilterNew")) { var dn = val("#NgayChamCongFilterNew") || new Date(); txt = "— " + thangTxt(dn) + " · ngày " + fmt(dn); }
        else if (co("#ThangFilter")) { var dt = val("#ThangFilter") || new Date(); txt = "— " + thangTxt(dt); }
        else if (co("#tuNgayFilter") && co("#denNgayFilter")) {
            var t = val("#tuNgayFilter"), de = val("#denNgayFilter");
            if (t && de) txt = (fmt(t) === fmt(de)) ? ("— ngày " + fmt(t)) : ("— từ " + fmt(t) + " đến " + fmt(de));
            else if (de) txt = "— đến ngày " + fmt(de);
            else if (t) txt = "— từ ngày " + fmt(t);
            else { var n2 = new Date(); txt = "— " + thangTxt(n2) + " · ngày " + fmt(n2); }
        }
        else { var n = new Date(); txt = "— " + thangTxt(n) + " · ngày " + fmt(n); }
        var sp = h.querySelector(".sbcl-tieude-ky");
        if (!sp) { sp = d.createElement("span"); sp.className = "sbcl-tieude-ky"; h.appendChild(sp); }
        sp.textContent = " " + txt;
    }
    function bam(h) {
        var $ = w.jQuery; if (!$) return;
        SELS.forEach(function (sel) {
            var k = pick(sel);
            if (k && k.bind) k.bind("change", function () { nhan(h); });
            else { var e = $(sel); if (e.length) e.on("change", function () { nhan(h); }); }
        });
    }
    // 09/12/2026 (chủ dự án): GỌN TIÊU ĐỀ — giữ bố cục 3 cột, chỉ thu nhỏ chữ + giảm khoảng cách để bớt chiều cao.
    // Đặt inline !important để thắng rule đặc thù site-v2 (section.content:has(#gridData) .header-title) mà KHÔNG thêm :has.
    function gonTieuDe(h) {
        try {
            h.style.setProperty("font-size", "18px", "important");
            h.style.setProperty("margin", "2px 0 8px", "important");
            h.style.setProperty("padding", "0", "important");
            h.style.setProperty("line-height", "1.3", "important");
            h.style.setProperty("min-height", "0", "important");
        } catch (e) { }
    }
    function sanSang() { for (var i = 0; i < SELS.length; i++) { if (pick(SELS[i])) return true; } return false; }
    function coO() { for (var i = 0; i < SELS.length; i++) { if (co(SELS[i])) return true; } return false; }
    function quet(ep) {
        var hs = d.querySelectorAll("[data-sb-kynhan]"); if (!hs.length) return true;
        css(); var xong = true;
        for (var i = 0; i < hs.length; i++) {
            var h = hs[i]; if (h.__sbkn) continue;
            if (coO() && !sanSang() && !ep) { xong = false; continue; }   // chờ Kendo khởi tạo xong để lấy đúng giá trị + bám change; quá lâu không có Kendo (ô gốc) thì ép chạy
            h.__sbkn = 1; gonTieuDe(h); nhan(h); bam(h);
        }
        return xong;
    }
    function khoiDong() { if (!d.querySelector("[data-sb-kynhan]")) return; var lan = 0; (function thu() { if (quet(lan >= 12)) return; if (++lan > 40) return; setTimeout(thu, 200); })(); }

    w.SBKyNhan = { quet: quet, nhan: nhan };
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", khoiDong); else khoiDong();
    w.addEventListener("load", khoiDong);
})(window, document);
