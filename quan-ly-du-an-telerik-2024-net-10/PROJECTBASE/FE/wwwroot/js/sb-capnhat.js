/* ===== SmartBee – Hộp «Có gì mới» (06/12/2026) =====
   1) Có phiên bản mới: số phiên bản ở chân trang (_AppVersion.cshtml) khác lần cuối người dùng đã xem → hiện ghi chú phiên bản
      (tài liệu Hướng dẫn nhóm «Bản cập nhật», mã phien-ban-vYYYY-MM-DD-bN — admin/ceo viết ở /Home/HuongDan).
   2) Chức năng mới được phân quyền: màn mới so với ảnh chụp menu lần trước → nút Mở · Hướng dẫn · Xem nhanh (tour từng bước).
   3) Đóng (✕ / Esc / bấm nền / «Đã xem») = đã xem, nhớ theo tài khoản (BE). Xem lại: chuông › «Có gì mới» hoặc menu tài khoản.
   Nguồn: POST /Home/CnApi/{lay|daxem} → BE api/cauhinhhethong/capnhat-* → sp_HT_ThongBaoCapNhat_*.
   window.SBCapNhat = { mo(), nguonChuong(ds), tour() } */
(function (w, d) {
    "use strict";
    if (w.SBCapNhat) return;
    var NHUNG = /[?&]sbembed=1/.test(location.search) || w.self !== w.top;
    var KHOA_TAM = "sbcn_trong";               // sessionStorage: «không có gì mới» (giữ 10 phút, đỡ gọi BE mỗi trang)
    var DL = null, hop = null, nen = null, truocDo = null, dangTai = null;

    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function phienBan() {
        var e = d.querySelector(".smartbee-version"); if (!e) return "";
        var m = ((e.getAttribute("title") || "") + " " + e.textContent).match(/v\d{4}\.\d{2}\.\d{2}(-b\d{1,3})?/);
        return m ? m[0] : "";
    }
    function goi(id, o) {
        return fetch("/Home/CnApi/" + id, { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json; charset=utf-8", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(o || {}) })
            .then(function (r) { var ct = r.headers.get("content-type") || ""; if (!r.ok || ct.indexOf("json") < 0) throw new Error("Hết phiên hoặc lỗi máy chủ."); return r.json(); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return r.Data || {}; });
    }
    function tq() { return (DL && DL.TongQuan) || {}; }
    function soChuaXem() { var t = tq(); return (t.CoPhienBanMoi ? 1 : 0) + (+t.SoChucNangMoi || 0); }
    function md(s) { return w.SBHelp && w.SBHelp.md ? w.SBHelp.md(s || "") : "<p>" + esc(s || "").replace(/\n/g, "<br>") + "</p>"; }
    function urlHd(ma) { return "/Home/HuongDan?ma=" + encodeURIComponent(ma); }
    function lamTuoiChuong() { try { var b = d.querySelector("#sbkChuongNut"); if (b && w.SBKhung && w.SBKhung.demChuong) w.SBKhung.demChuong(); } catch (e) { } }

    function tai(batBuoc) {
        if (!batBuoc) {
            try { var c = JSON.parse(sessionStorage.getItem(KHOA_TAM) || "null"); if (c && c.pb === phienBan() && Date.now() - c.t < 600000) { DL = c.dl; return Promise.resolve(DL); } } catch (e) { }
        }
        if (dangTai) return dangTai;
        dangTai = goi("lay", { PhienBan: phienBan() }).then(function (x) {
            DL = x; dangTai = null;
            try { if (!soChuaXem()) sessionStorage.setItem(KHOA_TAM, JSON.stringify({ pb: phienBan(), t: Date.now(), dl: x })); else sessionStorage.removeItem(KHOA_TAM); } catch (e) { }
            lamTuoiChuong(); return x;
        }, function (e) { dangTai = null; throw e; });
        return dangTai;
    }

    /* ---------- Hộp «Có gì mới» ---------- */
    function veGhiChu() {
        var t = tq(), ds = (DL && DL.GhiChu) || [], pb = t.PhienBanHienTai || phienBan();
        var h = "<section class='sbcn-muc'><h3 class='sbcn-muc__tieude'><i class='fas fa-rocket' aria-hidden='true'></i>" +
            (t.CoPhienBanMoi ? "Có phiên bản mới" : "Phiên bản đang dùng") + (pb ? " <span class='sbcn-pb'>" + esc(pb) + "</span>" : "") + "</h3>";
        if (!ds.length) {
            h += "<p class='sbcn-mota'>SmartBee " + (t.CoPhienBanMoi ? "đã được cập nhật" : "đang ở") + " phiên bản " + esc(pb || "mới") + ". Xem cách dùng các chức năng trong <a href='/Home/HuongDan'>Hướng dẫn sử dụng</a>.</p>" +
                (t.DuocSuaGhiChu ? "<p class='sbcn-phu'><i class='fas fa-pen' aria-hidden='true'></i> Chưa có ghi chú cho phiên bản này — <a href='" + urlHd("thong-bao-cap-nhat") + "'>cách viết ghi chú phiên bản</a>.</p>" : "");
        } else {
            ds.forEach(function (g, i) {
                var than = (g.MoTa ? "<p class='sbcn-mota'>" + esc(g.MoTa) + "</p>" : "") + "<div class='sbcn-md'>" + md(g.NoiDung) + "</div>" +
                    "<a class='sbcn-xemdu' href='" + urlHd(g.Ma) + "' data-hd='" + esc(g.Ma) + "'><i class='fas fa-book-open' aria-hidden='true'></i>Xem đầy đủ</a>";
                h += i === 0 ? "<div class='sbcn-gc'>" + than + "</div>"
                    : "<details class='sbcn-gc sbcn-gc--cu'><summary>" + esc(g.TieuDe) + "</summary>" + than + "</details>";
            });
        }
        return h + "</section>";
    }
    function dongChucNang(x, moi) {
        var url = x.Url || "#";
        return "<li class='sbcn-cn'><i class='fas " + (moi ? "fa-star" : "fa-check-circle") + " sbcn-cn__ic' aria-hidden='true'></i>" +
            "<span class='sbcn-cn__ten'><b>" + esc(x.TenGoi || x.ControllerName) + "</b><small>" + esc(x.TenNhom || "") + "</small></span>" +
            "<span class='sbcn-cn__nut'>" +
            "<a class='btn btn-sm sbcn-nut' href='" + esc(url) + "' data-mo='1'><i class='fas fa-external-link-alt' aria-hidden='true'></i>Mở</a>" +
            "<a class='btn btn-sm sbcn-nut' href='" + esc(url) + "#sbtour' data-mo='1' title='Giới thiệu nhanh từng bước các vùng chính của màn'><i class='fas fa-route' aria-hidden='true'></i>Xem nhanh</a>" +
            (x.HuongDanMa ? "<a class='btn btn-sm sbcn-nut' href='" + urlHd(x.HuongDanMa) + "' data-hd='" + esc(x.HuongDanMa) + "' title='" + esc(x.HuongDanTieuDe || "Hướng dẫn") + "'><i class='fas fa-question-circle' aria-hidden='true'></i>Hướng dẫn</a>" : "") +
            "</span></li>";
    }
    function veChucNang() {
        var moi = (DL && DL.ChucNangMoi) || [], gan = (DL && DL.GanDay) || [];
        if (moi.length) return "<section class='sbcn-muc'><h3 class='sbcn-muc__tieude'><i class='fas fa-unlock-alt' aria-hidden='true'></i>Chức năng mới được phân quyền <span class='sbcn-so'>" + moi.length + "</span></h3>" +
            "<p class='sbcn-phu'>Bạn vừa được cấp quyền sử dụng các màn sau.</p><ul class='sbcn-ds'>" + moi.map(function (x) { return dongChucNang(x, true); }).join("") + "</ul></section>";
        if (gan.length) return "<section class='sbcn-muc'><h3 class='sbcn-muc__tieude'><i class='fas fa-history' aria-hidden='true'></i>Chức năng được cấp gần đây</h3><ul class='sbcn-ds'>" +
            gan.map(function (x) { return dongChucNang(x, false); }).join("") + "</ul></section>";
        return "";
    }
    function veLichSu() {
        var ds = (DL && DL.LichSu) || []; if (ds.length < 2) return "";
        return "<details class='sbcn-muc sbcn-ls'><summary class='sbcn-muc__tieude'><i class='fas fa-stream' aria-hidden='true'></i>Lịch sử phiên bản <span class='sbcn-so'>" + ds.length + "</span></summary><ol class='sbcn-ls__ds'>" +
            ds.map(function (x) {
                var ngay = (x.NgayCapNhat || "").slice(0, 10).split("-").reverse().join("/");
                return "<li><a href='" + urlHd(x.Ma) + "' data-hd='" + esc(x.Ma) + "'><b>" + esc(x.TieuDe) + "</b><small>" + esc(ngay) + (x.MoTa ? " · " + esc(x.MoTa) : "") + "</small></a></li>";
            }).join("") + "</ol></details>";
    }
    function mo() {
        if (!DL) { tai(true).then(mo, function (e) { if (w.toastr) toastr.warning(e.message); }); return; }
        dong(true); dongToast(false);
        truocDo = d.activeElement;
        nen = d.createElement("div"); nen.className = "sbcn-nen";
        hop = d.createElement("div"); hop.className = "sbcn-hop"; hop.setAttribute("role", "dialog"); hop.setAttribute("aria-modal", "true"); hop.setAttribute("aria-labelledby", "sbcnTieuDe");
        var cn = veChucNang();
        hop.innerHTML =
            "<div class='sbcn-dau'><span class='sbcn-dau__ic'><i class='fas fa-gift' aria-hidden='true'></i></span><h2 id='sbcnTieuDe'>Có gì mới</h2>" +
            "<button type='button' class='sbcn-x' data-dong aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sbcn-than'>" + (tq().SoChucNangMoi ? cn + veGhiChu() : veGhiChu() + cn) + veLichSu() + "</div>" +
            "<div class='sbcn-chan'><a class='btn sbcn-nut' href='/Home/HuongDan'><i class='fas fa-book' aria-hidden='true'></i>Hướng dẫn<span class='sbcn-an-dt'>&nbsp;sử dụng</span></a>" +
            "<button type='button' class='btn btn-primary' data-dong><i class='fas fa-check' aria-hidden='true'></i>Đã xem</button></div>";
        d.body.appendChild(nen); d.body.appendChild(hop);
        d.documentElement.classList.add("sbcn-mo");
        nen.addEventListener("click", function () { dong(); });
        hop.addEventListener("click", function (e) {
            if (e.target.closest("[data-dong]")) { e.preventDefault(); dong(); return; }
            var hd = e.target.closest("a[data-hd]");
            if (hd && w.SBHelp && w.SBHelp.open && !e.ctrlKey && !e.metaKey) { e.preventDefault(); daXem(); dong(true); w.SBHelp.open(hd.getAttribute("data-hd")); return; }
            var a = e.target.closest("a[href]");
            if (a && !e.ctrlKey && !e.metaKey) { e.preventDefault(); var href = a.getAttribute("href"); daXem().then(function () { location.href = href; }, function () { location.href = href; }); }
        });
        setTimeout(function () { var b = hop && hop.querySelector(".btn-primary"); if (b) try { b.focus({ preventScroll: true }); } catch (e) { } }, 30);
    }
    function daXem() {
        if (!soChuaXem()) return Promise.resolve();
        var pb = tq().PhienBanHienTai || phienBan();
        return goi("daxem", { PhienBan: pb, Loai: "TATCA" }).then(function () {
            if (DL && DL.TongQuan) { DL.TongQuan.CoPhienBanMoi = false; DL.TongQuan.PhienBanDaXem = pb; DL.TongQuan.SoChucNangMoi = 0; DL.GanDay = (DL.ChucNangMoi || []).concat(DL.GanDay || []); DL.ChucNangMoi = []; }
            try { sessionStorage.setItem(KHOA_TAM, JSON.stringify({ pb: phienBan(), t: Date.now(), dl: DL })); } catch (e) { }
            capNhatCham(); lamTuoiChuong();
        });
    }
    function dong(imLang) {
        if (!hop) return;
        hop.remove(); if (nen) nen.remove(); hop = nen = null;
        d.documentElement.classList.remove("sbcn-mo");
        if (!imLang) { daXem().catch(function () { }); if (truocDo && truocDo.focus) try { truocDo.focus({ preventScroll: true }); } catch (e) { } }
    }
    d.addEventListener("keydown", function (e) { if (e.key === "Escape" && hop) { e.stopPropagation(); dong(); } }, true);

    /* ---------- 11/12/2026: toast nhỏ góc phải dưới khi có phiên bản / chức năng mới ----------
       Dùng chung khay .sbtb-khay với Thông báo nhanh (sb-tbnhanh.js) → xếp chồng, không đè. Tự ẩn sau ~9 giây (thanh đếm ở đáy;
       rê chuột / đặt tiêu điểm vào thì dừng), ✕ đóng ngay. Ẩn hay đóng = đã xem (daXem TATCA) → không hiện lại cho phiên bản đó. */
    var toastEl = null, GIAY_TOAST = 9;
    function vatCan() { return d.querySelector(".tap-bao, .nda-bao, .sb-goc, .tt-khung > *, .sbcn-tour"); }   // khung tự hiện khác ở cùng góc
    function khayGoc() {
        var k = d.querySelector(".sbtb-khay");
        if (!k) { k = d.createElement("div"); k.className = "sbtb-khay"; k.setAttribute("aria-live", "polite"); d.body.appendChild(k); }
        return k;
    }
    function nhacMoLaiTren(k) {   // điện thoại: nút «mở lại thông báo» #sbNhacMoLai nằm sát đáy phải → nâng khay lên trên nó
        if (innerWidth > 767.98) return;
        var n = d.getElementById("sbNhacMoLai"); if (!n || !n.getClientRects().length) return;
        k.style.bottom = Math.max(10, innerHeight - n.getBoundingClientRect().top + 8) + "px"; k.setAttribute("data-sbcn-bottom", "1");
    }
    function moToast(lan) {
        if (toastEl || hop || !soChuaXem()) return;
        lan = lan || 0;
        if (vatCan() && lan < 10) { setTimeout(function () { moToast(lan + 1); }, 3000); return; }   // chờ khung khác ở góc tắt (tối đa ~30 giây)
        var t = tq(), pb = t.PhienBanHienTai || phienBan(), soCn = +t.SoChucNangMoi || 0, gc = ((DL && DL.GhiChu) || [])[0];
        var tieuDe = t.CoPhienBanMoi ? "Phiên bản mới" : "Có gì mới";
        var dong1 = t.CoPhienBanMoi ? ((gc && (gc.MoTa || gc.TieuDe)) || "Có gì mới trong phiên bản này") : "";
        if (soCn) dong1 = (dong1 ? dong1 + " · " : "") + "+" + soCn + " chức năng mới được cấp quyền";
        var k = khayGoc();
        toastEl = d.createElement("div"); toastEl.className = "sbtb-toast sbcn-toast"; toastEl.setAttribute("role", "status");
        toastEl.innerHTML =
            "<div class='sbcn-toast__dau'><i class='fas fa-gift' aria-hidden='true'></i><b>" + esc(tieuDe) + (t.CoPhienBanMoi && pb ? " <span class='sbcn-pb'>" + esc(pb) + "</span>" : "") + "</b>" +
            "<button type='button' class='sbcn-x' data-t='x' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sbcn-toast__than'><span class='sbcn-toast__dong' title='" + esc(dong1) + "'>" + esc(dong1) + "</span>" +
            "<button type='button' class='btn sbcn-nut sbcn-toast__xem' data-t='xem'>Xem chi tiết<i class='fas fa-chevron-right' aria-hidden='true'></i></button></div>" +
            "<span class='sbcn-toast__dem' aria-hidden='true' style='animation-duration:" + GIAY_TOAST + "s'></span>";
        toastEl.addEventListener("click", function (e) {
            var b = e.target.closest("[data-t]"); if (!b) return;
            var xem = b.getAttribute("data-t") === "xem";
            dongToast(!xem); if (xem) mo();          // «Xem chi tiết»: hộp đầy đủ tự đánh dấu đã xem khi đóng
        });
        toastEl.addEventListener("keydown", function (e) { if (e.key === "Escape") { e.stopPropagation(); dongToast(true); } });
        toastEl.querySelector(".sbcn-toast__dem").addEventListener("animationend", function () {
            if (!toastEl) return; toastEl.classList.add("sbcn-toast--an"); setTimeout(function () { dongToast(true); }, 350);
        });
        k.appendChild(toastEl); nhacMoLaiTren(k);
    }
    function dongToast(ghiDaXem) {
        if (!toastEl) return;
        var k = toastEl.parentNode; toastEl.remove(); toastEl = null;
        if (k && k.getAttribute("data-sbcn-bottom")) { k.style.bottom = ""; k.removeAttribute("data-sbcn-bottom"); }
        if (ghiDaXem) daXem().catch(function () { });
    }

    /* ---------- Chuông (sb-khung.js gọi SBCapNhat.nguonChuong(ds)) + menu tài khoản ---------- */
    function nguonChuong(ds) {
        var n = soChuaXem();
        ds.push({ nhom: "Hệ thống", ten: n ? "Có gì mới — phiên bản / chức năng mới" : "Có gì mới", so: n || null, icon: "fa-gift", tone: n ? "warning" : "primary", chay: mo });
        return ds;
    }
    function ganMenuTaiKhoan() {
        var mn = d.querySelector("nav.main-header .sb-user-menu"); if (!mn || mn.querySelector("[data-sbcn]")) return;
        var a = d.createElement("a"); a.className = "dropdown-item sb-dropdown-item"; a.href = "javascript:void(0)"; a.setAttribute("data-sbcn", "1");
        a.innerHTML = "<i class='fad fa-gift mr-2'></i> Có gì mới <b class='sbcn-cham' hidden></b>";
        a.addEventListener("click", function (e) { e.preventDefault(); mo(); });
        var hd = mn.querySelector("a[href*='HuongDan']"); if (hd) mn.insertBefore(a, hd); else mn.appendChild(a);
    }
    function capNhatCham() { var c = d.querySelector("[data-sbcn] .sbcn-cham"); if (c) { var n = soChuaXem(); c.hidden = !n; c.textContent = n || ""; } }

    /* ---------- Xem nhanh từng bước (tour) — màn mở bằng #sbtour ---------- */
    function hien(e) { if (!e || !e.getClientRects().length) return false; var r = e.getBoundingClientRect(); return r.width > 8 && r.height > 8 && getComputedStyle(e).visibility !== "hidden"; }
    function tim(sels) { for (var i = 0; i < sels.length; i++) { var ds = d.querySelectorAll(sels[i]); for (var j = 0; j < ds.length; j++) if (hien(ds[j]) && !ds[j].closest(".k-window, .modal, .sbcn-hop, #sbAiBar")) return ds[j]; } return null; }
    function nutThem() {
        var vung = d.getElementById("idpagebodywrapper") || d.body, ds = vung.querySelectorAll("button, a.btn, .k-button");
        for (var i = 0; i < ds.length; i++) { var b = ds[i]; if (!hien(b) || b.closest(".k-window, .modal, .k-grid-content, table, .sbk-hop, #sbAiBar")) continue; if (/^\s*(\+\s*)?(Thêm|Tạo|Lập)/i.test(b.textContent || "")) return b; }
        return null;
    }
    function buocTour() {
        var ten = (d.querySelector(".sbk-bc [aria-current], .sbk-bc span:last-child, .content-header h1, h1, .card-title") || {}).textContent || d.title || "màn này";
        ten = ten.replace(/\s+/g, " ").trim();
        var b = [], e;
        if ((e = tim([".content-header h1", "#idpagebodywrapper h1", "#idpagebodywrapper h2", ".sbk-bc", "#idpagebodywrapper .card-header"]))) b.push({ el: e, td: "Màn «" + ten + "»", nd: "Bạn vừa được cấp quyền dùng màn này. Vài bước sau giới thiệu các vùng chính." });
        if ((e = nutThem())) b.push({ el: e, td: "Thêm mới", nd: "Bấm «" + e.textContent.replace(/\s+/g, " ").trim() + "» để tạo bản ghi mới. Ô có dấu * là bắt buộc." });
        if ((e = tim(["#idpagebodywrapper input[type=search]", "#idpagebodywrapper input[placeholder*='Tìm']", "#idpagebodywrapper input[placeholder*='tìm']", "#idpagebodywrapper .sb-loc, #idpagebodywrapper .filter, #idpagebodywrapper [class*='loc']"]))) b.push({ el: e, td: "Tìm & lọc", nd: "Gõ từ khoá hoặc chọn điều kiện để thu hẹp danh sách." });
        if ((e = tim(["#idpagebodywrapper .k-grid", "#idpagebodywrapper table", "#idpagebodywrapper .sb-bang"]))) b.push({ el: e, td: "Danh sách", nd: "Dữ liệu của màn. Cột thao tác (sửa, xem, xoá…) ghim ở bên phải; bấm tiêu đề cột để sắp xếp." });
        if ((e = tim(["[data-sb-help]", "#sbHelpBtn", ".sb-help-btn", "#sbkChuongNut"]))) b.push({ el: e, td: "Cần trợ giúp?", nd: "Nhấn F1 hoặc nút Hướng dẫn để đọc tài liệu của màn này; hỏi Trợ lý AI bằng Ctrl/⌘+J." });
        else b.push({ el: null, td: "Cần trợ giúp?", nd: "Nhấn F1 để đọc hướng dẫn của màn này; hỏi Trợ lý AI bằng Ctrl/⌘+J." });
        return b;
    }
    var tourEl = null, vongEl = null;
    function tour() {
        var b = buocTour(), i = 0; if (!b.length) return;
        dongTour();
        vongEl = d.createElement("div"); vongEl.className = "sbcn-vong";
        tourEl = d.createElement("div"); tourEl.className = "sbcn-tour"; tourEl.setAttribute("role", "dialog"); tourEl.setAttribute("aria-live", "polite");
        d.body.appendChild(vongEl); d.body.appendChild(tourEl);
        function ve() {
            var s = b[i];
            if (s.el) { try { s.el.scrollIntoView({ block: "center", behavior: "auto" }); } catch (e) { } }
            var r = s.el ? s.el.getBoundingClientRect() : null;
            vongEl.hidden = !r;
            if (r) { vongEl.style.left = (r.left - 4) + "px"; vongEl.style.top = (r.top - 4) + "px"; vongEl.style.width = (r.width + 8) + "px"; vongEl.style.height = Math.min(r.height + 8, innerHeight - 16) + "px"; }
            tourEl.innerHTML = "<div class='sbcn-tour__dau'><b>" + esc(s.td) + "</b><span class='sbcn-tour__so'>" + (i + 1) + "/" + b.length + "</span>" +
                "<button type='button' class='sbcn-x' data-t='x' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div><p>" + esc(s.nd) + "</p>" +
                "<div class='sbcn-tour__nut'>" + (i ? "<button type='button' class='btn sbcn-nut' data-t='lui'>Trước</button>" : "<span></span>") +
                "<button type='button' class='btn btn-primary' data-t='toi'>" + (i < b.length - 1 ? "Tiếp" : "Xong") + "</button></div>";
            if (innerWidth >= 768 && r) {
                var tw = tourEl.offsetWidth, th = tourEl.offsetHeight;
                var top = r.bottom + 12 + th < innerHeight ? r.bottom + 12 : Math.max(8, r.top - th - 12);
                tourEl.style.left = Math.max(8, Math.min(innerWidth - tw - 8, r.left)) + "px"; tourEl.style.top = top + "px";
            } else { tourEl.style.left = ""; tourEl.style.top = ""; }
            var n = tourEl.querySelector("[data-t=toi]"); if (n) try { n.focus({ preventScroll: true }); } catch (e) { }
        }
        tourEl.addEventListener("click", function (e) {
            var t = e.target.closest("[data-t]"); if (!t) return; var k = t.getAttribute("data-t");
            if (k === "x" || (k === "toi" && i >= b.length - 1)) { dongTour(); return; }
            i += k === "toi" ? 1 : -1; ve();
        });
        ve();
    }
    function dongTour() { if (tourEl) tourEl.remove(); if (vongEl) vongEl.remove(); tourEl = vongEl = null; }
    d.addEventListener("keydown", function (e) { if (e.key === "Escape" && tourEl) dongTour(); });
    w.addEventListener("resize", function () { if (tourEl) dongTour(); });

    /* ---------- Khởi động ---------- */
    function batDau() {
        if (NHUNG || /^\/Account\//i.test(location.pathname)) return;
        if (location.hash === "#sbtour") {
            try { history.replaceState(null, "", location.pathname + location.search); } catch (e) { }
            setTimeout(tour, 1400);
        }
        ganMenuTaiKhoan();
        tai(false).then(function () {
            capNhatCham();
            // 11/12/2026: không tự bật hộp lớn nữa — toast nhỏ góc phải dưới, tự ẩn (hộp đầy đủ mở bằng «Xem chi tiết» / chuông / menu tài khoản)
            if (soChuaXem()) setTimeout(function () { if (!tourEl && !hop) moToast(); }, 1200);
        }, function () { });
    }
    w.SBCapNhat = { mo: mo, moToast: moToast, nguonChuong: nguonChuong, tour: tour, taiLai: function () { return tai(true); } };
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", batDau); else batDau();
})(window, document);
