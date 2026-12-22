/* =====================================================================================================
   sb-home-thutu.js — 07/12/2026: THỨ TỰ TAB TRANG CHỦ (#sbHeroTabs, Views/NghiepVu/XuLyCongViec/Index.cshtml)
   Chủ dự án: «những tab nào cần thiết trên trang chủ thì cho sắp xếp thứ tự tab trước».
   0) Home luôn đứng đầu; tab ƯU TIÊN theo mẫu bố cục vị trí (màn đầu của mẫu) đứng ngay sau (07/12).
   1) Mặc định: tab CẦN THIẾT với người đang đăng nhập lên đầu — tab theo vai trò lần trước đã có quyền
      (Dự án của tôi · Kế toán – Quản lý · Chấm công · Dashboard) và tab lần trước có việc chờ (số đỏ) — rồi các tab còn lại.
   2) Người dùng tự đổi thứ tự: nút ⇅ cuối dãy tab → khung «Sắp xếp tab» (kéo thả / ▲▼, «Về mặc định», ✕ / Esc / bấm nền).
      Nhớ theo tài khoản (localStorage SmartBee.UI:<user>:homeTab*). Chỉ xếp lại tab — KHÔNG cấp quyền: tab vẫn ẩn/hiện theo
      quyền như cũ (mã trong Index.cshtml); tab vai trò lần trước đã có quyền được giữ chỗ mờ khi đang xét quyền (chống nhảy),
      xét xong không có quyền thì tự ẩn.
   Nạp ĐỒNG BỘ ngay sau </nav> → thứ tự đặt trước khi vẽ (không nhảy). Không jQuery ở phần đầu.
   ===================================================================================================== */
