/* =====================================================================================================
   sb-homnay.js — 07/12/2026: TRANG CHỦ «HÔM NAY» TỰ HỌC (tab Home, Views/NghiepVu/XuLyCongViec/Index.cshtml)
   Chủ dự án: «trang chủ chỉ những gì người dùng cần, cái không cần đưa ra sau; ai dùng chức năng nào nhiều thì tự đưa vào trang chủ».
   Ba vùng, thứ tự cố định:
     1) Cần làm ngay — 3 số sẵn có (việc tồn / hoàn thành / thực lĩnh) + chip «Đang chờ bạn» lấy từ số đỏ trên các tab (bấm = mở tab).
     2) Lối tắt của bạn (≤ 8): ★ ghim (= lối tắt riêng / của mẫu vị trí, dùng chung với ghim đầu menu) → chức năng TỰ HỌC
        (/Home/BoCucApi/goiy: nhật ký máy chủ mọi thiết bị + bộ đếm trên máy, dùng nhiều + gần đây, đã lọc quyền Xem) → bù bằng ô chức năng chính.
        «Tuỳ chỉnh»: ★ ghim / bỏ ghim, ✕ không gợi ý nữa, «Về mặc định» — lưu vào bố cục riêng (sp_HT_BoCuc RIENG_LUU, có lịch sử + phục hồi).
     3) Xem thêm (thu gọn, nhớ theo tài khoản): tất cả chức năng (tổ ong) · châm ngôn · thời tiết · ngày lễ.
   Không cấp quyền: mọi đường dẫn đã lọc ở máy chủ + sbAnKhongQuyen lần nữa ở trình duyệt.
   ===================================================================================================== */
