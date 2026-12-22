/* ===== SmartBee – Bản tin AI hàng ngày (tóm tắt tình hình + tư vấn) ===== */
(function (w, d) {
    "use strict";
    // 07/12/2026: «Bản tin AI hàng ngày» cần endpoint máy chủ riêng (ai-bantin) — BE thật CHƯA có.
    // Chỉ bật khi được cấu hình rõ window.SBBANTIN_BE (route FE cùng tên miền); mặc định TẮT để không gọi localhost (tránh lỗi CORS/404 trên bản thật).
    var BE = (w.SBBANTIN_BE || "");
    var COBE = !!BE;
    var LS = { get: function (k, df) { try { var v = localStorage.getItem(k); return v == null ? df : v; } catch (e) { return df; } }, set: function (k, v) { try { localStorage.setItem(k, v); } catch (e) { } } };

    var state = {
        role: LS.get("sb_bt_role", (w.SB_IS_LANHDAO ? "lanhdao" : "canhan")),
        nsid: (w.SB_NHANSU_ID || w.SB_TAIKHOAN_ID || ""),
        data: null, loading: false
    };

    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>]/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" })[c]; }); }
    function safe(s) { s = (s == null ? "" : String(s)); return s.replace(/<(?!\/?(b|i|br|strong|em)\b)/gi, "&lt;"); }
    function el(tag, cls, html) { var e = d.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; }
    function fmtNum(n) { n = Number(n || 0); return n.toLocaleString("vi-VN"); }
    function fmtVnd(n) { return fmtNum(Math.round(Number(n || 0))) + " đ"; }

    function fetchData(role) {
        if (!COBE) { state.loading = false; return Promise.resolve(null); }   // chưa cấu hình máy chủ bản tin → không gọi mạng
        state.loading = true;
        var now = new Date();
        var body = { VaiTro: role, NhanSuId: state.nsid, TaiKhoanId: state.nsid, Nam: now.getFullYear(), Thang: now.getMonth() + 1 };
        // 30/11/2026: bản tin nhớ 5 phút trong phiên trình duyệt (theo vai trò + tháng) → chuyển trang không gọi lại
        var kn = "sbNho.bantin." + JSON.stringify(body), x = null; try { x = JSON.parse(sessionStorage.getItem(kn) || "null"); } catch (e) { }
        if (x && Date.now() - x.l < 300000) { state.loading = false; state.data = x.d; return Promise.resolve(state.data); }
        return fetch(BE + "ai-bantin", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) })
            .then(function (r) { return r.json(); })
            .then(function (res) { state.loading = false; state.data = (res && res.Result) || res || {}; try { sessionStorage.setItem(kn, JSON.stringify({ l: Date.now(), d: state.data })); } catch (e) { } return state.data; })
            .catch(function () { state.loading = false; return null; });
    }

    // Số thẻ thống kê theo vai trò
    function statList(s, role) {
        var L = [];
        function add(key, label, tone, money) { if (s[key] == null) return; L.push({ v: money ? fmtVnd(s[key]) : fmtNum(s[key]), l: label, tone: tone }); }
        if (role === "canhan") {
            add("CongViecTong", "Việc của bạn", "");
            add("CongViecTre", "Quá hạn", "bad");
            add("CongViecSapHan", "Sắp đến hạn", "warn");
            add("CongViecXongHomNay", "Xong hôm nay", "ok");
            add("VanBanChoXuLy", "VB chờ xử lý", "warn");
        } else {
            add("NhanSu", "Nhân sự", "");
            add("DuAn", "Dự án", "");
            add("CongViecTre", "Việc quá hạn", "bad");
            add("CongViecSapHan", "Sắp đến hạn", "warn");
            add("VanBanChoXuLy", "VB chờ xử lý", "warn");
            add("ChiThang", "Chi tháng này", "", true);
        }
        return L;
    }

    function cardHtml(dat, role) {
        var s = dat.SoLieu || {};
        var stats = statList(s, role).map(function (x) {
            return "<div class='bt-stat'><div class='v " + x.tone + "'>" + esc(x.v) + "</div><div class='l'>" + esc(x.l) + "</div></div>";
        }).join("");
        var cho = (dat.ChoViec || []).length
            ? (dat.ChoViec || []).map(function (c) {
                return "<li data-url='" + esc(c.LienKet || "") + "'><span class='dot " + esc(c.MucDo || "warn") + "'></span>" +
                    "<span class='t'>" + esc(c.TieuDe || "") + "</span><span class='go'><i class='fas fa-arrow-right'></i></span></li>";
            }).join("")
            : "<div class='empty'><i class='fas fa-check-circle'></i> Không có việc tồn đọng.</div>";
        var tv = (dat.TuVan || []).map(function (t) { return "<li><i class='fas fa-lightbulb'></i><span>" + safe(t) + "</span></li>"; }).join("")
            || "<li><i class='fas fa-lightbulb'></i><span>Chưa có khuyến nghị.</span></li>";
        var links = (dat.Links || []).map(function (l) { return "<a href='" + esc(l.url) + "'>" + esc(l.text) + "</a>"; }).join("");
        var isDemo = (dat.NguonDuLieu === "DEMO");
        var ngay = dat.Ngay ? (dat.Ngay.split("T")[0].split("-").reverse().join("/")) : "";
        return "" +
            "<div class='bt-top'>" +
            "  <div class='bt-ic'><i class='fas fa-newspaper'></i></div>" +
            "  <div class='bt-grow'><h3>" + esc(dat.TieuDe || "Bản tin AI hàng ngày") + "</h3>" +
            "    <small>" + esc(ngay) + (dat.Ky ? " · kỳ " + esc(dat.Ky) : "") + "</small></div>" +
            "  <div class='bt-roles' role='tablist'>" +
            "    <button data-role='canhan' class='" + (role === "canhan" ? "on" : "") + "'>Cá nhân</button>" +
            "    <button data-role='lanhdao' class='" + (role === "lanhdao" ? "on" : "") + "'>Lãnh đạo</button>" +
            "  </div>" +
            "  <button class='bt-x' data-act='close' type='button' title='Ẩn bản tin' aria-label='Ẩn bản tin'><i class='fas fa-times'></i></button>" +
            "</div>" +
            "<div class='bt-body'>" +
            "  <p class='bt-sum'>" + safe(dat.TomTat || "") + "</p>" +
            "  <div class='bt-stats'>" + stats + "</div>" +
            "  <div class='bt-cols'>" +
            "    <div class='bt-sec'><h4><i class='fas fa-list-check'></i> Đang chờ xử lý</h4><ul class='bt-cho'>" + cho + "</ul></div>" +
            "    <div class='bt-sec'><h4><i class='fas fa-wand-magic-sparkles'></i> Tư vấn của trợ lý</h4><ul class='bt-tv'>" + tv + "</ul></div>" +
            "  </div>" +
            "  <div class='bt-foot'>" +
            "    <button class='bt-btn' data-act='refresh'><i class='fas fa-rotate'></i> Làm mới</button>" +
            "    <button class='bt-btn prim' data-act='push'><i class='fas fa-bullhorn'></i> Gửi vào Thông báo</button>" +
            "    <button class='bt-btn' data-act='ask'><i class='fas fa-robot'></i> Hỏi sâu thêm</button>" +
            "    <span class='bt-links'>" + links + "</span>" +
            "  </div>" +
            (isDemo ? "<div class='bt-note'><i class='fas fa-circle-info'></i> Đang hiển thị dữ liệu minh hoạ — khi máy chủ dữ liệu sẵn sàng, bản tin sẽ tự dùng số liệu thật.</div>" : "") +
            "</div>";
    }

    function bind(root, hostIsPanel) {
        root.querySelectorAll(".bt-roles button").forEach(function (btn) {
            btn.addEventListener("click", function () {
                var r = btn.getAttribute("data-role"); if (r === state.role) return;
                state.role = r; LS.set("sb_bt_role", r); load(root, hostIsPanel);
            });
        });
        root.querySelectorAll(".bt-cho li[data-url]").forEach(function (li) {
            li.addEventListener("click", function () { var u = li.getAttribute("data-url"); if (u) w.location.href = u; });
        });
        var act = function (name, fn) { var b = root.querySelector("[data-act='" + name + "']"); if (b) b.addEventListener("click", fn); };
        act("refresh", function () { state.data = null; load(root, hostIsPanel); });
        act("close", function () {
            if (hostIsPanel) { closePanel(); return; }
            var c = d.getElementById("sbBanTin"); if (c) c.remove();
            LS.set("sb_bt_off", todayKey()); // ẩn trong hôm nay; vẫn mở lại được qua nút "Bản tin"
        });
        act("ask", function () { if (w.SBAi) { w.SBAi.open(); w.SBAi.ask("Tóm tắt tình hình hôm nay và nên ưu tiên việc gì?"); } });
        act("push", function (e) {
            var btn = e.currentTarget; btn.disabled = true; btn.innerHTML = "<i class='fas fa-spinner fa-spin'></i> Đang gửi…";
            fetch(BE + "ai-bantin-push", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ TieuDe: (state.data || {}).TieuDe, TomTat: (state.data || {}).TomTat, VaiTro: state.role }) })
                .then(function (r) { return r.json(); }).then(function (res) {
                    var r = (res && res.Result) || {};
                    btn.innerHTML = "<i class='fas fa-check'></i> Đã gửi";
                    setTimeout(function () { btn.disabled = false; btn.innerHTML = "<i class='fas fa-bullhorn'></i> Gửi vào Thông báo"; }, 2200);
                }).catch(function () { btn.disabled = false; btn.innerHTML = "<i class='fas fa-bullhorn'></i> Gửi vào Thông báo"; });
        });
    }

    function load(root, hostIsPanel) {
        root.innerHTML = "<div class='bt-load'><i class='fas fa-spinner fa-spin'></i> Trợ lý đang tổng hợp tình hình…</div>";
        fetchData(state.role).then(function (dat) {
            if (!dat) { root.innerHTML = "<div class='bt-load'>Chưa lấy được bản tin. <a href='javascript:void(0)' id='btRetry'>Thử lại</a></div>"; var rb = root.querySelector("#btRetry"); if (rb) rb.addEventListener("click", function () { load(root, hostIsPanel); }); return; }
            root.innerHTML = cardHtml(dat, state.role);
            bind(root, hostIsPanel);
            updateBadge(dat);
        });
    }

    function choCount(dat) {
        var s = (dat && dat.SoLieu) || {};
        return (Number(s.CongViecTre) || 0) + (Number(s.CongViecSapHan) || 0) + (Number(s.VanBanChoXuLy) || 0);
    }
    function updateBadge(dat) {
        var b = d.getElementById("sbBanTinBtn"); if (!b) return;
        var n = choCount(dat), e = b.querySelector(".bt-badge");
        if (n > 0) { if (!e) { e = el("span", "bt-badge"); b.appendChild(e); } e.textContent = n; }
        else if (e) e.remove();
    }

    // ---- Panel trượt (dùng ngoài Trang chủ) ----
    var panel, pmask, pbuilt = false;
    function buildPanel() {
        if (pbuilt) return; pbuilt = true;
        pmask = el("div", "bt-mask"); d.body.appendChild(pmask);
        panel = el("aside"); panel.id = "sbBanTinPanel";
        panel.innerHTML = "<div class='bt-scroll'><div id='sbBanTin'></div></div>";
        d.body.appendChild(panel);
        pmask.addEventListener("click", closePanel);
    }
    function openPanel() {
        buildPanel(); pmask.classList.add("show"); panel.classList.add("show");
        load(panel.querySelector("#sbBanTin"), true);
    }
    function closePanel() { if (pmask) pmask.classList.remove("show"); if (panel) panel.classList.remove("show"); }

    // ---- Nút mở trên thanh Hỏi AI ----
    function injectBtn() {
        if (d.getElementById("sbBanTinBtn")) return true;
        // 03/12/2026: «Bản tin» xuống FOOTER (cạnh «Hướng dẫn»); không có footer thì giữ trên thanh Hỏi AI như trước
        var fc = d.querySelector("footer.main-footer .section-footer-center"), bar = d.getElementById("sbAiBar");
        if (!fc && !bar) return false;
        var btn = el("button"); btn.id = "sbBanTinBtn"; btn.type = "button";
        btn.title = "Bản tin tình hình hôm nay"; btn.setAttribute("aria-label", "Bản tin hôm nay");
        if (fc) {
            btn.className = "sbf-btn sbf-bantin"; btn.innerHTML = "<i class='fas fa-newspaper'></i>";
            var help = d.getElementById("sbHelpBtn");
            if (help && help.parentNode === fc) fc.insertBefore(btn, help); else fc.appendChild(btn);
        } else {
            btn.innerHTML = "<i class='fas fa-newspaper'></i><span>Bản tin</span>";
            bar.appendChild(btn);
        }
        btn.addEventListener("click", function () { openPanel(); }); // Bản tin luôn mở dạng ngăn trượt từ phải (giống Hướng dẫn)
        // nạp badge nền (không mở panel)
        if (!state.data) fetchData(state.role).then(function (dd) { if (dd) updateBadge(dd); });
        else updateBadge(state.data);
        return true;
    }

    // ---- Thẻ ở Trang chủ ----
    function isHome() {
        var p = location.pathname.toLowerCase().replace(/\/+$/, "");
        return p === "" || p === "/home" || p === "/home/index";
    }
    function todayKey() { var t = new Date(); return t.getFullYear() + "-" + (t.getMonth() + 1) + "-" + t.getDate(); }
    function isDesktop() { return (w.innerWidth || d.documentElement.clientWidth || 0) >= 992; }
    // Chỉ chèn thẻ bản tin LỚN (inline) khi: ở Trang chủ + màn DESKTOP + chưa tắt trong hôm nay.
    // Màn mobile/tablet -> KHÔNG chèn thẻ lớn; người dùng bấm nút "Bản tin" để mở popup nhỏ ở giữa.
    function wantHomeCard() { return isHome() && isDesktop() && LS.get("sb_bt_off") !== todayKey(); }
    function mountHomeCard() {
        if (!wantHomeCard() || d.getElementById("sbBanTin")) return;
        var card = el("div"); card.id = "sbBanTin";
        var aiBar = d.getElementById("sbAiBar");
        if (aiBar && aiBar.parentNode) {
            aiBar.parentNode.insertBefore(card, aiBar.nextSibling);
        } else {
            var host = d.querySelector("#idpagebodywrapper > section.content, #idpagebodywrapper > section") || d.getElementById("idpagebodywrapper");
            if (!host) return;
            host.insertBefore(card, host.firstChild);
        }
        load(card, false);
    }

    function tick(tries) {
        // Bản tin KHÔNG chèn thẻ inline trên trang chủ nữa; chỉ hiện dạng ngăn trượt từ phải khi bấm nút "Bản tin".
        var ok1 = injectBtn();
        if (!ok1 && tries < 20) setTimeout(function () { tick(tries + 1); }, 600);
    }

    function start() { if (!COBE) return; tick(0); }   // mặc định tắt khi chưa có endpoint bản tin thật
    if (d.readyState !== "loading") start(); else d.addEventListener("DOMContentLoaded", start);

    w.SBBanTin = { open: openPanel, refresh: function () { state.data = null; var c = d.getElementById("sbBanTin"); if (c) load(c, false); else openPanel(); } };
})(window, document);
