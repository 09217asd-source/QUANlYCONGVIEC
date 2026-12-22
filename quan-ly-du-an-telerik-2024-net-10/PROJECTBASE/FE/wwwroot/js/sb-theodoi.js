/* sb-theodoi.js (05/12/2026) — Theo dõi sử dụng: ghi 1 lượt khi mở màn/chức năng.
   Fire-and-forget, không bao giờ làm chậm/hỏng trang. Nạp trong _Layout: <script src="~/js/sb-theodoi.js" data-url="...">.
   Bỏ qua: trang nhúng (?sbembed=1), trang đăng nhập, cùng màn mở lại trong 30 giây. */
(function (w, d) {
    "use strict";
    var el = d.currentScript;
    var url = el && el.getAttribute("data-url");
    if (!url || !w.fetch) return;
    try { if (/[?&]sbembed=1\b/.test(location.search)) return; } catch (e) { }

    var path = (location.pathname || "/").toLowerCase();
    if (path === "/" || /^\/(account|error|loi)\b/.test(path)) return;

    // Tên chức năng best-effort: menu trái đang chọn → breadcrumb → tiêu đề trang → null (BE vẫn thống kê theo Url).
    function tenChucNang() {
        try {
            var a = d.querySelector(".main-sidebar .nav-link.active, .main-sidebar a[aria-current], .nav-sidebar .active > a");
            if (a && a.textContent.trim()) return a.textContent.trim().replace(/\s+/g, " ").slice(0, 200);
            var bc = d.querySelectorAll(".breadcrumb-item.active, .breadcrumb .active");
            if (bc.length) { var t = bc[bc.length - 1].textContent.trim(); if (t) return t.slice(0, 200); }
            var h = d.querySelector("main h1, main h2, .content-header h1, .page-title, h1.header-title");
            if (h && h.textContent.trim()) return h.textContent.trim().replace(/\s+/g, " ").slice(0, 200);
            var tt = (d.title || "").replace(/\s*[-–|]\s*SmartBee.*$/i, "").trim();
            return tt && !/^SmartBee/i.test(tt) ? tt.slice(0, 200) : null;
        } catch (e) { return null; }
    }

    // 07/12/2026 — bộ đếm TRÊN MÁY cho trang chủ «Hôm nay» tự học (dự phòng khi máy chủ chưa có / lỗi; máy chủ vẫn là nguồn chính, mọi thiết bị).
    // localStorage SmartBee.UI:<user>:dungNhieu = { "/duong-dan": { d: điểm giảm dần (nửa đời ~10 ngày), n: số lần, t: lần cuối, ten } } — tối đa 60 màn.
    function demTrenMay(now, ten) {
        try {
            var u = (d.documentElement.getAttribute("data-sb-user") || "").toLowerCase(); if (!u) return;
            var p = path.replace(/\/index$/, ""), K = "SmartBee.UI:" + u + ":dungNhieu", o = JSON.parse(localStorage.getItem(K) || "{}") || {};
            var c = o[p] || { d: 0, n: 0, t: now };
            c.d = c.d * Math.exp(-(now - c.t) / 864e5 / 14) + 1; c.n++; c.t = now; if (ten) c.ten = ten; o[p] = c;
            var ks = Object.keys(o); if (ks.length > 60) ks.sort(function (a, b) { return o[a].d * Math.exp(-(now - o[a].t) / 864e5 / 14) - o[b].d * Math.exp(-(now - o[b].t) / 864e5 / 14); }).slice(0, ks.length - 60).forEach(function (k) { delete o[k]; });
            localStorage.setItem(K, JSON.stringify(o));
        } catch (e) { }
    }

    function ghi() {
        try {
            var KEY = "SmartBee.tdsd:" + path;
            var now = Date.now();
            var truoc = +(sessionStorage.getItem(KEY) || 0);
            if (now - truoc < 30000) return;              // cùng màn mở lại trong 30s → bỏ
            sessionStorage.setItem(KEY, String(now));
            var ten = tenChucNang();
            demTrenMay(now, ten);
            var body = JSON.stringify({ Url: path, TieuDe: ten });
            fetch(url, {
                method: "POST", credentials: "same-origin", keepalive: true,
                headers: { "Content-Type": "application/json" }, body: body
            }).catch(function () { });
        } catch (e) { }
    }

    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", function () { setTimeout(ghi, 800); });
    else setTimeout(ghi, 800);
})(window, document);
