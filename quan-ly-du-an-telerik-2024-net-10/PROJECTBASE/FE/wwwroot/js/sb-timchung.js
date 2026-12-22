/* sb-timchung.js (03/12/2026) — THANH TÌM CHUNG 2 CHẾ ĐỘ trên thanh «Hỏi AI» (sb-ai.js dựng nút [+] [Tìm | AI] ô nhập [→])
   ▸ «Tìm kiếm» (MẶC ĐỊNH): thay ô tìm kiếm danh sách của trang đang mở — nhận ô tìm của phần đang xem, ẨN ô đó (tiết kiệm diện tích),
     gõ trên thanh → đẩy sang ô của trang (input/keyup: lọc tức thì), Enter → «chốt» (bấm nút tìm cạnh ô, hoặc change + Enter), xoá trắng → trả danh sách.
     Gợi ý xổ xuống: Tìm trong trang · chức năng khớp trong menu · Hỏi AI. Trang không có ô tìm → tìm chức năng trong menu.
   ▸ «AI Mode»: như cũ — Enter / → hỏi trợ lý AI.
   Nhớ chế độ theo từng trang (localStorage). Phím: «/» = Tìm (khi không đang gõ), Ctrl/⌘+K = đổi chế độ.
   Quy tắc nhận ô (rà 143 trang 03/12): #TextSearch ưu tiên; ô bị ẩn chỉ vì khung lọc thu gọn (collapse, panel search/filter, dropdown-menu, sb-otim) vẫn nhận;
   bỏ ô cây (id *tree*), ô trong cột bên (aside, *-side, sidebar, tree… trong vùng nội dung), popup / k-window, [data-sb-tim-rieng]; header/nav TRONG trang vẫn xét.
   Ẩn bằng inline display:none !important (theme có quy tắc mức id); cha grid → ô giữ chỗ cao 0; cha trống sau khi ẩn → ẩn luôn (≤ 3 cấp).
   Trang nhúng (sb-embed, thanh bị ẩn) giữ nguyên ô tìm riêng. Màu theo theme-*. */
