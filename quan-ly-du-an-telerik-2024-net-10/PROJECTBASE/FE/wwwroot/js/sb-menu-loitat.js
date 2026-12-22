/* =====================================================================================================
   LỐI TẮT ĐẦU MENU TRÁI — «Đã ghim» + «Gần đây» (10/12/2026, chủ dự án)
   - Giữ nguyên 100% cây menu chính (#sbMenuMoi do sb-khung.js dựng theo /NhomQuyen + /Menu + /VaiTro).
   - Khu lối tắt nằm ngay dưới ô «Lọc menu…», kẻ ngang mờ ngăn với cây; không có ghim + không có lịch sử → ẩn cả khu.
   - Đã ghim: DÙNG CHUNG dữ liệu ghim sẵn có của sb-khung.js (localStorage «SmartBee.UI:<user>:ghim» + lưu máy chủ qua SBBoCuc,
     lối tắt theo mẫu vị trí khi chưa ghim riêng) — module này chỉ VẼ khu + giới hạn tối đa 5 + toast; bật/tắt ghim vẫn qua doiGhim của sb-khung.
   - Gần đây: tự ghi khi mở một trang chức năng CÓ trong menu (đã lọc quyền) — { href, ten, icon, t }; tối đa 3 hiện,
     mới nhất lên đầu, không trùng (mở lại → đẩy lên đầu), mục đã ghim không lặp lại; bỏ qua trang hệ thống (đăng nhập/xuất, lỗi, không quyền).
     Lưu localStorage theo tài khoản: «SmartBee.UI:<user>:ganday».
   - Thu gọn menu (≥992px): ẩn tiêu đề nhóm, chỉ icon + tooltip (title) như các mục cấp 1.
   API: window.SBLoiTatMenu = { TOI_DA_GHIM, TOI_DA_GANDAY, ghiGanDay(muc), ve(cfg), baoNhe(chu) }
   ===================================================================================================== */