(function (w, d) {
    "use strict";
    var nav = d.getElementById("sbHeroTabs"); if (!nav || nav.__sbThuTu) return; nav.__sbThuTu = 1;
    var u = (d.documentElement.getAttribute("data-sb-user") || "").toLowerCase() || "anonymous", P = "SmartBee.UI:" + u + ":homeTab";
    // thứ tự gốc (= thứ tự trong view trước 07/12, bỏ dact/ql lên trên) — tab vai trò theo mức cần thiết
    var VAI = ["dact", "ql", "chamcong", "dieuhanh"], GOC = ["home", "viec", "diem", "ban", "luong", "congtoi"];
    function doc(k) { try { return JSON.parse(localStorage.getItem(P + k) || "null"); } catch (e) { return null; } }
    function ghi(k, v) { try { if (v == null) localStorage.removeItem(P + k); else localStorage.setItem(P + k, JSON.stringify(v)); } catch (e) { } }
    function ds() { var a = [], c = nav.children; for (var i = 0; i < c.length; i++) if (c[i].hasAttribute("data-htab")) a.push(c[i]); return a; }
    function ma(b) { return b.getAttribute("data-htab"); }
    function hien(b) { return !b.hidden || b.classList.contains("sbh-tab--doan"); }
    function coDem(b) { var s = b.querySelector(".sbh-dem"); return !!(s && !s.hidden && (s.textContent || "").trim() && s.textContent.trim() !== "0"); }

    /* ---------- tab ƯU TIÊN theo mẫu bố cục vị trí (sb-bocuc.js, 07/12 chủ dự án «tab nào ưu tiên thì đưa lên đầu tiên») ----------
       = màn đầu của mẫu (máy tính ManDau / điện thoại ManDauDt) nếu là một tab trang chủ; lấy đồng bộ từ sbBoCucTab (vừa đăng nhập) hoặc bản nhớ
       sbBoCuc:<user> (sessionStorage), nhớ lại theo tài khoản (homeTabUuTien) cho lần mở sau; mẫu «Trang dùng lần trước» → tab tự bấm lần trước. */
    function laDt() { return w.matchMedia ? w.matchMedia("(max-width: 767.98px)").matches : w.innerWidth < 768; }
    function tabTuUrl(h) {
        try { var x = new URL(h, location.href); if (x.origin !== location.origin) return null; var p = x.pathname.toLowerCase().replace(/\/+$/, "").replace(/\/index$/, "").replace(/^\//, "");
            if (p !== "" && p !== "home" && p !== "xulycongviec") return null; var t = x.searchParams.get("tab") || "home"; return t === "luongtoi" ? "luong" : t; } catch (e) { return null; }
    }
    function uuTienTu(bc) { if (!bc) return undefined; if (bc.MoGanNhat) return doc("Mo") || null; var m = laDt() ? bc.ManDauDt || bc.ManDau : bc.ManDau; return m ? tabTuUrl(m) : null; }
    var uuTien = (function () {
        var t;
        try { t = sessionStorage.getItem("sbBoCucTab"); if (t === "luongtoi") t = "luong"; } catch (e) { }
        if (!t) try { var c = JSON.parse(sessionStorage.getItem("sbBoCuc:" + (u === "anonymous" ? "" : u)) || "null"); if (c && c.d) t = uuTienTu(c.d.BoCuc); } catch (e) { }
        if (t === undefined || t === "") t = doc("UuTien");
        if (t && !/^[a-z]+$/.test(t)) t = null;
        ghi("UuTien", t || null); return t || null;
    })();

    /* ---------- thứ tự mặc định: tab ưu tiên theo mẫu → cần thiết → còn lại ---------- */
    function macDinh() {
        var co = doc("Co") || [], cho = doc("Cho") || [], dau = [], giua = [], sau = [];
        VAI.forEach(function (k) { (co.indexOf(k) >= 0 || cho.indexOf(k) >= 0 ? dau : sau).push(k); });   // tab vai trò chưa biết có quyền: cuối (hiện muộn không đẩy tab khác)
        GOC.forEach(function (k) { (cho.indexOf(k) >= 0 ? dau : giua).push(k); });
        var o = dau.concat(giua, sau);
        if (uuTien) { o = o.filter(function (k) { return k !== uuTien; }); o.unshift(uuTien); }
        // 12/12/2026 tối: Ban Giám đốc không có tab Home (máy chủ không vẽ) → «Tổng quan» (dieuhanh) đứng đầu
        var dau1 = nav.querySelector("[data-htab=home]") ? "home" : "dieuhanh";
        o = o.filter(function (k) { return k !== dau1; }); o.unshift(dau1);   // 07/12 chủ dự án «tab home đưa lên đầu tiên»: Home («Hôm nay» tự học) luôn đứng đầu, tab ưu tiên theo mẫu đứng thứ hai
        return o;
    }
    function thuTu() {
        var r = doc("ThuTu"), md = macDinh();
        if (!r || !r.length) return md;
        md.forEach(function (k, i) { if (r.indexOf(k) < 0) { var truoc = md[i - 1], j = truoc ? r.indexOf(truoc) : -1; r.splice(j + 1, 0, k); } });   // tab mới chưa có trong thứ tự đã lưu: chen sau tab đứng trước nó ở mặc định
        return r;
    }
    var nutXep;
    function ap() {
        var m = {}, l = ds(); l.forEach(function (b) { m[ma(b)] = b; });
        var o = thuTu(); l.forEach(function (b) { if (o.indexOf(ma(b)) < 0) o.push(ma(b)); });   // tab lạ (thêm sau) giữ cuối
        o.forEach(function (k) { if (m[k]) nav.appendChild(m[k]); });
        if (nutXep) nav.appendChild(nutXep);
    }

    /* ---------- giữ chỗ tab vai trò đã có quyền lần trước (mờ, không bấm) đến khi mã quyền xác nhận ---------- */
    var coTruoc = doc("Co") || [];
    ds().forEach(function (b) { var k = ma(b); if (k !== "dact" && VAI.indexOf(k) >= 0 && b.hidden && coTruoc.indexOf(k) >= 0) b.classList.add("sbh-tab--doan"); });   // dact đã tự hiện theo sbDactCo

    nutXep = d.createElement("button");
    nutXep.type = "button"; nutXep.className = "sbh-tab sbh-xep"; nutXep.setAttribute("aria-haspopup", "dialog");
    nutXep.title = "Sắp xếp thứ tự tab"; nutXep.setAttribute("aria-label", "Sắp xếp thứ tự tab Trang chủ");
    nutXep.innerHTML = "<i class='fas fa-sort-amount-down' aria-hidden='true'></i>";
    ap();
    // mẫu đổi (quản lý vừa gán mẫu khác / «Về mẫu của vị trí») → lấy lại sau khi trang nạp, đổi tab ưu tiên thì xếp lại (chỉ khi chưa xếp riêng)
    function xetMau() {
        if (!w.SBBoCuc || !w.SBBoCuc.lay) return;
        w.SBBoCuc.lay().then(function (dl) {
            var t = uuTienTu(dl && dl.BoCuc); if (t === undefined) return; if (t && !/^[a-z]+$/.test(t)) t = null;
            if ((t || null) === uuTien) return; uuTien = t || null; ghi("UuTien", uuTien);
            if (!(doc("ThuTu") || []).length) { ap(); cuonToi(nav.querySelector("[data-htab].is-on")); }
            if (moKhung) veDs();
        });
    }
    if (d.readyState === "complete") setTimeout(xetMau, 300); else w.addEventListener("load", function () { setTimeout(xetMau, 300); });
    // tab đang mở luôn nằm trong vùng thấy của dãy tab (điện thoại: Home có thể đứng sau các tab cần thiết) — chỉ cuộn ngang dãy tab, không cuộn trang
    function cuonToi(b) {
        if (!b || b.hidden || nav.scrollWidth <= nav.clientWidth) return;
        var x = b.offsetLeft - nav.offsetLeft, chua = nutXep.offsetWidth + 8;
        if (x < nav.scrollLeft) nav.scrollLeft = Math.max(0, x - 8); else if (x + b.offsetWidth > nav.scrollLeft + nav.clientWidth - chua) nav.scrollLeft = x + b.offsetWidth - nav.clientWidth + chua;
    }
    cuonToi(nav.querySelector("[data-htab].is-on"));
    function cuonOn() { cuonToi(nav.querySelector("[data-htab].is-on")); }
    if (d.fonts && d.fonts.ready) d.fonts.ready.then(cuonOn);   // phông nạp xong tab rộng ra
    if (d.readyState !== "complete") w.addEventListener("load", function () { cuonOn(); setTimeout(cuonOn, 1700); }); else setTimeout(cuonOn, 1700);

    /* ---------- ghi nhận «có quyền» + «có việc chờ» cho lần sau ---------- */
    var hen = null, xetXong = false;
    function nhoLai() {
        clearTimeout(hen); hen = setTimeout(function () {
            var co = [], cho = [];
            ds().forEach(function (b) { var k = ma(b); if (VAI.indexOf(k) >= 0 && !b.hidden) co.push(k); if (!b.hidden && coDem(b)) cho.push(k); });
            if (xetXong) ghi("Co", co); else ghi("Co", (doc("Co") || []).filter(function (k) { return co.indexOf(k) < 0; }).concat(co));   // chưa xét xong: chỉ thêm, không bớt
            ghi("Cho", cho);
            if (!xetXong) cuonToi(nav.querySelector("[data-htab].is-on"));   // tab hiện muộn (đang xét quyền) đẩy tab đang mở đi → kéo lại vào vùng thấy
            if (moKhung) veDs();
        }, 300);
    }
    try {
        new MutationObserver(function (ms) {
            var doiTab = false;
            ms.forEach(function (m) {
                var b = m.target; if (!(b.hasAttribute && b.hasAttribute("data-htab"))) { if (m.type !== "attributes" || m.attributeName === "hidden") doiTab = true; return; }
                if (m.attributeName === "class") { if (b.classList.contains("is-on") && (m.oldValue || "").indexOf("is-on") < 0) cuonToi(b); return; }
                doiTab = true; if (!b.hidden) b.classList.remove("sbh-tab--doan");
            });
            if (doiTab) nhoLai();
        }).observe(nav, { subtree: true, attributes: true, attributeFilter: ["hidden", "class"], attributeOldValue: true, childList: true, characterData: true });
    } catch (e) { }
    function ketThucXet() {   // mã quyền đã có đủ thời gian (DashboardQuyen, coQuanLy, coQuyen, menu trái 1,5s) → bỏ giữ chỗ tab không còn quyền
        xetXong = true;
        ds().forEach(function (b) { if (b.hidden) b.classList.remove("sbh-tab--doan"); });
        nhoLai();
    }
    if (d.readyState === "complete") setTimeout(ketThucXet, 8000); else w.addEventListener("load", function () { setTimeout(ketThucXet, 8000); });

    /* ---------- khung «Sắp xếp tab» ---------- */
    var moKhung = null;
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function ten(b) { var c = b.cloneNode(true), s = c.querySelectorAll(".sbh-dem"); for (var i = 0; i < s.length; i++) s[i].remove(); return (c.textContent || "").trim(); }
    function icon(b) { var i = b.querySelector("i"); return i ? i.className : "fas fa-folder"; }
    function hienDs() { return ds().filter(hien); }
    function luu(o) { ghi("ThuTu", o); ap(); }
    function doi(k, buoc) {   // ▲▼: đổi chỗ với tab ĐANG HIỆN kề bên (tab ẩn giữ vị trí tương đối)
        var l = ds().map(ma), h = hienDs().map(ma), i = h.indexOf(k), j = i + buoc; if (i < 0 || j < 0 || j >= h.length) return;
        var a = l.indexOf(k), b = l.indexOf(h[j]); l[a] = h[j]; l[b] = k; luu(l); veDs();
    }
    function datTruoc(k, truocK) {   // kéo thả: đặt k ngay trước truocK (null = cuối)
        var l = ds().map(ma).filter(function (x) { return x !== k; }), j = truocK ? l.indexOf(truocK) : l.length; if (j < 0) j = l.length;
        l.splice(j, 0, k); luu(l); veDs();
    }
    function veDs() {
        if (!moKhung) return;
        var h = hienDs(), coRieng = !!(doc("ThuTu") || []).length;
        moKhung.querySelector(".sbhx-ds").innerHTML = h.map(function (b, i) {
            var k = ma(b);
            return "<li class='sbhx-dong" + (b.classList.contains("is-on") ? " is-on" : "") + "' draggable='true' data-k='" + E(k) + "'>" +
                "<span class='sbhx-keo' aria-hidden='true' title='Kéo để đổi chỗ'><i class='fas fa-grip-vertical'></i></span>" +
                "<span class='sbhx-so'>" + (i + 1) + "</span><i class='" + E(icon(b)) + " sbhx-ic' aria-hidden='true'></i><span class='sbhx-ten'>" + E(ten(b)) + "</span>" +
                "<button type='button' class='sbhx-nut' data-len='" + E(k) + "'" + (i ? "" : " disabled") + " aria-label='Đưa «" + E(ten(b)) + "» lên trước' title='Lên trước'><i class='fas fa-chevron-up' aria-hidden='true'></i></button>" +
                "<button type='button' class='sbhx-nut' data-xuong='" + E(k) + "'" + (i < h.length - 1 ? "" : " disabled") + " aria-label='Đưa «" + E(ten(b)) + "» ra sau' title='Ra sau'><i class='fas fa-chevron-down' aria-hidden='true'></i></button></li>";
        }).join("");
        moKhung.querySelector("[data-vemd]").disabled = !coRieng;
        moKhung.querySelector(".sbhx-ghi").textContent = coRieng ? "Đang dùng thứ tự riêng của bạn (nhớ theo tài khoản)." : "Đang dùng thứ tự mặc định: " + (uuTien ? "Home đứng đầu, rồi tab ưu tiên theo vị trí của bạn, rồi " : "") + "tab cần thiết với bạn (theo quyền, có việc chờ) xếp trước.";
    }
    function dong() {
        if (!moKhung) return; moKhung.remove(); moKhung = null;
        d.removeEventListener("keydown", phim, true); d.removeEventListener("mousedown", ngoai, true); d.removeEventListener("touchstart", ngoai, true);
        nutXep.setAttribute("aria-expanded", "false"); try { nutXep.focus(); } catch (e) { }
    }
    function phim(e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } }
    function ngoai(e) { if (moKhung && !moKhung.contains(e.target) && !nutXep.contains(e.target)) dong(); }
    function viTri() {
        if (!moKhung) return;
        if (w.matchMedia && w.matchMedia("(max-width: 767.98px)").matches) { moKhung.style.left = moKhung.style.top = moKhung.style.right = ""; return; }
        var r = nutXep.getBoundingClientRect(), W = moKhung.offsetWidth;
        moKhung.style.top = Math.min(r.bottom + 6, w.innerHeight - moKhung.offsetHeight - 10) + "px";
        moKhung.style.left = Math.max(10, Math.min(r.right - W, w.innerWidth - W - 10)) + "px";
    }
    function mo() {
        if (moKhung) return dong();
        moKhung = d.createElement("div"); moKhung.className = "sbhx"; moKhung.setAttribute("role", "dialog"); moKhung.setAttribute("aria-label", "Sắp xếp tab Trang chủ");
        moKhung.innerHTML = "<div class='sbhx-dau'><b><i class='fas fa-sort-amount-down' aria-hidden='true'></i> Sắp xếp tab</b>" +
            "<button type='button' class='sbhx-tat' data-dong aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<p class='sbhx-ghi'></p><ol class='sbhx-ds'></ol>" +
            "<div class='sbhx-chan'><button type='button' class='sbhx-nutchu' data-vemd><i class='fas fa-undo' aria-hidden='true'></i> Về mặc định</button>" +
            "<button type='button' class='sbhx-nutchu sbhx-nutchu--chinh' data-dong><i class='fas fa-check' aria-hidden='true'></i> Xong</button></div>";
        d.body.appendChild(moKhung); veDs(); viTri(); nutXep.setAttribute("aria-expanded", "true");
        d.addEventListener("keydown", phim, true); d.addEventListener("mousedown", ngoai, true); d.addEventListener("touchstart", ngoai, true);
        moKhung.addEventListener("click", function (e) {
            var t = e.target.closest ? e.target.closest("button") : null; if (!t || t.disabled) return;
            if (t.hasAttribute("data-dong")) return dong();
            if (t.hasAttribute("data-vemd")) { ghi("ThuTu", null); ap(); veDs(); return; }
            var k = t.getAttribute("data-len"); if (k) { doi(k, -1); focusNut(k, "len"); return; }
            k = t.getAttribute("data-xuong"); if (k) { doi(k, 1); focusNut(k, "xuong"); }
        });
        // kéo thả (máy tính); điện thoại dùng ▲▼
        var keo = null;
        moKhung.addEventListener("dragstart", function (e) { var li = e.target.closest && e.target.closest("[data-k]"); if (!li) return; keo = li.getAttribute("data-k"); li.classList.add("is-keo"); try { e.dataTransfer.effectAllowed = "move"; e.dataTransfer.setData("text/plain", keo); } catch (x) { } });
        moKhung.addEventListener("dragover", function (e) {
            if (!keo) return; var li = e.target.closest && e.target.closest("[data-k]"); e.preventDefault();
            [].forEach.call(moKhung.querySelectorAll(".is-tren,.is-duoi"), function (x) { x.classList.remove("is-tren", "is-duoi"); });
            if (li && li.getAttribute("data-k") !== keo) { var r = li.getBoundingClientRect(); li.classList.add(e.clientY < r.top + r.height / 2 ? "is-tren" : "is-duoi"); }
        });
        moKhung.addEventListener("drop", function (e) {
            if (!keo) return; e.preventDefault();
            var li = moKhung.querySelector(".is-tren,.is-duoi"), k = keo; keo = null; if (!li) return veDs();
            var truoc = li.classList.contains("is-tren") ? li.getAttribute("data-k") : (li.nextElementSibling ? li.nextElementSibling.getAttribute("data-k") : null);
            if (!truoc) { var h = hienDs().map(ma), cuoi = h[h.length - 1], l = ds().map(ma), sau = l[l.indexOf(cuoi) + 1]; truoc = sau || null; }   // sau tab hiện cuối
            datTruoc(k, truoc === k ? null : truoc);
        });
        moKhung.addEventListener("dragend", function () { keo = null; veDs(); });
        var f = moKhung.querySelector(".sbhx-tat"); if (f) f.focus();
    }
    function focusNut(k, loai) { if (!moKhung) return; var n = moKhung.querySelector("[data-k='" + k + "'] [data-" + loai + "]"); if (n && !n.disabled) n.focus(); else { n = moKhung.querySelector("[data-k='" + k + "'] button:not([disabled])"); if (n) n.focus(); } }
    nutXep.addEventListener("click", mo);

    /* ---------- tab MỞ khi vào trang chủ (07/12, đề nghị phiên chấm công: sontc đăng nhập phải bấm thêm «Dự án của tôi») ----------
       Ưu tiên: ?tab= › mẫu bố cục sau đăng nhập (sbBoCucTab) › «Mở bàn này khi vào trang chủ» (Kế toán – Quản lý) — các lối này mã cũ tự lo —
       › tab người dùng TỰ BẤM lần trước (nhớ theo tài khoản, homeTabMo) › tab ưu tiên theo mẫu (homeTabUuTien) › người quản lý chấm công (sbDactCo:<user> / SBChamNhanh.coQuyen) → «Dự án của tôi» › Home. */
    var tuBam = false, tabMo = null;
    nav.addEventListener("click", function (e) {
        var b = e.target.closest ? e.target.closest("[data-htab]") : null; if (!b || !e.isTrusted) return;
        tuBam = true; ghi("Mo", ma(b));
    });
    (function () {
        var q = new URLSearchParams(location.search);
        if (q.get("tab")) return;
        if (!w.SB_HOME_MO_TAB_KHAC) return;   // 07/12 chủ dự án «Mở Home»: vào trang chủ luôn mở Home («Hôm nay» tự học); không tự mở tab nhớ / tab mẫu / Dự án của tôi (đặt cờ này = true để bật lại)
        try { if (sessionStorage.getItem("sbBoCucTab")) return; if (localStorage.getItem("SmartBee.UI:" + u + ":banQlMoDau") === "1") return; } catch (e) { }
        var nho = doc("Mo"), dact = false; try { dact = localStorage.getItem("sbDactCo:" + (u === "anonymous" ? "" : u)) === "1"; } catch (e) { }
        tabMo = nho || (uuTien && uuTien !== "home" ? uuTien : null) || (dact ? "dact" : null);   // 07/12: chưa tự bấm tab nào → mở tab ưu tiên theo mẫu (đứng đầu dãy)
        function cho(k, n) {   // đợi tab hiện (mã quyền cũ) rồi mở — người dùng đã tự bấm tab khác thì thôi
            if (tuBam || !w.sbHomeTabMo) return;
            var b = nav.querySelector("[data-htab='" + k + "']"), on = nav.querySelector("[data-htab].is-on");
            if (on && ma(on) !== "home") return;   // lối khác đã mở tab
            if (b && !b.hidden && !b.classList.contains("sbh-tab--doan") && (k !== "dact" || w.SBDaCuaToi)) { if (k !== "home") w.sbHomeTabMo(k, false); return; }
            if (n < 60) setTimeout(function () { cho(k, n + 1); }, 100);
            else if (k === tabMo && k !== "dact" && dact) cho("dact", 0);   // tab nhớ / tab ưu tiên không còn quyền → về lối vai trò   // tab nhớ không còn quyền → về lối vai trò
        }
        function batDau() {
            if (tabMo) return cho(tabMo, 0);
            // chưa nhớ gì, chưa có cờ: hỏi quyền quản lý chấm công (cùng lệnh đã nhớ của lối vào) — có thì mở «Dự án của tôi»
            var n = 0; (function doi() {
                if (w.SBChamNhanh && SBChamNhanh.coQuyen) { SBChamNhanh.coQuyen().then(function (co) { if (co && !doc("Mo")) { tabMo = "dact"; cho("dact", 0); } }); return; }
                if (++n < 50) setTimeout(doi, 100);
            })();
        }
        if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", function () { setTimeout(batDau, 0); }); else setTimeout(batDau, 0);
    })();
    w.addEventListener("resize", viTri);
    w.SBHomeThuTu = { ap: ap, mo: mo, macDinh: macDinh };
})(window, document);