(function (w, d, $) {
    "use strict";
    if (w.SBHomNay || !$) return;
    var U = (d.documentElement.getAttribute("data-sb-user") || "").toLowerCase(), P = "SmartBee.UI:" + (U || "anonymous") + ":";
    var TOI_DA = 8;
    var TAB_CHO = { viec: ["fas fa-sun", "Việc hôm nay"], dact: ["fas fa-hard-hat", "Dự án của tôi"], chamcong: ["fas fa-qrcode", "Chấm công"], luong: ["fas fa-wallet", "Lương tháng"] };
    var S = { bc: null, goiY: [], sua: false, $el: null, dangLuu: false, duyet: [] };
    function soN(v) { v = +v; return isFinite(v) ? v : 0; }
    function isoHn() { var x = new Date(); var h = function (n) { return ("0" + n).slice(-2); }; return x.getFullYear() + "-" + h(x.getMonth() + 1) + "-" + h(x.getDate()); }

    function E(s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loi) { var f = loi ? w.showErrorNotify : w.showSuccessNotify; if (f) f(m); }
    function post(url, body) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false }).then(function (r) {
            return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise();
        }, function () { return $.Deferred().reject("Mất kết nối máy chủ.").promise(); });
    }
    // "/QuanLyChi/Index?x" → "/quanlychi" (so khớp); giữ nguyên href gốc để mở
    function khoa(h) { try { var u = new URL(h, location.href); if (u.origin !== location.origin) return null; var p = u.pathname.toLowerCase().replace(/\/+$/, "").replace(/\/index$/, ""); return (p || "/") + (u.searchParams.get("tab") ? "?tab=" + u.searchParams.get("tab") : ""); } catch (e) { return null; } }
    function trangChu(k) { return !k || k === "/" || k === "/home" || k === "/xulycongviec" || /^\/(\?|home\?|xulycongviec\?)/.test(k); }

    /* ---------- tên + biểu tượng từ menu trái (mục con không có icon → icon nhóm) ---------- */
    var MENU = null;
    function napMenu() {
        MENU = {};
        $(".main-sidebar a[href^='/']").each(function () {
            var k = khoa(this.getAttribute("href")); if (!k || trangChu(k) || MENU[k]) return;
            var ten = $.trim($(this).clone().find(".badge,.right,.sbh-dem").remove().end().text()).replace(/\s+/g, " ");
            if (!ten) return;
            var ic = $(this).find("i").first().attr("class") || "", $nhom = $(this).closest(".nav-treeview").prev("a"), nhom = "";
            if ($nhom.length) { nhom = $.trim($nhom.clone().find(".badge,.right,i").remove().end().text()).replace(/\s+/g, " ").replace(/^\d+[.)]\s*/, ""); if (!ic) ic = $nhom.find("i").first().attr("class") || ""; }
            MENU[k] = { ten: ten, nhom: nhom !== ten ? nhom : "", ic: (ic || "").replace(/\b(nav-icon|mr-\d|ml-\d|right)\b/g, "").trim() };
        });
        $("#sbToOng a[href]").each(function () { var k = khoa(this.getAttribute("href")); if (k && !MENU[k]) MENU[k] = { ten: $(this).attr("data-o") || $.trim($(this).text()), nhom: "", ic: $(this).find("i").attr("class") || "" }; });
    }
    function tenSach(t) {   // «Hồ sơ chungMẫu chung…» (tiêu đề dính mô tả) → «Hồ sơ chung»: cắt ở chữ HOA dính liền sau chữ thường
        t = $.trim(t || "");
        for (var i = 4; i < t.length; i++) { var a = t.charAt(i - 1), b = t.charAt(i); if (a !== a.toUpperCase() && b === b.toUpperCase() && b !== b.toLowerCase()) { t = t.slice(0, i); break; } }
        return t.length > 48 ? t.slice(0, 46) + "…" : t;
    }
    function thongTin(href, tenGoi) {
        if (!MENU) napMenu(); var k = khoa(href), m = (k && MENU[k]) || {};
        return { k: k, href: href, ten: m.ten || tenSach(tenGoi) || href, nhom: m.nhom || "", ic: m.ic || "fas fa-bolt" };
    }

    /* ---------- bộ đếm trên máy (sb-theodoi.js) → gửi kèm để máy chủ gộp + lọc quyền ---------- */
    function dsTrenMay() {
        try {
            var o = JSON.parse(localStorage.getItem(P + "dungNhieu") || "{}") || {}, now = Date.now();
            return Object.keys(o).map(function (u) { var c = o[u]; return { Url: u, Ten: c.ten || null, SoLan: c.n || 0, Diem: +(c.d * Math.exp(-(now - c.t) / 864e5 / 14)).toFixed(3) }; })
                .filter(function (x) { return x.Diem > 0.05; }).sort(function (a, b) { return b.Diem - a.Diem; }).slice(0, 40);
        } catch (e) { return []; }
    }

    /* ---------- 1) Đang chờ bạn: số đỏ trên tab + việc chờ tôi duyệt (gộp inbox 09/12) ---------- */
    function veCho() {
        var $c = $("#sbhtCho"); if (!$c.length) return;
        var g1 = [], g2 = [], tong = 0;
        // nhóm 1 — Việc của tôi: số đỏ trên tab
        $("#sbHeroTabs [data-htab]").each(function () {
            var k = this.getAttribute("data-htab"), $d = $(this).find(".sbh-dem"), n = $.trim($d.text());
            if (!TAB_CHO[k] || this.hidden || !$d.length || $d.prop("hidden") || !n || n === "0") return;
            tong += (parseInt(n, 10) || 0);
            g1.push("<button type='button' class='sbht-item' data-tab='" + E(k) + "'><span class='sbht-ic'><i class='" + TAB_CHO[k][0] + "' aria-hidden='true'></i></span><span class='sbht-tx'>" + E(TAB_CHO[k][1]) + "</span><b class='sbht-num'>" + E(n) + "</b></button>");
        });
        // nhóm 2 — Cần bạn duyệt (09/12: gộp từ ô «Chờ tôi duyệt» của Tổng quan điều hành)
        (S.duyet || []).forEach(function (x) {
            tong += (parseInt(x.n, 10) || 0);
            var inner = "<span class='sbht-ic'><i class='fas fa-stamp' aria-hidden='true'></i></span><span class='sbht-tx'>" + E(x.ten) + "</span><b class='sbht-num'>" + E(x.n) + "</b>";
            if (x.href) g2.push("<a class='sbht-item sbht-item--duyet' href='" + E(x.href) + "' title='Chờ bạn duyệt'>" + inner + "</a>");
            else g2.push("<button type='button' class='sbht-item sbht-item--duyet' data-duyet-tab='" + E(x.tab || "") + "' data-duyet-sl='" + E(x.sl || "") + "' title='Chờ bạn duyệt'>" + inner + "</button>");
        });
        if (!g1.length && !g2.length) { $c.empty().prop("hidden", true); return; }
        var h = "<div class='sbht-cho-hd'><span class='sbht-cho-ic'><i class='fas fa-inbox' aria-hidden='true'></i></span><h3>Đang chờ bạn</h3><span class='sbht-cho-tong'>" + tong + " việc</span></div>";
        if (g1.length) h += "<div class='sbht-gr-lbl'>Việc của tôi</div><div class='sbht-grid'>" + g1.join("") + "</div>";
        if (g2.length) h += "<div class='sbht-gr-lbl sbht-gr-lbl--duyet'>Cần bạn duyệt</div><div class='sbht-grid'>" + g2.join("") + "</div>";
        $c.html(h).prop("hidden", false);
    }
    // nguồn phê duyệt chỉ đọc (cùng endpoint sẵn có như Bento cũ); lỗi/không quyền → bỏ qua, không chặn trang chủ
    function veChoDuyet() {
        if (!$("#sbhtCho").length) return;
        var J = function (o) { return $.Deferred().resolve(o).promise(); };
        var pDy = $.ajax({ url: "/ThongKeSoGioCong/GetCanhBaoDuyet", type: "GET", dataType: "json", cache: false, global: false })
            .then(function (r) { var ok = r && (r.IsSuccess === true || r.isSuccess === true); return ok ? (r.Data || r.data) : null; }, function () { return J(null); });
        var pHn = $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/hn-tongquan", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ Ngay: isoHn() }), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : null; }, function () { return J(null); });
        var y = new Date().getFullYear(), m = new Date().getMonth() + 1;
        var pL = $.ajax({ url: "/Luong/TncnApi/ld-ds", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ Nam: y, Thang: m, HanhDong: "DS" }), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : null; }, function () { return J(null); });
        var pRq = $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/rsq-dot", type: "POST", contentType: "application/json; charset=utf-8", data: "{}", dataType: "json", global: false })   // 12/12: rà soát quyền theo quý
            .then(function (r) { return r && r.IsSuccess ? (typeof r.Data === "string" ? JSON.parse(r.Data) : r.Data) : null; }, function () { return J(null); });
        $.when(pDy, pHn, pL, pRq).done(function (dy, hn, lg, rq) {
            var ds = [];
            var nhom = (dy && (dy.Nhom || dy.nhom)) || [];
            nhom.forEach(function (g) { var n = soN(g.SoLuong != null ? g.SoLuong : g.soLuong); if (n) ds.push({ ten: g.TenGoi || g.tenGoi || "Chờ duyệt", n: n, href: g.Url || g.url || "" }); });
            if (hn) {
                if (soN(hn.SoBoSungCho)) ds.push({ ten: "Bổ sung công", n: soN(hn.SoBoSungCho), tab: "chamcong" });
                var sl = (hn.DuAn || []).reduce(function (s, x) { return s + soN(x.ChoDuyet); }, 0);
                if (sl) ds.push({ ten: "Sản lượng thời vụ", n: sl, sl: ((hn.DuAn || []).filter(function (x) { return soN(x.ChoDuyet); })[0] || {}).Id || "", tab: "chamcong" });
            }
            if (lg && lg.LaNguoiDuyet) (lg.ChoToi || []).forEach(function (x) {
                ds.push({ ten: (x.Loai === "MOKHOA" ? "Mở khoá lương " : "Lương ") + "T" + x.Thang + "/" + x.Nam, n: 1,
                    href: "/KeToan/SoLuong?sbph=ketoan&sheet=ns3341&nam=" + x.Nam + "&thang=" + x.Thang + "&duyet=1" });
            });
            ((rq && rq.Dot) || []).forEach(function (x) {   // 12/12/2026: rà soát quyền theo quý — người quản lý còn dòng chưa xác nhận / admin còn dòng chờ áp dụng
                if (x.TrangThai !== "MO") return;
                if (soN(x.CuaToiCho)) ds.push({ ten: "Rà soát quyền " + (x.Ky || "").replace("-Q", " quý "), n: soN(x.CuaToiCho), href: "/Home/RaSoatQuyen" });
                if (rq.LaAdmin && soN(x.ChoApDung)) ds.push({ ten: "Áp dụng rà soát quyền " + (x.Ky || "").replace("-Q", " quý "), n: soN(x.ChoApDung), href: "/Home/RaSoatQuyen" });
            });
            S.duyet = ds; veCho();
        });
    }

    /* ---------- 2) Lối tắt ---------- */
    function ghimHienTai() { return ((S.bc && S.bc.BoCuc && S.bc.BoCuc.LoiTat) || []).filter(function (x) { return x && x.href; }); }
    function anGoiY() { return ((S.bc && S.bc.BoCuc && S.bc.BoCuc.AnGoiY) || []).map(function (x) { return String(x).toLowerCase(); }); }
    function dsHien() {
        var co = {}, an = anGoiY(), ra = [];
        ghimHienTai().forEach(function (x) { var t = thongTin(x.href, x.ten); if (!t.k || co[t.k] || /^\/(home|xulycongviec)?$/.test(t.k)) return;   // ghim trỏ về chính trang chủ (không ?tab) → bỏ, đang ở đây rồi
            co[t.k] = 1; if (x.ten) t.ten = x.ten; t.ghim = true; ra.push(t); });
        S.goiY.forEach(function (x) {
            if (ra.length >= TOI_DA && !S.sua) return; var t = thongTin(x.Url, x.Ten); if (!t.k || co[t.k] || trangChu(t.k) || an.indexOf(t.k) >= 0) return;
            co[t.k] = 1; t.hoc = true; t.soLan = x.SoLan; ra.push(t);
        });
        if (ra.length < TOI_DA) $("#sbToOng a[href]").each(function () {
            if (ra.length >= TOI_DA) return false; var t = thongTin(this.getAttribute("href"), $(this).attr("data-o")); if (!t.k || co[t.k] || an.indexOf(t.k) >= 0) return;
            co[t.k] = 1; t.chinh = true; ra.push(t);
        });
        return S.sua ? ra : ra.slice(0, Math.max(TOI_DA, ghimHienTai().length));
    }
    function veLoiTat() {
        var $l = S.$el; if (!$l) return;
        var ds = dsHien(), coRieng = !!(S.bc && S.bc.Rieng && (S.bc.Rieng.LoiTat || S.bc.Rieng.AnGoiY));
        var nhan = S.goiY.length ? "Tự xếp theo chức năng bạn dùng nhiều 30 ngày qua" : "Dùng vài lần là chức năng của bạn tự lên đây";
        $l.toggleClass("is-sua", S.sua).html(
            "<div class='sbht-dau'><h3><i class='fas fa-bolt' aria-hidden='true'></i> Lối tắt của bạn</h3><small>" + E(nhan) + "</small>" +
            "<button type='button' class='sbht-nut' data-sua aria-pressed='" + S.sua + "'><i class='fas " + (S.sua ? "fa-check" : "fa-sliders-h") + "' aria-hidden='true'></i> " + (S.sua ? "Xong" : "Tuỳ chỉnh") + "</button></div>" +
            (S.sua ? "<p class='sbht-goi'>★ ghim để luôn ở đầu (cũng ghim ở đầu menu) · ✕ không gợi ý nữa. Lưu ngay, có lịch sử.</p>" : "") +
            (ds.length ? "<ul class='sbht-ds'>" + ds.map(function (t) {
                var phu = t.ghim ? "Đã ghim" : t.hoc ? (t.soLan ? "Dùng " + t.soLan + " lần" : "Hay dùng") : (t.nhom || "Chức năng chính");
                if (t.nhom && !t.ghim && t.hoc) phu = t.nhom + " · " + phu;
                return "<li class='sbht-o" + (t.ghim ? " is-ghim" : "") + "'>" +
                    "<a href='" + E(t.href) + "' title='" + E(t.ten + (t.nhom ? " — " + t.nhom : "")) + "'><i class='" + E(t.ic) + "' aria-hidden='true'></i><span><b>" + E(t.ten) + "</b><small>" + E(phu) + "</small></span></a>" +
                    (S.sua ? "<span class='sbht-o-nut'><button type='button' data-ghim='" + E(t.href) + "' data-ten='" + E(t.ten) + "' aria-pressed='" + !!t.ghim + "' title='" + (t.ghim ? "Bỏ ghim" : "Ghim lên đầu") + "' aria-label='" + (t.ghim ? "Bỏ ghim " : "Ghim ") + E(t.ten) + "'><i class='" + (t.ghim ? "fas" : "far") + " fa-star' aria-hidden='true'></i></button>" +
                        (t.ghim ? "" : "<button type='button' data-an='" + E(t.k) + "' title='Không gợi ý nữa' aria-label='Không gợi ý " + E(t.ten) + " nữa'><i class='fas fa-times' aria-hidden='true'></i></button>") + "</span>" : "") +
                    "</li>";
            }).join("") + "</ul>" : "<p class='sbht-trong'>Chưa có lối tắt — mở các chức năng bạn hay dùng, trang chủ sẽ tự học.</p>") +
            (S.sua ? "<div class='sbht-chan'><button type='button' class='sbht-nut' data-vemd" + (coRieng ? "" : " disabled") + "><i class='fas fa-undo' aria-hidden='true'></i> Về mặc định</button>" +
                "<button type='button' class='sbht-nut sbht-nut--chinh' data-sua><i class='fas fa-check' aria-hidden='true'></i> Xong</button></div>" : ""));
        if (w.sbAnKhongQuyen) try { w.sbAnKhongQuyen($l[0]); } catch (e) { }
    }

    // ghi bố cục riêng: giữ mọi phần riêng khác (khối Bàn làm việc, màn đầu…), chỉ đổi LoiTat / AnGoiY
    function luu(doi, xong) {
        if (S.dangLuu) return; S.dangLuu = true;
        var nd = $.extend(true, {}, (S.bc && S.bc.Rieng) || {}); doi(nd);
        if (nd.LoiTat && !nd.LoiTat.length) delete nd.LoiTat; if (nd.AnGoiY && !nd.AnGoiY.length) delete nd.AnGoiY;
        var p = Object.keys(nd).length ? post("/Home/BoCucApi/rieng-luu", { NoiDung: nd }) : post("/Home/BoCucApi/rieng-xoa");
        p.then(function () { if (w.SBBoCuc) SBBoCuc.xoaNho(); return w.SBBoCuc ? SBBoCuc.lay(true) : null; })
         .then(function (bc) { if (bc) S.bc = bc; veLoiTat(); if (xong) bao(xong); })
         .fail(function (m) { bao(m || "Không lưu được.", true); })
         .always(function () { S.dangLuu = false; });
    }
    function batSuKien() {
        S.$el.on("click", "[data-sua]", function () { S.sua = !S.sua; veLoiTat(); var b = S.$el.find("[data-sua]")[0]; if (b) b.focus(); });
        S.$el.on("click", "[data-ghim]", function () {
            var href = this.getAttribute("data-ghim"), ten = this.getAttribute("data-ten"), k = khoa(href), cu = ghimHienTai();
            var co = cu.some(function (x) { return khoa(x.href) === k; });
            if (!co && cu.length >= 12) return bao("Tối đa 12 lối tắt ghim — bỏ bớt một ô trước.", true);
            luu(function (nd) {
                nd.LoiTat = co ? cu.filter(function (x) { return khoa(x.href) !== k; }) : cu.concat([{ href: href, ten: ten }]);
                nd.LoiTat = nd.LoiTat.map(function (x) { return { href: x.href, ten: x.ten || "" }; });
            }, co ? "Đã bỏ ghim." : "Đã ghim — cũng hiện ở đầu menu.");
        });
        S.$el.on("click", "[data-an]", function () {
            var k = this.getAttribute("data-an");
            luu(function (nd) { var a = (nd.AnGoiY || []).filter(function (x) { return x !== k; }); a.push(k); nd.AnGoiY = a.slice(-40); }, "Sẽ không gợi ý mục này nữa.");
        });
        S.$el.on("click", "[data-vemd]", function () {
            luu(function (nd) { delete nd.LoiTat; delete nd.AnGoiY; }, "Lối tắt đã về mặc định của vị trí.");
        });
        $(d).on("keydown.sbht", function (e) { if (e.key === "Escape" && S.sua) { S.sua = false; veLoiTat(); } });
    }

    /* ---------- 3) Xem thêm: nhớ mở / đóng ---------- */
    function xemThem() {
        var el = d.getElementById("sbhtThem"); if (!el) return;
        try { if (localStorage.getItem(P + "homThem") === "1") el.open = true; } catch (e) { }
        el.addEventListener("toggle", function () { try { localStorage.setItem(P + "homThem", el.open ? "1" : "0"); } catch (e) { } if (el.open) setTimeout(function () { try { w.dispatchEvent(new Event("resize")); } catch (e) { } }, 30); });
    }

    function mount() {
        S.$el = $("#sbhtLoiTat"); if (!S.$el.length) return;
        xemThem(); batSuKien(); veLoiTat(); veCho(); veChoDuyet();
        (function acm(lan) {   // 14/12 Workforce Đợt C: khối «Ai có mặt hôm nay» (sb-chamnhanh.js nạp ở _Layout, có thể sau tệp này)
            var el = d.getElementById("sbAiCoMat"); if (!el) return;
            if (w.SBChamNhanh && w.SBChamNhanh.aiCoMat) w.SBChamNhanh.aiCoMat(el); else if (lan < 20) setTimeout(function () { acm(lan + 1); }, 300);
        })(0);
        try { new MutationObserver(function () { clearTimeout(S.hc); S.hc = setTimeout(veCho, 150); }).observe(d.getElementById("sbHeroTabs"), { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ["hidden"] }); } catch (e) { }
        $("#sbhtCho").on("click", "[data-tab]", function () { var k = this.getAttribute("data-tab"); if (w.sbHomeTabMo) w.sbHomeTabMo(k, true); });
        $("#sbhtCho").on("click", "[data-duyet-tab]", function () {
            var t = this.getAttribute("data-duyet-tab"), sl = this.getAttribute("data-duyet-sl");
            if (sl && w.SBChamNhanh) { w.SBChamNhanh.mo({ duAnId: sl, tab: "duyet" }); return; }
            if (t && w.sbHomeTabMo) w.sbHomeTabMo(t, true);
        });
        var bc = w.SBBoCuc ? SBBoCuc.lay().then(function (x) { S.bc = x; }, function () { }) : $.Deferred().resolve().promise();
        var gy = post("/Home/BoCucApi/goiy", { Local: dsTrenMay() }).then(function (x) { S.goiY = (x && x.DanhSach) || []; }, function () { });
        $.when(bc, gy).always(function () { MENU = null; veLoiTat(); });
        setTimeout(function () { MENU = null; veLoiTat(); }, 1800);   // menu trái tự nạp muộn → lấy lại tên / biểu tượng
    }
    w.SBHomNay = { mount: mount, ve: veLoiTat };
    $(mount);
})(window, document, window.jQuery);