(function (w, d) {
    "use strict";
    if (w.SBLoiTatMenu) return;

    var TOI_DA_GHIM = 5;      // chủ dự án: tối đa 5 chức năng ghim
    var TOI_DA_GANDAY = 3;    // hiện tối đa 3 mục gần đây
    var LUU_GANDAY = 10;      // lưu dư vài mục để khi bỏ mục đã ghim vẫn đủ 3
    var NGUOI = (d.documentElement.getAttribute("data-sb-user") || "anonymous").toLowerCase();
    var KHOA_GANDAY = "SmartBee.UI:" + NGUOI + ":ganday";
    // 11/12/2026 chủ dự án: «nhóm lối tắt và nhóm gần đây: mỗi cá nhân tự cấu hình trên menu cá nhân — mặc định ẩn, khi cần thì bật»
    var KHOA_HIEN = "SmartBee.UI:" + NGUOI + ":hienLoiTat";
    function docHien() { try { var o = JSON.parse(localStorage.getItem(KHOA_HIEN) || "{}"); return { ghim: o.ghim === 1, ganday: o.ganday === 1 }; } catch (e) { return { ghim: false, ganday: false }; } }
    function datNutHien() { var h = docHien(); d.querySelectorAll("[data-lt]").forEach(function (b) { var on = !!h[b.getAttribute("data-lt")]; b.setAttribute("aria-pressed", on ? "true" : "false"); b.classList.toggle("on", on); }); }
    d.addEventListener("click", function (e) {
        var b = e.target.closest && e.target.closest("[data-lt]"); if (!b) return;
        e.preventDefault(); e.stopPropagation();
        var h = docHien(), k = b.getAttribute("data-lt"); h[k] = !h[k];
        try { localStorage.setItem(KHOA_HIEN, JSON.stringify({ ghim: h.ghim ? 1 : 0, ganday: h.ganday ? 1 : 0 })); } catch (er) { }
        datNutHien(); dsCfg.slice().forEach(function (c) { ve(c); });
    }, true);
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", datNutHien); else datNutHien();

    // Trang hệ thống không ghi vào «Gần đây» (so theo đường dẫn chữ thường, không dấu «/» cuối)
    var BO_QUA = /^\/(account|login|logout|dangnhap|dangxuat|error|home\/error|access-denied|accessdenied|nopermission|home\/nopermission|shared)(\/|$)/;

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function el(tag, cls, html) { var e = d.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; }
    /** Khoá so sánh một liên kết: đường dẫn + tham số (bỏ «/Index» và «/» cuối), cùng gốc. */
    function khoa(href) {
        try {
            var u = new URL(href, location.href); if (u.origin !== location.origin) return null;
            var p = u.pathname.toLowerCase().replace(/\/+$/, "").replace(/\/index$/, "");
            return (p || "/") + u.search.toLowerCase();
        } catch (e) { return null; }
    }
    function hopLe(href) {
        var k = khoa(href); if (k == null) return false;
        return !BO_QUA.test(k.split("?")[0]);
    }

    /* ---------------- dữ liệu «Gần đây» ---------------- */
    function docGanDay() {
        try { var a = JSON.parse(localStorage.getItem(KHOA_GANDAY) || "[]"); return Array.isArray(a) ? a.filter(function (x) { return x && x.href; }) : []; }
        catch (e) { return []; }
    }
    function luuGanDay(ds) { try { localStorage.setItem(KHOA_GANDAY, JSON.stringify(ds.slice(0, LUU_GANDAY))); } catch (e) { } }
    /** Ghi trang đang mở (mục menu đã khớp) lên đầu danh sách gần đây — gọi MỘT lần mỗi lần mở trang. */
    function ghiGanDay(muc) {
        if (!muc || !muc.href || !hopLe(muc.href)) return;
        var k = khoa(muc.href);
        var ds = docGanDay().filter(function (x) { return khoa(x.href) !== k; });
        ds.unshift({ href: muc.href, ten: muc.ten || "", icon: muc.icon || "", t: Date.now() });
        luuGanDay(ds);
    }

    /* ---------------- toast nhẹ (dùng toastr của theme nếu có) ---------------- */
    var henToast = 0;
    function baoNhe(chu) {
        if (w.toastr && w.toastr.info) { try { w.toastr.info(chu); return; } catch (e) { } }
        var t = d.getElementById("sbltToast");
        if (!t) { t = el("div", "sblt-toast"); t.id = "sbltToast"; t.setAttribute("role", "status"); t.setAttribute("aria-live", "polite"); d.body.appendChild(t); }
        t.textContent = chu; t.classList.add("hien");
        clearTimeout(henToast); henToast = setTimeout(function () { t.classList.remove("hien"); }, 2600);
    }

    /* ---------------- vẽ khu lối tắt ----------------
       cfg = {
         nhom:     <li class="sbm-ghim-nhom"> do sb-khung tạo (ô lọc menu tự ẩn khu này khi đang lọc),
         ghim:     [{ href, ten }] đã lọc quyền (≤ TOI_DA_GHIM),
         nhanGhim: HTML nhãn nhóm ghim («Đã ghim» / «Lối tắt theo vị trí» + nút «Về mẫu»),
         coQuyen:  { href → <a> mục trong cây } — chỉ hiện «Gần đây» có trong menu đã lọc quyền,
         icon:     function(href) → lớp FA5 của mục (từ sb-menu-bocuc),
         dangHref: href mục đang mở (để sáng đúng mục),
         boGhim:   function(href) — bỏ ghim (gọi doiGhim của sb-khung)
       } */
    var cfgCuoi = null, dsCfg = [];   // mọi khu đã vẽ (menu mới + menu cũ) để vẽ lại khi bật/tắt
    function ve(cfg) {
        cfgCuoi = cfg; dsCfg = dsCfg.filter(function (c) { return c.nhom !== cfg.nhom && c.nhom && c.nhom.isConnected; }); dsCfg.push(cfg);
        var nhom = cfg.nhom; if (!nhom) return;
        var hien = docHien();
        var ghim = hien.ghim ? (cfg.ghim || []).slice(0, TOI_DA_GHIM) : [];
        var khoaGhim = {}; ghim.forEach(function (g) { khoaGhim[khoa(g.href)] = 1; });
        var quyenTheoKhoa = {}; Object.keys(cfg.coQuyen || {}).forEach(function (h) { var k = khoa(h); if (k != null) quyenTheoKhoa[k] = h; });
        var kDang = cfg.dangHref ? khoa(cfg.dangHref) : null;

        var ganDay = docGanDay().filter(function (x) {
            var k = khoa(x.href); return k != null && !khoaGhim[k] && quyenTheoKhoa[k] && hopLe(x.href);
        }).slice(0, hien.ganday ? TOI_DA_GANDAY : 0);

        function mucHtml(x, loai) {
            var k = khoa(x.href), href = quyenTheoKhoa[k] || x.href;
            var ic = (cfg.icon && cfg.icon(href)) || x.icon || "";
            if (!ic || ic === "fa-circle") ic = loai === "ghim" ? "fa-thumbtack" : "fa-history";
            // 11/12/2026 (chủ dự án): mục lối tắt trùng trang đang mở chỉ tô NHẸ (.sblt-dang) — không mang .dang / aria-current
            // để không tranh mục thật trong cây (mục thật mới là mục được chọn + được cuộn vào giữa khung menu)
            var a = el("a", "sbm-muc sblt-muc sblt-muc--" + loai + (k === kDang ? " sblt-dang" : ""),
                "<i class='fas " + esc(ic) + " sblt-ic' aria-hidden='true'></i><span class='sblt-ten'>" + esc(x.ten) + "</span>" +
                (loai === "ghim" ? "<span class='sblt-bo' role='button' tabindex='-1' title='Bỏ ghim' aria-label='Bỏ ghim " + esc(x.ten) + "'><i class='fas fa-times' aria-hidden='true'></i></span>" : ""));
            a.href = href; a.title = x.ten + (loai === "ghim" ? " (đã ghim)" : " (gần đây)");
            a.setAttribute("data-sblt-href", href);
            return a;
        }

        nhom.classList.add("sblt");
        nhom.innerHTML = "";
        if (ghim.length) {
            nhom.appendChild(el("div", "sbm-nhan sbm-nhan--ghim sblt-nhan", cfg.nhanGhim || "Đã ghim"));
            var hg = el("div", "sbm-ghim-ds sblt-ds"); hg.setAttribute("role", "group"); hg.setAttribute("aria-label", "Chức năng đã ghim");
            ghim.forEach(function (g) { hg.appendChild(mucHtml(g, "ghim")); });
            nhom.appendChild(hg);
        }
        if (ganDay.length) {
            nhom.appendChild(el("div", "sbm-nhan sblt-nhan", "Gần đây"));
            var hd = el("div", "sblt-ds"); hd.setAttribute("role", "group"); hd.setAttribute("aria-label", "Chức năng mở gần đây");
            ganDay.forEach(function (x) { hd.appendChild(mucHtml(x, "ganday")); });
            nhom.appendChild(hd);
        }
        nhom.hidden = !ghim.length && !ganDay.length;

        if (!nhom.__sblt) {   // gắn một lần: nút ✕ bỏ ghim (bắt ở pha capture để không mở liên kết)
            nhom.__sblt = 1;
            nhom.addEventListener("click", function (e) {
                var bo = e.target.closest && e.target.closest(".sblt-bo"); if (!bo) return;
                e.preventDefault(); e.stopImmediatePropagation();
                var a = bo.closest("a"); if (a && cfgCuoi && cfgCuoi.boGhim) cfgCuoi.boGhim(a.getAttribute("data-sblt-href"));
            }, true);
        }
    }

    /* =================================================================================================
       MENU CŨ (#smartbee-left-tree) — người chọn «Dùng menu cũ» hoặc tắt khung giao diện (?sbkhung=0).
       Cùng dữ liệu với menu mới: ghim «SmartBee.UI:<user>:ghim» (+ lưu máy chủ SBBoCuc, lối tắt mẫu vị trí khi chưa ghim riêng),
       gần đây «…:ganday». Khu lối tắt là <li> đầu cây; liên kết KHÔNG mang lớp .nav-link → không lẫn vào đọc cây của sb-khung,
       ghi nhớ/khôi phục trang cuối, treeview AdminLTE. Nút 📌 gắn vào từng mục lá (span, không lồng button trong a).
       ================================================================================================= */
    function khoaLuu(k) { return "SmartBee.UI:" + NGUOI + ":" + k; }
    function khoaPath(href) {   // giống khoaUrl của sb-khung: đường dẫn chữ thường, bỏ «/» đầu-cuối và «/index»
        try { var u = new URL(href, location.href); return u.pathname.toLowerCase().replace(/\/+$/, "").replace(/\/index$/, "").replace(/^\//, ""); } catch (e) { return null; }
    }
    var cu = null;   // { goc, nhom, la: { khoa → a }, theoPath: { path → a }, mau }
    function coGhimRiengCu() { try { return localStorage.getItem(khoaLuu("ghim")) !== null; } catch (e) { return false; } }
    function dsGhimCu() {
        if (!coGhimRiengCu() && cu && cu.mau) {   // chưa ghim riêng → lối tắt theo mẫu vị trí (chỉ mục có trong cây đã lọc quyền)
            return cu.mau.map(function (g) { var a = cu.theoPath[khoaPath(g.href)]; return a ? { href: a.getAttribute("href"), ten: g.ten || tenLa(a) } : null; }).filter(Boolean);
        }
        try { var a = JSON.parse(localStorage.getItem(khoaLuu("ghim")) || "[]"); return Array.isArray(a) ? a : []; } catch (e) { return []; }
    }
    function tenLa(a) { var p = a.querySelector(":scope > p"); return ((p || a).textContent || "").replace(/\s+/g, " ").trim(); }
    function iconLa(a) {
        var i = a.querySelector(":scope > i.nav-icon, :scope > i.fas, :scope > i.fad, :scope > i.far");
        var m = i && String(i.className).match(/\bfa-(?!fw\b|lg\b|angle-left\b|angle-right\b)[a-z0-9-]+/);
        if (m) return m[0];
        var bc = w.SB_MENU_BOCUC, k = khoaPath(a.getAttribute("href")), kq = null;   // icon từ bản đồ bố cục (như menu mới)
        if (bc && bc.phanHe) bc.phanHe.some(function (ph) {
            return (ph.muc || []).some(function (m2) {
                if (!m2.icon || m2.nhan) return false;
                var ks = Array.isArray(m2.k) ? m2.k : [m2.k || (m2.url ? khoaPath(m2.url) : null)];
                if (ks.indexOf(k) >= 0) { kq = m2.icon; return true; } return false;
            });
        });
        return kq;
    }
    function veCu() {
        if (!cu) return;
        var ds = dsGhimCu().filter(function (g) { return cu.la[khoa(g.href)]; }).slice(0, TOI_DA_GHIM);
        var coQuyen = {}; Object.keys(cu.la).forEach(function (k) { coQuyen[cu.la[k].getAttribute("href")] = cu.la[k]; });
        var dang = cu.goc.querySelector("a.nav-link.active[href]");
        var theoHref = {}; Object.keys(coQuyen).forEach(function (h) { theoHref[h] = iconLa(coQuyen[h]); });
        ve({
            nhom: cu.nhom, ghim: ds, nhanGhim: coGhimRiengCu() || !cu.mau ? "Đã ghim" : "Lối tắt theo vị trí", coQuyen: coQuyen,
            icon: function (h) { return theoHref[h]; }, dangHref: dang ? dang.getAttribute("href") : null,
            boGhim: function (h) { var a = coQuyen[h]; if (a) doiGhimCu(a); }
        });
        var on = {}; ds.forEach(function (g) { on[khoa(g.href)] = 1; });
        Object.keys(cu.la).forEach(function (k) {
            var a = cu.la[k], nut = a.querySelector(".sblt-ghim-nut"), b = !!on[k];
            a.classList.toggle("sblt-da-ghim", b);
            if (nut) { nut.setAttribute("aria-pressed", b ? "true" : "false"); nut.title = b ? "Bỏ ghim" : "Ghim lên đầu menu"; }
        });
    }
    function doiGhimCu(a) {
        var href = a.getAttribute("href"), k = khoa(href), ds = dsGhimCu(), i = -1;
        ds.forEach(function (g, j) { if (khoa(g.href) === k) i = j; });
        if (i < 0 && ds.length >= TOI_DA_GHIM) { baoNhe("Chỉ ghim tối đa " + TOI_DA_GHIM + " chức năng"); return; }
        if (i >= 0) ds.splice(i, 1); else ds.push({ href: href, ten: tenLa(a) });
        ds = ds.slice(0, TOI_DA_GHIM);
        try { localStorage.setItem(khoaLuu("ghim"), JSON.stringify(ds)); } catch (e) { }
        veCu();
        // lưu ghim riêng lên máy chủ như sb-khung (máy khác / điện thoại cũng thấy); lỗi thì vẫn giữ ở máy này
        if (w.SBBoCuc && w.jQuery) w.SBBoCuc.lay().then(function (dl) { var r = w.jQuery.extend({}, (dl && dl.Rieng) || {}); r.LoiTat = ds; return w.SBBoCuc.luuRieng(r); });
    }
    function ganMenuCu() {
        var goc = d.getElementById("smartbee-left-tree"); if (!goc || goc.__sblt) return; goc.__sblt = 1;
        if (d.documentElement.classList.contains("sb-embed")) return;
        cu = { goc: goc, la: {}, theoPath: {}, mau: null };
        goc.querySelectorAll("a.nav-link[href]").forEach(function (a) {
            var h = a.getAttribute("href"); if (!h || h === "#") return;
            var li = a.parentElement; if (li && li.querySelector(":scope > ul.nav-treeview")) return;
            var k = khoa(h); if (k == null || cu.la[k]) return;
            cu.la[k] = a; var p = khoaPath(h); if (p != null && !cu.theoPath[p]) cu.theoPath[p] = a;
            var nut = el("span", "sblt-ghim-nut", "<i class='fas fa-thumbtack' aria-hidden='true'></i>");
            nut.setAttribute("role", "button"); nut.setAttribute("tabindex", "-1"); nut.setAttribute("aria-label", "Ghim / bỏ ghim");
            a.classList.add("sblt-co-ghim"); a.appendChild(nut);
        });
        cu.nhom = el("li", "sblt sblt-cu"); cu.nhom.hidden = true;
        goc.insertBefore(cu.nhom, goc.firstChild);
        // bấm 📌 trên cây: chặn mở liên kết + chặn handler ghi nhớ menu cũ (capture ở gốc chạy trước handler ủy quyền jQuery)
        goc.addEventListener("click", function (e) {
            var nut = e.target.closest && e.target.closest(".sblt-ghim-nut"); if (!nut) return;
            e.preventDefault(); e.stopImmediatePropagation(); doiGhimCu(nut.closest("a"));
        }, true);
        // khung giao diện tắt → sb-khung không ghi «Gần đây»: ghi theo mục lá đang sáng (do _Layout sync() đặt .active)
        if (!d.getElementById("sbMenuMoi")) {
            var dang = goc.querySelector("a.nav-link.active[href]");
            if (dang && dang.classList.contains("sblt-co-ghim")) ghiGanDay({ href: dang.getAttribute("href"), ten: tenLa(dang), icon: iconLa(dang) || "" });
        }
        veCu();
        if (w.SBBoCuc && w.jQuery) w.SBBoCuc.lay().then(function (dl) { cu.mau = ((dl && dl.BoCuc) || {}).LoiTat || null; veCu(); });
        // đổi «Menu mới / Menu cũ» ngay trong trang (không tải lại) → vẽ lại theo ghim mới nhất
        if (w.MutationObserver) new MutationObserver(function () { if (!d.documentElement.classList.contains("sb-menu-moi")) veCu(); })
            .observe(d.documentElement, { attributes: true, attributeFilter: ["class"] });
    }
    // sau sb-khung (đọc cây ở DOMContentLoaded) và sau sync() menu cũ của _Layout (jQuery ready) → hoãn một nhịp
    function henGanCu() { setTimeout(ganMenuCu, 0); }
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", henGanCu); else henGanCu();

    w.SBLoiTatMenu = { TOI_DA_GHIM: TOI_DA_GHIM, TOI_DA_GANDAY: TOI_DA_GANDAY, ghiGanDay: ghiGanDay, ve: ve, baoNhe: baoNhe, docGanDay: docGanDay, veMenuCu: veCu };
})(window, document);