(function (w, d) {
    "use strict";
    if (w.SBTimChung) return;
    var CHON = "#TextSearch, input[type=search], input[placeholder*='Tìm' i], input[placeholder*='tìm' i], input[placeholder*='Search' i]";
    // header/nav TRONG trang (vd <header class="qv-dau"> QLCV Pro) vẫn xét; chỉ loại khung ứng dụng
    var LOAI = "#sbAiBar, #sbAiPanel, #sbHelpDrawer, .main-header, .navbar, .main-footer, .main-sidebar, .modal, .k-window, .k-popup, .k-animation-container, .k-grid-filter-menu, .k-filter-menu, .k-dropdown-wrap, .k-multiselect, .k-combobox, [data-sb-tim-rieng], .sbcg, .chc-tim, .sbh-search";
    var COT_BEN = "aside, [class*='-side'], [class*='sidebar'], [class*='tree'], [class*='-cay']:not([class*='khong-cay']), [id*='Tree'], [id*='tree']";   // [04/12] «ts-khong-cay» (Tài sản, không có cây) không phải cột cây
    var AN_CHO_PHEP = ".collapse, .accordion-collapse, .sb-tim-an, .sb-otim, .sb-otim-nhom, .dropdown-menu, [id*='search' i], [id*='filter' i], [class*='search-'], [class*='filter-'], [class*='-filter'], [class*='bo-loc']";
    var bar, inp, ds, dich = null, chon = 0, muc = [], menu = null, hen, che = "tim";

    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase().trim(); }
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    /* ---------- 03/12/2026: TÌM THÔNG MINH ----------
       • không dấu, không phân biệt hoa thường, thứ tự từ tuỳ ý (mọi từ đều phải khớp)
       • viết tắt chữ đầu: «hddt» → Hoá đơn điện tử, «ttns» → Thông tin nhân sự; viết tắt quen dùng (ns, nv, tk, cp, dt, hd…)
       • gõ sai 1–2 ký tự: «nguyen» ~ «nguyn», «thanh toan» ~ «thnah toan»
       • số bỏ dấu chấm/phẩy ngăn cách: «1.500.000» = «1500000»; ngày «1/12» = «01/12» */
    var TAT = { ns: "nhan su", nv: "nhan vien", tk: "tai khoan", cp: "chi phi", dt: "doanh thu", hd: "hoa don|hop dong", hddt: "hoa don dien tu", hdld: "hop dong lao dong",
        tt: "thanh toan|thong tin", da: "du an", kh: "khach hang", ncc: "nha cung cap", bh: "bao hiem", bhxh: "bao hiem xa hoi", tncn: "thue thu nhap ca nhan", gtgt: "gia tri gia tang", cv: "cong viec", pb: "phong ban", ts: "tai san", tu: "tam ung", pc: "phu cap" };
    function chuan(s) {
        return boDau(s).replace(/(\d)[.,](?=\d{3}\b)/g, "$1").replace(/\b0+(\d)(?=\/)/g, "$1").replace(/[^a-z0-9/@]+/g, " ").replace(/\s+/g, " ").trim();
    }
    function chuDau(k) { return k.split(" ").map(function (x) { return x.charAt(0); }).join(""); }
    function lech(a, b, toiDa) {   // khoảng cách sửa (Levenshtein) có ngưỡng
        if (Math.abs(a.length - b.length) > toiDa) return toiDa + 1;
        var tr = [], i, j; for (j = 0; j <= b.length; j++) tr[j] = j;
        for (i = 1; i <= a.length; i++) {
            var cu = tr[0], nho = i; tr[0] = i;
            for (j = 1; j <= b.length; j++) { var t = tr[j]; tr[j] = Math.min(tr[j] + 1, tr[j - 1] + 1, cu + (a.charAt(i - 1) === b.charAt(j - 1) ? 0 : 1)); cu = t; nho = Math.min(nho, tr[j]); }
            if (nho > toiDa) return toiDa + 1;
        }
        return tr[b.length];
    }
    function khopTu(z, k, cd, tuK) {
        if (k.indexOf(z) >= 0) return true;
        if (TAT[z] && TAT[z].split("|").some(function (x) { return k.indexOf(x) >= 0; })) return true;
        if (z.length >= 2 && /^[a-z]+$/.test(z) && cd.indexOf(z) >= 0) return true;
        if (z.length >= 4 && !/\d/.test(z)) { var td = z.length >= 7 ? 2 : 1; var sx = z.split("").sort().join("");
            return tuK.some(function (w2) { return w2.length >= 3 && (lech(z, w2, td) <= td || (w2.length === z.length && w2.split("").sort().join("") === sx && lech(z, w2, 2) <= 2)); }); }   // gõ sai / đảo 2 chữ cạnh nhau
        return false;
    }
    function khopThongMinh(q, k) {   // k đã qua chuan()
        var tu = chuan(q).split(" ").filter(Boolean); if (!tu.length) return true;
        var cd = chuDau(k), tuK = k.split(" ");
        return tu.every(function (z) { return khopTu(z, k, cd, tuK); });
    }
    function hien(e) { return !!(e && (e.offsetWidth || e.offsetHeight || e.getClientRects().length)); }
    function thanhHien() { return bar && hien(bar) && !d.documentElement.classList.contains("sb-embed"); }
    function vungNoiDung() { return d.getElementById("idpagebodywrapper") || d.querySelector(".content-wrapper") || d.body; }

    // ---------- nhận ô tìm của trang ----------
    function laOTim(e) { return !!e && e.tagName === "INPUT" && !/^(hidden|checkbox|radio)$/i.test(e.type) && !e.readOnly && !e.disabled && !e.closest(LOAI); }
    function thuocTrang(e) {
        if (hien(e)) return true;
        for (var x = e; x && x !== d.body; x = x.parentElement) {
            if (x !== e && hien(x)) return true;
            if (x === e) continue;
            if (getComputedStyle(x).display === "none" && !x.matches(AN_CHO_PHEP)) return false;
        }
        return false;
    }
    function timO() {
        var r = vungNoiDung(), list = r.querySelectorAll(CHON), tot = null, ao = null;
        for (var i = 0; i < list.length; i++) {
            var e = list[i];
            if (!laOTim(e) || /tree/i.test(e.id || "")) continue;
            var ben = e.closest(COT_BEN); if (ben && ben !== r && r.contains(ben)) continue;
            if (!thuocTrang(e)) continue;
            if (e.id === "TextSearch") return e;
            if (e.hasAttribute("data-sb-tim-ao")) { if (!ao) ao = e; continue; }   // ô ảo của lưới: chỉ dùng khi trang không có ô tìm thật
            if (!tot) tot = e;
        }
        return tot || ao;
    }

    /* ---------- 03/12/2026: màn danh sách KHÔNG có ô tìm → thanh lọc thẳng lưới Kendo chính ----------
       Tạo ô ảo (ẩn) ngay trước lưới, sb-timchung đẩy chữ vào như ô thật. Lọc không dấu, mọi từ phải có trong các cột dữ liệu của dòng.
       Lưới phân trang ở máy chủ (serverPaging/serverFiltering): chỉ lọc các dòng đang tải (ẩn dòng không khớp, báo «trong trang hiện tại»);
       lưới dữ liệu tại trình duyệt: lọc toàn bộ bằng dataSource.filter (giữ nguyên bộ lọc sẵn có, xoá chữ → trả lại). */
    function luoiChinh() {
        var r = vungNoiDung(), tot = null, dt = 0;
        r.querySelectorAll(".k-grid").forEach(function (el) {
            if (!hien(el) || el.closest(LOAI) || el.closest("[data-sb-tim-rieng]")) return;
            var ben = el.closest(COT_BEN); if (ben && ben !== r && r.contains(ben)) return;
            if (el.parentElement && el.parentElement.closest(".k-grid")) return;   // lưới con (chi tiết dòng)
            var g = w.jQuery && w.jQuery(el).data("kendoGrid"); if (!g || !g.dataSource) return;
            var b = el.getBoundingClientRect(), s = b.width * b.height; if (b.width < 240 || s <= dt) return;
            tot = g; dt = s;
        });
        return tot;
    }
    function khoaDong(g, x) {
        var t = [];
        (function di(cs) { (cs || []).forEach(function (c) { if (c.columns) di(c.columns); else if (c.field && !c.hidden) {
            var v; try { v = w.kendo.getter(c.field)(x); } catch (e) { v = null; }
            if (v == null || v === "") return;
            if (v instanceof Date) v = w.kendo.toString(v, "dd/MM/yyyy");
            else if (c.values && c.values.length) { var m = c.values.filter(function (z) { return z.value == v; })[0]; if (m) v = m.text; }
            t.push(String(v));
        } }); })(g.columns);
        return chuan(t.join(" "));
    }
    function locLuoi(g, q) {
        var ds = g.dataSource, tu = boDau(q).split(/\s+/).filter(Boolean), op = ds.options || {}, may = !!(op.serverPaging || op.serverFiltering);
        g.__sbTimQ = q;
        if (!g.__sbTimGan) {
            g.__sbTimGan = true;
            g.bind("dataBound", function () { if (g.__sbTimQ && (g.__sbTimMay || g.__sbTimThieu)) setTimeout(function () { locLuoi(g, g.__sbTimQ); }, 0); });
        }
        g.__sbTimMay = may;
        if (may) {   // chỉ trong các dòng đã tải
            var con = 0;
            g.tbody.children("tr[data-uid]").each(function () {
                var x = g.dataItem(this), k = x ? khoaDong(g, x) : "", ok = !tu.length || khopThongMinh(q, k);
                g.wrapper.find("tr[data-uid='" + this.getAttribute("data-uid") + "']").toggleClass("sb-tim-loc-an", !ok); if (ok) con++;
            });
            g.wrapper.find(".sb-tim-loc-bao").remove();
            if (tu.length) g.wrapper.find(".k-grid-content").first().prepend("<div class='sb-tim-loc-bao' role='status'><i class='fas fa-filter'></i> " + con + " dòng khớp «" + E(q) + "» trong trang đang xem — chuyển trang để tìm tiếp</div>");
            return;
        }
        var goc = g.__sbTimGoc;
        if (goc === undefined) { var f = ds.filter(); goc = g.__sbTimGoc = f && f.filters && f.filters.length ? f : null; }
        if (!tu.length) { g.__sbTimGoc = undefined; g.__sbTimQ = ""; ds.filter(goc || []); return; }
        var thieu = false;
        ds.data().forEach(function (x) { if (x.__sbk === undefined) { x.__sbk = khoaDong(g, x); thieu = true; } });
        g.__sbTimThieu = false;
        var moi = { logic: "and", filters: [{ field: "__sbk", operator: function (k) { return khopThongMinh(q, k || ""); }, value: q }] };   // toán tử hàm: tìm thông minh
        ds.filter(goc ? { logic: "and", filters: [goc, moi] } : moi);
        // dữ liệu nạp lại sau đó chưa có khoá → lần dataBound kế tiếp tính và lọc lại
        if (!g.__sbTimNap) { g.__sbTimNap = true; ds.bind("requestEnd", function () { if (g.__sbTimQ) g.__sbTimThieu = true; }); }
    }
    /* 08/12/2026 (chủ dự án: «bổ sung lại trong view ô tìm đẹp, kính lúp tiêu chuẩn, so khớp không dấu»):
       màn chỉ có lưới → tạo Ô TÌM ĐẸP HIỆN RÕ ngay trên lưới (trước đây là ô ẩn). Lọc dùng lại locLuoi (không dấu, thông minh).
       Thanh «Hỏi AI» vẫn đồng bộ xuống ô này (dich = ô này). CSS .sb-vtim ở sb-chuan-giao-dien.css. */
    function taoAo() {
        var g = luoiChinh(); if (!g) return null;
        var el = g.wrapper[0], cu = el.previousElementSibling;
        if (cu && cu.getAttribute("data-sb-tim-ao-hop") === "1") return cu.querySelector("input");
        var hop = d.createElement("div"); hop.id = "sbTimAoSearch" + (++taoAo.n); hop.setAttribute("data-sb-tim-ao-hop", "1");
        hop.className = "sb-vtim sb-vtim-luoi";
        hop.innerHTML = "<i class='fas fa-search sb-vtim-ico' aria-hidden='true'></i>";
        var o = d.createElement("input"); o.type = "search"; o.className = "sb-vtim-o"; o.setAttribute("data-sb-tim-ao", "1"); o.placeholder = "Tìm trong danh sách…"; o.autocomplete = "off";
        var nx = d.createElement("button"); nx.type = "button"; nx.className = "sb-vtim-xoa"; nx.title = "Xoá tìm"; nx.setAttribute("aria-label", "Xoá tìm"); nx.innerHTML = "<i class='fas fa-times' aria-hidden='true'></i>";
        hop.appendChild(o); hop.appendChild(nx); el.parentNode.insertBefore(hop, el);
        var hen2;
        function chay() { hop.classList.toggle("co", !!o.value.trim()); clearTimeout(hen2); hen2 = setTimeout(function () { try { locLuoi(g, o.value.trim()); } catch (e) { } }, 200); }
        o.addEventListener("input", chay); o.addEventListener("keyup", chay); o.addEventListener("change", chay);
        nx.addEventListener("click", function () { o.value = ""; hop.classList.remove("co"); try { locLuoi(g, ""); } catch (e) { } if (inp && dich === o && che === "tim") inp.value = ""; o.focus(); });
        return o;
    }
    taoAo.n = 0;
    function wrapOf(e) {
        var g = e.closest(".input-group, .k-textbox-container, .search-box, .sb-tim, .tim-kiem");
        if (g && g.querySelectorAll("input:not([type=hidden])").length === 1) return g;
        var p = e.parentElement;
        if (p && p.children.length <= 3 && p.querySelectorAll("input:not([type=hidden])").length === 1 && !p.querySelector("select") && !p.matches("form, section, .row, .card-body, .content, td, th")) return p;   // [04/12] khối còn ô chọn (vd «Nhóm theo») → chỉ ẩn ô tìm
        return e;
    }
    function anCung(x) { x.classList.add("sb-tim-an"); x.style.setProperty("display", "none", "important"); }
    /* 08/12/2026: KHÔNG còn ẩn ô tìm của trang. Ô tìm sẵn có GIỮ HIỆN RÕ + khoác kính lúp tiêu chuẩn + bo tròn khi focus
       (trả lại ô tìm đẹp trong view như chủ dự án yêu cầu; thanh «Hỏi AI» vẫn đồng bộ xuống ô này). Ô ảo của lưới đã đẹp sẵn. */
    function an(e) {
        if (!e || e.getAttribute("data-sb-tim-an") === "1") return;
        e.setAttribute("data-sb-tim-an", "1");
        if (e.getAttribute("data-sb-tim-ao") === "1") return;   // ô ảo của lưới: đã là .sb-vtim đẹp
        var g = wrapOf(e);
        if (g === e) {   // ô trơ không có khung → bọc khung chuẩn .sb-vtim (kính lúp + ✕)
            if (e.parentElement && !e.parentElement.classList.contains("sb-vtim")) {
                var sp = d.createElement("span"); sp.className = "sb-vtim sb-vtim-native";
                sp.innerHTML = "<i class='fas fa-search sb-vtim-ico' aria-hidden='true'></i>";
                e.parentElement.insertBefore(sp, e); e.classList.add("sb-vtim-o"); sp.appendChild(e);
            }
            return;
        }
        g.classList.add("sb-vtim-native");   // có khung sẵn (input-group…) → chỉ thêm kính lúp nếu chưa có icon/nút
        var coIcon = g.querySelector("[class*='fa-search'], .fa-magnifying-glass, .input-group-text, button, .btn, .k-icon");
        if (!coIcon) { var ic = d.createElement("i"); ic.className = "fas fa-search sb-vtim-ico"; ic.setAttribute("aria-hidden", "true"); g.insertBefore(ic, g.firstChild); }
    }
    function tenTrang() {
        var h = d.querySelector(".header-title, .content-header h1, section.content h1, .page-title");
        var t = h ? (h.childNodes[0] && h.childNodes[0].nodeType === 3 ? h.childNodes[0].nodeValue : h.textContent) : "";
        t = String(t || "").trim().replace(/\s+/g, " ");
        return t && t.length <= 40 ? t.toLowerCase() : "trang này";
    }
    function nhan() {
        if (!thanhHien()) return;
        var e = timO();
        if (!e && taoAo()) e = timO();
        if (e !== dich) {
            dich = e;
            if (e) {
                an(e); if (!inp.value && e.value && che === "tim") inp.value = e.value;
                // 08/12/2026: ô tìm của trang nay HIỆN RÕ → KHÔNG cướp focus sang thanh «Hỏi AI» nữa
                // (trước đây focus ô → nhảy sang inp.focus()/select() khiến chữ gõ vào thanh AI, ô tìm trống).
                // Ô tìm tự nhận chữ + tự lọc; chỉ đồng bộ giá trị xuống thanh AI khi đang ở chế độ «Tìm».
                if (!e.__sbTc) { e.__sbTc = 1; e.addEventListener("input", function () {
                    if (!(e === dich && thanhHien() && che === "tim")) return;
                    // 14/12: đang gõ ở thanh trên → không chép ngược (ô của màn có thể tự bỏ khoảng trắng cuối → dấu cách vừa gõ bị xoá, «tuấn làm» thành «tuấnlàm»)
                    if (d.activeElement === inp) return;
                    if (inp.value.replace(/\s+/g, " ").trim() !== e.value.replace(/\s+/g, " ").trim()) inp.value = e.value;
                }); }
            }
        }
        bar.classList.toggle("sbtc-co", !!dich);
        datGoiY();
    }

    // ---------- đẩy giá trị sang ô của trang ----------
    function datGiaTri(e, v) { Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set.call(e, v); var k = w.jQuery && w.jQuery(e).data("kendoAutoComplete"); if (k) k.value(v); }
    function phat(e, loai, phim) {
        var ev;
        if (phim) { ev = new KeyboardEvent(loai, { key: phim, code: phim, bubbles: true, cancelable: true }); try { Object.defineProperty(ev, "keyCode", { get: function () { return 13; } }); Object.defineProperty(ev, "which", { get: function () { return 13; } }); } catch (x) { } }
        else ev = new Event(loai, { bubbles: true });
        e.dispatchEvent(ev);
        if (phim && w.jQuery) { try { w.jQuery(e).trigger(w.jQuery.Event(loai, { keyCode: 13, which: 13, key: "Enter" })); } catch (x) { } }
    }
    function dayGo(v) { if (!dich) return; datGiaTri(dich, v); phat(dich, "input"); phat(dich, "keyup"); }
    function chot(v) {
        if (!dich) return false;
        datGiaTri(dich, v); phat(dich, "input");
        var g = dich.closest(".input-group"), nut = g && g.querySelector("button, .btn, .input-group-text[onclick], [onclick]");
        if (nut && nut !== dich) { nut.click(); return true; }
        phat(dich, "change"); phat(dich, "keydown", "Enter"); phat(dich, "keypress", "Enter"); phat(dich, "keyup", "Enter");
        return true;
    }

    // ---------- chức năng trong menu trái ----------
    function docMenu() {
        if (menu) return menu;
        menu = []; var thay = {};
        d.querySelectorAll("#smartbee-left-tree a.nav-link[href], .main-sidebar a.nav-link[href]").forEach(function (a) {
            var href = a.getAttribute("href") || ""; if (!href || href === "#" || /^javascript/i.test(href)) return;
            var ten = (a.querySelector("p") || a).textContent.replace(/\s+/g, " ").trim(); if (!ten) return;
            var cha = a.closest(".nav-treeview"), nhom = cha && cha.parentElement && cha.parentElement.querySelector(":scope > a p");
            var k = href.toLowerCase(); if (thay[k]) return; thay[k] = 1;
            var tenNhom = nhom ? (nhom.childNodes[0] && nhom.childNodes[0].nodeValue ? nhom.childNodes[0].nodeValue.trim() : nhom.textContent.trim()) : "";
            menu.push({ ten: ten, url: href, nhom: tenNhom, k: chuan(ten + " " + tenNhom) });
        });
        return menu;
    }
    function khopMenu(q) {
        var t = chuan(q).split(" ").filter(Boolean); if (!t.length) return [];
        return docMenu().filter(function (m) { return khopThongMinh(q, m.k); })
            .sort(function (a, b) { return (boDau(a.ten).indexOf(t[0]) === 0 ? 0 : 1) - (boDau(b.ten).indexOf(t[0]) === 0 ? 0 : 1) || a.ten.length - b.ten.length; }).slice(0, 6);
    }

    // ---------- chế độ ----------
    function khoaCheDo() { return "sbTcMode:" + location.pathname.toLowerCase(); }
    function datGoiY() {
        if (!inp) return;
        inp.placeholder = che === "ai" ? "Hỏi AI, hoặc “tạo công việc …”, đính kèm file…" : (dich ? "Tìm trong " + tenTrang() + "…" : "Tìm chức năng…");
    }
    function datCheDo(m, khongLuu) {
        che = m === "ai" ? "ai" : "tim";
        if (bar) {
            bar.classList.toggle("sbtc-ai", che === "ai");
            bar.querySelectorAll("[data-sbmode]").forEach(function (b) { b.setAttribute("aria-checked", b.getAttribute("data-sbmode") === che ? "true" : "false"); });
        }
        if (!khongLuu) { try { localStorage.setItem(khoaCheDo(), che); } catch (e) { } }
        datGoiY(); dong();
    }

    // ---------- gợi ý xổ xuống ----------
    function datViTri() { var r = bar.getBoundingClientRect(); ds.style.left = (r.left + 10) + "px"; ds.style.width = Math.max(240, r.width - 20) + "px"; ds.style.top = (r.bottom + 6) + "px"; }
    /* 05/12/2026: «Gần đây» — từ khoá đã tìm / chức năng đã mở / câu đã hỏi AI qua thanh (tối đa 6, localStorage máy này).
       Bấm vào ô trống là thấy ngay → một cú bấm để làm lại việc hay làm. */
    var KHOA_GAN = "sbTcGanDay";
    function ganDay() { try { var x = JSON.parse(localStorage.getItem(KHOA_GAN) || "[]"); return Array.isArray(x) ? x : []; } catch (e) { return []; } }
    function luuGanDay(g) {
        if (!g || !(g.v || g.url)) return;
        var k = g.loai + "|" + (g.url || boDau(g.v));
        var ds2 = ganDay().filter(function (x) { return x.loai + "|" + (x.url || boDau(x.v)) !== k; });
        ds2.unshift(g); try { localStorage.setItem(KHOA_GAN, JSON.stringify(ds2.slice(0, 6))); } catch (e) { }
    }
    var GOI_Y_PHIM = "<div class='sbtc-goi' aria-hidden='true'><kbd>↑</kbd><kbd>↓</kbd> chọn · <kbd>Enter</kbd> mở · <kbd>Shift</kbd>+<kbd>Enter</kbd> hỏi AI · <kbd>Esc</kbd> xoá / đóng</div>";
    function ve() {
        var v = inp.value.trim();
        if (che !== "tim") { dong(); return; }
        muc = []; var dau = "";
        if (!v) {   // ô trống: hiện «Gần đây»
            ganDay().forEach(function (g) {
                muc.push({ loai: g.loai, v: g.v, url: g.url, ic: g.loai === "menu" ? "arrow-right" : (g.loai === "ai" ? "magic" : "history"),
                    nhan: g.loai === "menu" ? g.nhan : g.v, phu: g.loai === "menu" ? (g.nhom || "Chức năng") : (g.loai === "ai" ? "Hỏi AI" : "Đã tìm") });
            });
            if (!muc.length) { dong(); return; }
            dau = "<div class='sbtc-cap'><span>Gần đây</span><button type='button' class='sbtc-xoa' title='Xoá lịch sử gần đây'>Xoá</button></div>";
        } else {
            if (dich) muc.push({ loai: "trang", nhan: "Tìm “" + v + "” trong " + tenTrang(), ic: "search", phu: "Enter" });
            // 15/12/2026: điện thoại không có Ctrl+K → từ đây sang bảng tìm toàn hệ thống (dự án · công việc · người · tài liệu), mang theo chữ đã gõ
            if (v.length >= 2 && w.SBKhung && w.SBKhung.moLenh) muc.push({ loai: "toanbo", nhan: "Tìm “" + v + "” toàn hệ thống", ic: "globe", phu: w.innerWidth < 768 ? "" : "Ctrl K" });
            khopMenu(v).forEach(function (m) { muc.push({ loai: "menu", nhan: m.ten, ic: "arrow-right", phu: m.nhom, url: m.url, nhom: m.nhom }); });
            muc.push({ loai: "ai", nhan: "Hỏi AI: “" + v + "”", ic: "magic", phu: muc.length ? "Shift+Enter" : "Enter" });
        }
        if (chon >= muc.length) chon = 0;
        ds.innerHTML = dau + muc.map(function (m, i) {
            return "<div class='sbtc-muc" + (i === chon ? " on" : "") + "' role='option' aria-selected='" + (i === chon) + "' data-i='" + i + "'><i class='fas fa-" + m.ic + "'></i><span>" + E(m.nhan) + "</span>" + (m.phu ? "<small>" + E(m.phu) + "</small>" : "") + "</div>";
        }).join("") + GOI_Y_PHIM;
        ds.hidden = false; inp.setAttribute("aria-expanded", "true"); datViTri();
    }
    function dong() { if (ds) { ds.hidden = true; } if (inp) inp.setAttribute("aria-expanded", "false"); chon = 0; }
    function hoiAI(v) { dong(); if (v) luuGanDay({ loai: "ai", v: v }); if (w.SBAi) { w.SBAi.open(); if (v) w.SBAi.ask(v); } }
    function datO(v) { inp.value = v; inp.dispatchEvent(new Event("input", { bubbles: true })); }   // để sb-ai.js cập nhật nút ×, nhớ theo trang
    function lam(m) {
        var v = inp.value.trim(); dong();
        if (!m) return;
        if (m.v != null && !v) v = m.v;   // mục «Gần đây»
        if (m.loai === "trang") {
            luuGanDay({ loai: "trang", v: v });
            if (!dich) { datO(v); inp.focus(); return; }   // trang không có ô tìm → hiện chức năng khớp trong menu
            if (inp.value.trim() !== v) { datO(v); dong(); }
            chot(v); return;
        }
        if (m.loai === "menu") { luuGanDay({ loai: "menu", nhan: m.nhan, url: m.url, nhom: m.nhom || m.phu }); if (w.sbDuAnMoNeuCo && w.sbDuAnMoNeuCo(m.url)) return; location.href = m.url; return; }
        if (m.loai === "toanbo") { w.SBKhung.moLenh(v); return; }
        hoiAI(v);
    }
    function thucHien() {   // Enter / nút → ở chế độ Tìm
        var v = inp.value.trim();
        if (!v) { if (!ds.hidden && muc[chon]) { lam(muc[chon]); return; } if (dich) chot(""); return; }
        if (ds.hidden) { chon = 0; ve(); }
        lam(muc[chon]);
    }

    function css() {
        if (d.getElementById("sbTcCss")) return;
        var s = d.createElement("style"); s.id = "sbTcCss";
        s.textContent = ".sb-tim-an,html body #idpagebodywrapper .sb-tim-an.sb-tim-an.sb-tim-an{display:none!important}.sb-tim-cho{visibility:hidden!important;height:0!important;min-height:0!important;padding:0!important;margin:0!important;border:0!important;overflow:hidden!important}" +
            ".sbtc-ds{position:fixed;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:12px;box-shadow:0 10px 28px rgba(20,30,50,.16);padding:4px;z-index:10840;max-height:min(60vh,380px);overflow:auto}" +
            ".sbtc-muc{display:flex;align-items:center;gap:10px;min-height:41px;padding:0 12px;border-radius:8px;cursor:pointer;font-size:13px;color:var(--text-color,#4c5768)}" +
            ".sbtc-muc i{width:16px;text-align:center;color:var(--primary-color,#3166b3);flex:none}.sbtc-muc span{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".sbtc-muc small{flex:none;max-width:40%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;color:var(--font-color,#8a94a3);font-size:11.5px}" +
            ".sbtc-muc.on,.sbtc-muc:hover{background:color-mix(in srgb,var(--primary-color,#3166b3) 10%,transparent)}" +
            ".sbtc-cap{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:6px 12px 2px;font-size:12px;font-weight:600;color:var(--font-color,#8a94a3)}" +
            ".sbtc-xoa{border:0;background:none;padding:4px 6px;border-radius:6px;font-size:12px;color:var(--primary-color,#3166b3);cursor:pointer}.sbtc-xoa:hover{background:color-mix(in srgb,var(--primary-color,#3166b3) 10%,transparent)}" +
            ".sbtc-goi{margin-top:4px;padding:6px 12px 4px;border-top:1px solid var(--border-color,#e2e7ee);font-size:11.5px;color:var(--font-color,#8a94a3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".sbtc-goi kbd{display:inline-block;min-width:18px;padding:0 4px;margin:0 1px;border:1px solid var(--border-color,#e2e7ee);border-bottom-width:2px;border-radius:4px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);font:inherit;font-size:11px;line-height:16px;text-align:center;box-shadow:none}" +
            "@media (max-width:767.98px),(pointer:coarse){.sbtc-goi{display:none}.sbtc-muc{min-height:44px}.sbtc-xoa{min-height:41px;padding:0 12px}}" +
            ".k-grid tr.sb-tim-loc-an{display:none!important}.sb-tim-loc-bao{position:sticky;left:0;top:0;z-index:4;display:flex;align-items:center;gap:8px;padding:6px 12px;font-size:13px;color:var(--primary-color-ink,var(--primary-color,#3166b3));background:var(--primary-color-soft,#eef3fb);border-bottom:1px solid var(--border-color,#e2e7ee)}";
        d.head.appendChild(s);
    }

    function gan() {
        bar = d.getElementById("sbAiBar"); inp = d.getElementById("sbAiQuick");
        if (!bar || !inp) return false;
        css();
        ds = d.createElement("div"); ds.className = "sbtc-ds"; ds.hidden = true; ds.setAttribute("role", "listbox"); ds.id = "sbTcDs";
        d.body.appendChild(ds);
        inp.setAttribute("role", "combobox"); inp.setAttribute("aria-controls", "sbTcDs"); inp.setAttribute("aria-expanded", "false"); inp.setAttribute("aria-autocomplete", "list");
        var m0 = null; try { m0 = localStorage.getItem(khoaCheDo()); } catch (e) { }
        datCheDo(m0 === "ai" ? "ai" : "tim", true);
        bar.addEventListener("click", function (e) { var b = e.target.closest("[data-sbmode]"); if (!b) return; datCheDo(b.getAttribute("data-sbmode")); inp.focus(); if (che === "tim") ve(); });
        inp.addEventListener("focus", function () { nhan(); if (che === "tim") { chon = 0; ve(); } });   // 05/12: vào ô là thấy gợi ý / «Gần đây»
        inp.addEventListener("input", function () {
            if (che !== "tim") return;
            nhan(); chon = 0; ve();
            var v = inp.value.trim(); clearTimeout(hen);
            hen = setTimeout(function () { dayGo(v); if (!v && dich) chot(""); }, 250);
        });
        // Bắt Enter / mũi tên / nút → TRƯỚC sb-ai.js (pha capture) khi ở chế độ Tìm; AI Mode để sb-ai.js xử lý như cũ
        inp.addEventListener("keydown", function (e) {
            /* 05/12/2026: Esc theo bậc (cả 2 chế độ): đang xổ gợi ý → đóng gợi ý; còn chữ → xoá chữ (trả danh sách); ô trống → sb-ai.js ẩn thanh */
            if (e.key === "Escape") {
                if (!ds.hidden) { dong(); e.preventDefault(); e.stopImmediatePropagation(); return; }
                if (inp.value) { datO(""); dong(); e.preventDefault(); e.stopImmediatePropagation(); return; }
                return;
            }
            if (che !== "tim") return;
            if (e.key === "ArrowDown" || e.key === "ArrowUp") { if (ds.hidden) ve(); else if (muc.length) { chon = (chon + (e.key === "ArrowDown" ? 1 : muc.length - 1)) % muc.length; ve(); } e.preventDefault(); return; }
            if (e.key === "Enter") {
                e.preventDefault(); e.stopImmediatePropagation();
                var v = inp.value.trim();
                if (v && (e.shiftKey || e.ctrlKey || e.metaKey)) { hoiAI(v); return; }   // Shift/Ctrl+Enter: hỏi AI ngay, không cần đổi chế độ
                thucHien();
            }
        }, true);
        var go = d.getElementById("sbAiOpen");
        if (go) go.addEventListener("click", function (e) { if (che !== "tim") return; e.preventDefault(); e.stopImmediatePropagation(); thucHien(); }, true);
        ds.addEventListener("mousedown", function (e) {
            e.preventDefault();   // giữ con trỏ trong ô
            if (e.target.closest(".sbtc-xoa")) { try { localStorage.removeItem(KHOA_GAN); } catch (x) { } dong(); return; }
            var it = e.target.closest(".sbtc-muc"); if (!it) return; lam(muc[+it.getAttribute("data-i")]);
        });
        ds.addEventListener("mousemove", function (e) {   // rê chuột = chọn (Enter làm đúng mục đang sáng)
            var it = e.target.closest(".sbtc-muc"); if (!it) return; var i = +it.getAttribute("data-i"); if (i === chon) return;
            chon = i; ds.querySelectorAll(".sbtc-muc").forEach(function (x) { var on = +x.getAttribute("data-i") === i; x.classList.toggle("on", on); x.setAttribute("aria-selected", on); });
        });
        inp.addEventListener("blur", function () { setTimeout(function () { if (d.activeElement !== inp) dong(); }, 150); });   // 05/12: bấm icon lại ngay (blur→focus) không bị đóng gợi ý
        w.addEventListener("resize", function () { if (!ds.hidden) datViTri(); });
        w.addEventListener("scroll", function () { if (!ds.hidden) datViTri(); }, true);
        // nhận ô tìm sau khi trang vẽ xong + mỗi lần đổi tab / bấm trong trang
        [300, 1200, 3000].forEach(function (t) { setTimeout(nhan, t); });
        var t2; d.addEventListener("click", function (e) { if (e.target.closest && e.target.closest("#sbAiBar")) return; clearTimeout(t2); t2 = setTimeout(nhan, 350); }, true);
        w.addEventListener("hashchange", function () { setTimeout(nhan, 350); });
        // phím: «/» (khi không đang gõ) → Tìm; Ctrl/⌘+K → đổi chế độ
        d.addEventListener("keydown", function (e) {
            if (!thanhHien()) return;
            var t = e.target, go2 = t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName));
            if (e.key === "/" && !go2) { e.preventDefault(); e.stopImmediatePropagation(); datCheDo("tim"); nhan(); inp.focus(); inp.select(); }
            else if ((e.ctrlKey || e.metaKey) && (e.key === "k" || e.key === "K")) {
                // 05/12: con trỏ chưa ở thanh → chỉ đưa vào ô (giữ chế độ đang dùng); đang ở thanh → đổi Tìm ⇄ AI
                e.preventDefault(); e.stopImmediatePropagation();
                if (d.activeElement === inp) datCheDo(che === "tim" ? "ai" : "tim"); else nhan();
                inp.focus(); inp.select(); if (che === "tim") ve();
            }
        }, true);
        return true;
    }
    function batDau() { if (!gan()) setTimeout(gan, 500); }
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", function () { setTimeout(batDau, 0); }); else setTimeout(batDau, 0);
    w.SBTimChung = { khop: khopThongMinh, chuan: chuan, nhan: nhan, chot: chot, oTim: function () { return dich; }, cheDo: function () { return che; }, datCheDo: datCheDo };
})(window, document);
