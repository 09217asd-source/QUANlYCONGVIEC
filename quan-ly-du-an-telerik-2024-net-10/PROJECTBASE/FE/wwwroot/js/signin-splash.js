// Hiệu ứng vào hệ thống (css/signin-splash.css).
// Trang đăng nhập: smartBeeSplash.enter(sau khi phủ kín thì chuyển trang).
// Trang chính (_Layout nạp file này trong <head>): vừa đăng nhập xong thì giữ lớp phủ tới khi trang sẵn sàng rồi mở ra.
(function () {
    "use strict";
    if (window.smartBeeSplash) return;

    var KEY = "smartBeeSignIn";
    var MAX_AGE = 30000;    // quá lâu thì không coi là vừa đăng nhập
    var COVER = 450;        // dấu xác nhận, lục giác phủ kín, logo và các bước hiện ra
    var MAX_WAIT = 4000;    // trang tải chậm cũng không giữ lớp phủ quá mốc này
    var SCRIPT = document.currentScript;
    var BASE = SCRIPT ? SCRIPT.src.replace(/js\/signin-splash\.js.*$/, "") : "/";
    var STEPS = ["Xác thực tài khoản", "Mở phiên làm việc", "Tải bảng điều khiển"];
    var TICK = '<svg viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9"/><path d="M6 10.300l2.700 2.700L14.200 7.500"/></svg>';
    var root = document.documentElement;

    function mark(value) {
        try { value ? sessionStorage.setItem(KEY, String(Date.now())) : sessionStorage.removeItem(KEY); } catch (e) { }
    }

    function startedAt() {
        try {
            var t = Number(sessionStorage.getItem(KEY));
            return t && Date.now() - t < MAX_AGE ? t : 0;
        } catch (e) { return 0; }
    }

    function greeting() {
        var h = new Date().getHours();
        return h < 11 ? "Chào buổi sáng" : h < 14 ? "Chào buổi trưa" : h < 18 ? "Chào buổi chiều" : "Chào buổi tối";
    }

    // Đánh dấu đã xong n bước, bước kế tiếp đang chạy
    function step(el, n) {
        el.querySelectorAll(".sbs__steps li").forEach(function (li, i) {
            li.className = i < n ? "is-ok" : i === n ? "is-now" : "";
        });
    }

    function show(held, from) {
        var old = document.querySelector(".sbs");
        if (old) return old;
        var w = root.clientWidth || innerWidth, h = innerHeight || root.clientHeight;
        var r = from && from.getBoundingClientRect(), x = r ? r.left + r.width / 2 : w / 2, y = r ? r.top + r.height / 2 : h / 2;
        var el = document.createElement("div");
        el.className = "sbs" + (held ? " is-held" : "");
        el.setAttribute("role", "status");
        el.style.setProperty("--x", x + "px");
        el.style.setProperty("--y", y + "px");
        // Lục giác nội tiếp hẹp hơn hình tròn nên phủ dư để kín góc xa nhất
        el.style.setProperty("--s", (Math.hypot(Math.max(x, w - x), Math.max(y, h - y)) / 43 * 1.1).toFixed(1));
        el.innerHTML = '<div class="sbs__iris"></div><div class="sbs__iris"></div>' +
            '<div class="sbs__ok" aria-hidden="true"><svg viewBox="0 0 76 76"><circle cx="38" cy="38" r="36"/><circle cx="38" cy="38" r="36"/><path d="M24 39l9.500 9.500L53 29"/></svg></div>' +
            '<div class="sbs__center"><img class="sbs__logo" src="/img/do-an-tot-nghiep.svg" alt="Đồ án tốt nghiệp">' +
            '<strong style="--i:1">' + greeting() + '</strong><small style="--i:2">Đăng nhập thành công, đang mở SmartBee</small>' +
            '<ul class="sbs__steps" style="--i:3">' + STEPS.map(function (t) { return '<li>' + TICK + '<span>' + t + '</span></li>'; }).join("") + '</ul></div>';
        step(el, held ? 2 : 0);
        root.appendChild(el);
        return el;
    }

    function open() {
        mark(false);
        var el = document.querySelector(".sbs");
        if (!el || el.classList.contains("is-done")) return;
        step(el, STEPS.length);
        setTimeout(function () {
            el.classList.add("is-done");
            setTimeout(function () { el.remove(); }, 1150);
        }, 120);
    }

    function enter(done, from) {
        mark(true);
        var el = show(false, from);
        if (matchMedia("(prefers-reduced-motion: reduce)").matches) { step(el, 2); setTimeout(done, 250); return; }
        setTimeout(function () { step(el, 1); }, 260);
        setTimeout(function () { step(el, 2); done(); }, COVER);
    }

    var begun = startedAt();
    if (begun && !document.querySelector(".login-shell") && !/\/account(\/(index|login))?\/?$/i.test(location.pathname)) {
        show(true);
        var limit = setTimeout(open, MAX_WAIT);
        var ready = function () {
            clearTimeout(limit);
            setTimeout(open, 30);
        };
        if (document.readyState === "complete" || document.readyState === "interactive") ready();
        else document.addEventListener("DOMContentLoaded", ready);
    } else if (begun) {
        mark(false);
    }

    // Quay lại bằng nút Back: không để lớp phủ kẹt trên màn hình
    window.addEventListener("pageshow", function (e) {
        if (!e.persisted) return;
        mark(false);
        var el = document.querySelector(".sbs");
        if (el) el.remove();
    });

    window.smartBeeSplash = { enter: enter, open: open };
})();
