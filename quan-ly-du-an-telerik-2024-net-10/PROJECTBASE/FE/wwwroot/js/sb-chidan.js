/* ===== SmartBee — CHỈ DẪN TRỰC TIẾP TRÊN MÀN HÌNH (07/12/2026) =====
   Chủ dự án: «hướng dẫn tương tác trực tiếp trên màn hình, để người dùng tự thao tác mà không cần người hỗ trợ».
   - Bộ chạy dùng chung kiểu tour: tô sáng từng nút / ô CÓ THẬT trên màn, Tiếp / Quay lại / ✕ (Esc, bấm nền), chạy được trên điện thoại.
   - KHÔNG BỊA: bước trỏ tới phần tử không có / đang ẩn (kể cả ẩn theo quyền: view không vẽ nút, .sb-an-khongquyen) thì BỎ QUA.
   - Nguồn chỉ dẫn: (1) danh sách mặc định cuối tệp; (2) tài liệu hướng dẫn trong DB (HETHONG_HUONGDAN) — khối ```sb-chidan {JSON}``` trong
     nội dung tài liệu gắn đúng màn → admin/ceo sửa bằng màn Tài liệu hướng dẫn sẵn có (có phiên bản + khôi phục), không cần bảng/SP mới.
   - Lối vào: nút «Hướng dẫn màn này» ở footer (cạnh nút Hướng dẫn / F1), ngăn Tài liệu hướng dẫn, trợ lý Hỏi AI (công cụ start_ui_guide),
     Shift+F1. Quyền đọc qua /Home/QuyenChiTiet (quyền hiệu lực của chính mình), không tạo quyền mới.
   API: SBChiDan.start_ui_guide(ma) · dsTrang() · timTheoCauHoi(q) · dangKy(cd) · dung() · kiemQuyen(ma, can) · thaoTac(q, ghiTin) */
(function (w, d) {
    "use strict";
    if (w.SBChiDan) return;

    var DS = [];                  // mọi chỉ dẫn đã đăng ký
    var QUYEN = {};               // nhớ quyền chi tiết theo mã quyền (một lần tải trang)
    var dang = null;              // chỉ dẫn đang chạy
    var CHO_KHOA = "sbChiDanCho", NHO_TL = "sbChiDanTL:";

    function esc(s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]; }); }
    // nội dung bước cho phép <b>, <i>, <br>, <kbd> — còn lại thoát hết (nội dung có thể đến từ tài liệu trong DB)
    function anToan(s) { return esc(s).replace(/&lt;(\/?)(b|i|br|kbd|em|strong)\s*\/?&gt;/gi, "<$1$2>"); }
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function chuanTrang(p) { p = String(p || "").split(/[?#]/)[0].toLowerCase().replace(/\/+$/, ""); return p.replace(/\/index$/, "") || "/"; }
    function laDt() { return w.matchMedia && w.matchMedia("(max-width: 767.98px)").matches; }
    function el(tag, cls, html) { var e = d.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; }

    /* ---------- Đăng ký & chọn chỉ dẫn theo màn ---------- */
    function dangKy(cd) {
        (Array.isArray(cd) ? cd : [cd]).forEach(function (x) {
            if (!x || !x.ma || !Array.isArray(x.buoc) || !x.buoc.length) return;
            if (typeof x.trang === "string") x.trang = [x.trang];   // tài liệu DB hay ghi một chuỗi
            x.trang = (x.trang && x.trang.length ? x.trang : ["*"]);
            for (var i = 0; i < DS.length; i++) if (DS[i].ma === x.ma) { DS[i] = x; capNut(); return; }   // tài liệu DB ghi đè mặc định cùng mã
            DS.push(x);
        });
        capNut();
    }
    function khopTrang(cd, path) {
        var p = chuanTrang(path || location.pathname);
        return cd.trang.some(function (t) { return t === "*" || chuanTrang(t) === p; });
    }
    function layCd(ma) { for (var i = 0; i < DS.length; i++) if (DS[i].ma === ma) return DS[i]; return null; }

    /* ---------- Quyền hiệu lực của chính mình (chỉ để ẩn / từ chối sớm; BE vẫn kiểm thật) ---------- */
    function taiQuyen(ds) {
        var can = ds.filter(function (c) { return c && QUYEN[c] === undefined; });
        if (!can.length) return Promise.resolve(QUYEN);
        return fetch("/Home/QuyenChiTiet?ds=" + encodeURIComponent(can.join(",")), { credentials: "same-origin", headers: { "X-Requested-With": "XMLHttpRequest" } })
            .then(function (r) { return r.ok ? r.json() : null; })
            .then(function (r) { var dl = (r && r.Data) || {}; can.forEach(function (c) { QUYEN[c] = dl[c] || null; }); return QUYEN; })
            .catch(function () { return QUYEN; });   // chưa đọc được → không ẩn (bước vẫn tự bỏ khi nút không có)
    }
    var TEN_QUYEN = { Xem: "Xem", Them: "Thêm", CapNhat: "Cập nhật", Xoa: "Xoá", Duyet: "Duyệt" };
    // → Promise<{duoc:bool, ten:"Thêm — <tên màn>"}>; quyen = {ma:"quanlyduancontroller", can:"Them", man:"Dự án"}
    function kiemQuyen(quyen) {
        if (!quyen || !quyen.ma) return Promise.resolve({ duoc: true });
        var ma = String(quyen.ma).toLowerCase(), can = quyen.can || "Xem";
        return taiQuyen([ma]).then(function () {
            var q = QUYEN[ma];
            return { duoc: q === undefined || q === null ? null : !!q[can], ten: (TEN_QUYEN[can] || can) + (quyen.man ? " — " + quyen.man : ""), ma: ma };
        });
    }
    function locTheoQuyen(ds) {
        var ma = ds.map(function (x) { return x.quyen && String(x.quyen.ma || "").toLowerCase(); }).filter(Boolean);
        return taiQuyen(ma).then(function () {
            return ds.filter(function (x) { if (!x.quyen) return true; var q = QUYEN[String(x.quyen.ma).toLowerCase()]; return !q || !!q[x.quyen.can || "Xem"]; });
        });
    }
    function dsTrang() {
        return napTaiLieu().then(function () { return locTheoQuyen(DS.filter(function (x) { return khopTrang(x) && !x.an; })); });
    }

    /* ---------- Chỉ dẫn lưu trong Tài liệu hướng dẫn (DB): khối ```sb-chidan … ``` ---------- */
    var napHua = null;
    function napTaiLieu() {
        if (napHua) return napHua;
        var p = chuanTrang(location.pathname), nho = null;
        try { nho = JSON.parse(sessionStorage.getItem(NHO_TL + p) || "null"); } catch (e) { }
        if (nho && Date.now() - nho.l < 10 * 60000) { dangKy(nho.d); return (napHua = Promise.resolve()); }
        var hdr = { credentials: "same-origin", headers: { "X-Requested-With": "XMLHttpRequest" } };
        napHua = fetch("/Home/HuongDanDanhSach?trang=" + encodeURIComponent(location.pathname), hdr)
            .then(function (r) { return r.ok ? r.json() : null; })
            .then(function (r) {
                var ds = ((r && r.Data) || []).filter(function (x) { return !(x.ViTri || []).every(function (v) { return v === "*"; }); }).slice(0, 4);
                return Promise.all(ds.map(function (x) {
                    return fetch("/Home/HuongDanChiTiet?ma=" + encodeURIComponent(x.Ma), hdr).then(function (r) { return r.ok ? r.json() : null; })
                        .then(function (r) { return docKhoi(r && r.Data, x.ViTri); }).catch(function () { return []; });
                }));
            })
            .then(function (mang) {
                var tat = [].concat.apply([], mang || []);
                try { sessionStorage.setItem(NHO_TL + p, JSON.stringify({ l: Date.now(), d: tat })); } catch (e) { }
                dangKy(tat);
            })
            .catch(function () { });
        return napHua;
    }
    function docKhoi(t, viTri) {
        var kq = [], re = /```sb-chidan[^\n]*\n([\s\S]*?)```/g, m;
        if (!t || !t.NoiDung) return kq;
        while ((m = re.exec(t.NoiDung))) {
            try {
                var x = JSON.parse(m[1]);
                (Array.isArray(x) ? x : [x]).forEach(function (c) {
                    // ViTri của tài liệu = tên controller («QuanLyTamUng») hoặc đường dẫn → «/QuanLyTamUng»
                    if (!c.trang && viTri) c.trang = viTri.filter(function (v) { return v && v !== "*"; }).map(function (v) { v = String(v).trim(); return v.charAt(0) === "/" ? v : "/" + v; });
                    c.nguon = "Tài liệu: " + (t.TieuDe || t.Ma); c.taiLieu = t.Ma; kq.push(c);
                });
            } catch (e) { if (w.console) console.warn("sb-chidan: khối JSON sai ở tài liệu", t.Ma, e); }
        }
        return kq;
    }

    /* ---------- Tìm phần tử CÓ THẬT, đang hiện ---------- */
    function hien(e) {
        if (!e || !e.isConnected || !e.getClientRects().length) return false;
        if (e.closest(".sb-an-khongquyen,[hidden],.d-none,.sbcd-bong")) return false;
        var r = e.getBoundingClientRect(); if (r.width < 4 || r.height < 4) return false;
        var vw = d.documentElement.clientWidth;   // cuộn «instant»: thanh tab cuộn mượt thì đo ngay vẫn còn ngoài màn · trượt khuất ngoài màn (menu trái trên điện thoại) — trong vùng cuộn ngang thì cuộn tới rồi xét lại
        if (r.right <= 0 || r.left >= vw) { try { e.scrollIntoView({ block: "nearest", inline: "nearest", behavior: "instant" }); } catch (x) { } r = e.getBoundingClientRect(); if (r.right <= 0 || r.left >= vw) return false; }
        for (var x = e; x && x.nodeType === 1; x = x.parentElement) {
            var cs = getComputedStyle(x);
            if (cs.visibility === "hidden" || cs.display === "none" || +cs.opacity === 0) return false;
        }
        return true;
    }
    function timPhanTu(b) {
        var sels = Array.isArray(b.chon) ? b.chon : [b.chon];
        var loc = b.chu ? boDau(b.chu) : null;
        for (var i = 0; i < sels.length; i++) {
            var ds; try { ds = d.querySelectorAll(sels[i]); } catch (e) { continue; }
            for (var j = 0; j < ds.length; j++) {
                var e = ds[j];
                if (!hien(e)) { var k = /^(INPUT|SELECT|TEXTAREA)$/.test(e.tagName) && e.closest(".k-widget:not(.k-window):not(.k-grid)"); if (k && hien(k)) e = k; else continue; }   // ô Kendo: ô gốc bị ẩn → khung Kendo (không lùi lên cả cửa sổ)
                if (loc && boDau(e.innerText || e.value || e.title || "").indexOf(loc) < 0) continue;
                if (e.disabled && !b.choTat) continue;
                return e;
            }
        }
        return null;
    }
    function choPhanTu(b, ms) {
        return new Promise(function (ok) {
            var bd = Date.now();
            (function thu() {
                var e = timPhanTu(b); if (e) return ok(e);
                if (Date.now() - bd >= ms) return ok(null);
                setTimeout(thu, 150);
            })();
        });
    }

    /* ---------- Giao diện: 4 tấm che quanh ô sáng (ô sáng vẫn bấm được) + vòng + bong bóng ---------- */
    var ui = null;
    function dungUi() {
        if (ui) return ui;
        ui = { che: [], vong: el("div", "sbcd-vong"), bong: el("div", "sbcd-bong") };
        for (var i = 0; i < 4; i++) { var c = el("div", "sbcd-che"); c.addEventListener("click", function () { dung("nen"); }); ui.che.push(c); d.body.appendChild(c); }
        ui.bong.setAttribute("role", "dialog"); ui.bong.setAttribute("aria-modal", "false"); ui.bong.setAttribute("aria-live", "polite"); ui.bong.tabIndex = -1;
        d.body.appendChild(ui.vong); d.body.appendChild(ui.bong);
        ui.bong.addEventListener("click", function (e) {
            var n = e.target.closest("[data-sbcd-lenh]"); if (!n) return;
            var l = n.getAttribute("data-sbcd-lenh");
            if (l === "tat") dung("nut"); else if (l === "lui") diToi(dang.i - 1, -1); else if (l === "tiep") bamTiep();
        });
        return ui;
    }
    function goUi() {
        if (!ui) return;
        ui.che.forEach(function (c) { c.remove(); }); ui.vong.remove(); ui.bong.remove(); ui = null;
    }
    function datKhung(e, x, y, wd, h) { e.style.left = x + "px"; e.style.top = y + "px"; e.style.width = Math.max(0, wd) + "px"; e.style.height = Math.max(0, h) + "px"; }
    function veLai() {
        if (!dang || !ui) return;
        var vw = d.documentElement.clientWidth, vh = w.innerHeight, e = dang.phan;
        if (e && !hien(e)) { var moi = timPhanTu(dang.cd.buoc[dang.i]); dang.phan = e = moi; }
        if (!e) {   // phần tử mất (popup đóng…) → che kín, bong bóng giữa màn
            datKhung(ui.che[0], 0, 0, vw, vh); [1, 2, 3].forEach(function (k) { datKhung(ui.che[k], 0, 0, 0, 0); });
            ui.vong.style.display = "none"; datBong(null, vw, vh); return;
        }
        var r = e.getBoundingClientRect(), p = 6;
        var x1 = Math.max(0, r.left - p), y1 = Math.max(0, r.top - p), x2 = Math.min(vw, r.right + p), y2 = Math.min(vh, r.bottom + p);
        datKhung(ui.che[0], 0, 0, vw, y1);                 // trên
        datKhung(ui.che[1], 0, y2, vw, vh - y2);           // dưới
        datKhung(ui.che[2], 0, y1, x1, y2 - y1);           // trái
        datKhung(ui.che[3], x2, y1, vw - x2, y2 - y1);     // phải
        ui.vong.style.display = ""; datKhung(ui.vong, x1, y1, x2 - x1, y2 - y1);
        datBong(r, vw, vh);
    }
    function datBong(r, vw, vh) {
        var b = ui.bong;
        if (laDt()) {   // điện thoại: ghim đáy; ô sáng nằm dưới chỗ bong bóng che (vd nút Lưu ở chân popup) → ghim lên đầu màn
            b.classList.add("is-dt"); b.style.left = b.style.top = "";
            var bhd = b.offsetHeight || 170; b.classList.toggle("is-tren", !!r && r.bottom > vh - bhd - 8 && r.top > bhd + 8); return;
        }
        b.classList.remove("is-dt", "is-tren");
        var bw = b.offsetWidth || 360, bh = b.offsetHeight || 180, m = 12, x, y;
        if (!r) { x = (vw - bw) / 2; y = (vh - bh) / 2; }
        else if (r.bottom + m + bh <= vh - 8) { y = r.bottom + m; x = r.left; }
        else if (r.top - m - bh >= 8) { y = r.top - m - bh; x = r.left; }
        else if (r.right + m + bw <= vw - 8) { x = r.right + m; y = r.top; }
        else if (r.left - m - bw >= 8) { x = r.left - m - bw; y = r.top; }
        else { x = (vw - bw) / 2; y = vh - bh - 16; }
        b.style.left = Math.round(Math.min(Math.max(8, x), vw - bw - 8)) + "px";
        b.style.top = Math.round(Math.min(Math.max(8, y), vh - bh - 8)) + "px";
    }
    var henVe = 0;
    function henVeLai() { if (henVe) return; henVe = requestAnimationFrame(function () { henVe = 0; veLai(); }); }

    /* ---------- Chạy chỉ dẫn ---------- */
    function start_ui_guide(ma, tuy) {
        tuy = tuy || {};
        return napTaiLieu().then(function () {
            var cd = layCd(ma);
            if (!cd) return { ok: false, ly_do: "khong-co", thong_bao: "Không có chỉ dẫn «" + ma + "»." };
            if (!khopTrang(cd)) {
                if (!cd.url) return { ok: false, ly_do: "khac-man", thong_bao: "Chỉ dẫn này dùng ở màn khác." };
                try { sessionStorage.setItem(CHO_KHOA, JSON.stringify({ ma: ma, l: Date.now() })); } catch (e) { }
                location.href = cd.url; return { ok: true, chuyen_man: cd.url };
            }
            var maBuoc = cd.buoc.map(function (b) { return b.quyen && String(b.quyen.ma || "").toLowerCase(); }).filter(Boolean);
            return taiQuyen(maBuoc).then(function () { return kiemQuyen(cd.quyen); }).then(function (q) {
                if (q.duoc === false) { thongBao("Bạn chưa có quyền <b>" + esc(q.ten) + "</b> nên không có bước nào để chỉ.", q.ma); return { ok: false, ly_do: "khong-quyen", can_quyen: q.ten }; }
                if (dang) dung("doi");
                dang = { cd: cd, i: -1, phan: null, boQua: 0, daThay: 0 };
                dungUi(); d.documentElement.classList.add("sbcd-dang");
                w.addEventListener("resize", henVeLai); w.addEventListener("scroll", henVeLai, true);
                dang.tick = setInterval(veLai, 500);
                return diToi(0, 1).then(function (thay) { return { ok: thay, ma: ma }; });
            });
        });
    }
    function diToi(i, huong) {
        if (!dang) return Promise.resolve(false);
        var cd = dang.cd, n = cd.buoc.length, phien = dang;
        if (i < 0) return Promise.resolve(true);
        if (i >= n) { ketThuc(); return Promise.resolve(true); }
        var b = cd.buoc[i];
        hienCho(i);
        if (b.quyen) {   // bước gắn quyền riêng (vd nút Thêm trong chỉ dẫn chỉ cần Xem): không có quyền → bỏ, kể cả khi view vẫn vẽ nút
            var qb = QUYEN[String(b.quyen.ma || "").toLowerCase()];
            if (qb && !qb[b.quyen.can || "Xem"]) {
                if (huong > 0 && i + 1 >= n) { ketThuc(); return Promise.resolve(true); }
                if (huong < 0 && i - 1 < 0) return diToi(Math.max(dang.i, 0), 1);
                dang.boQua++; return diToi(i + huong, huong);
            }
        }
        return choPhanTu(b, b.cho || (i === 0 ? 1500 : 900)).then(function (e) {
            if (dang !== phien) return false;
            if (!e) {   // không bịa: không có / đang ẩn (kể cả theo quyền) → bỏ bước
                if (huong > 0 && i + 1 >= n) { ketThuc(); return true; }
                if (huong < 0 && i - 1 < 0) return diToi(Math.max(dang.i, 0), 1);   // không còn bước nào phía trước → ở lại bước đang xem
                dang.boQua++; return diToi(i + huong, huong);
            }
            dang.i = i; dang.phan = e; dang.daThay++;
            try { e.scrollIntoView({ block: "center", inline: "nearest" }); } catch (x) { }
            veBong(); setTimeout(veLai, 30); setTimeout(veLai, 300);
            if (b.bam) {
                var bam = function () { e.removeEventListener("click", bam, true); setTimeout(function () { if (dang === phien && dang.i === i) diToi(i + 1, 1); }, 350); };
                e.addEventListener("click", bam, true); dang.goBam = function () { e.removeEventListener("click", bam, true); };
            }
            return true;
        });
    }
    function hienCho(i) {
        if (!ui) return;
        if (dang && dang.goBam) { dang.goBam(); dang.goBam = null; }
        ui.bong.innerHTML = "<div class='sbcd-dau'><b>" + esc(dang.cd.tieuDe) + "</b><button type='button' class='sbcd-x' data-sbcd-lenh='tat' title='Tắt chỉ dẫn (Esc)' aria-label='Tắt chỉ dẫn'>&times;</button></div>" +
            "<div class='sbcd-than sbcd-cho'><i class='fas fa-circle-notch fa-spin'></i> Đang tìm bước " + (i + 1) + "…</div>";
    }
    function veBong() {
        var cd = dang.cd, b = cd.buoc[dang.i], n = cd.buoc.length, cuoi = dang.i >= n - 1;
        var lui = dang.i > 0 && dang.daThay > 1;
        ui.bong.innerHTML =
            "<div class='sbcd-dau'><span class='sbcd-so'>" + (dang.i + 1) + "/" + n + "</span><b>" + anToan(b.tieuDe || cd.tieuDe) + "</b>" +
            "<button type='button' class='sbcd-x' data-sbcd-lenh='tat' title='Tắt chỉ dẫn (Esc)' aria-label='Tắt chỉ dẫn'>&times;</button></div>" +
            "<div class='sbcd-than'>" + anToan(b.noiDung || "") + (b.bam ? "<small class='sbcd-goiy'><i class='fas fa-hand-pointer'></i> Bấm vào ô đang sáng để làm tiếp</small>" : "") + "</div>" +
            "<div class='sbcd-chan'>" +
            "<button type='button' class='btn btn-light border' data-sbcd-lenh='lui'" + (lui ? "" : " disabled") + "><i class='fas fa-chevron-left'></i> Quay lại</button>" +
            "<button type='button' class='btn btn-primary' data-sbcd-lenh='tiep'>" + (cuoi ? "Xong <i class='fas fa-check'></i>" : (b.bam === "mo" ? "Mở giúp <i class='fas fa-chevron-right'></i>" : "Tiếp <i class='fas fa-chevron-right'></i>")) + "</button></div>";
        var tiep = ui.bong.querySelector("[data-sbcd-lenh='tiep']"); if (tiep) setTimeout(function () { try { tiep.focus({ preventScroll: true }); } catch (e) { } }, 0);
    }
    function bamTiep() {
        if (!dang) return;
        var b = dang.cd.buoc[dang.i];
        // «Mở giúp»: chỉ với bước ĐÁNH DẤU bam:"mo" (mở popup / tab / menu — không ghi dữ liệu). Nút Lưu / Xoá / Duyệt không bao giờ bấm hộ.
        if (b && b.bam === "mo" && dang.phan) { var e = dang.phan; if (dang.goBam) { dang.goBam(); dang.goBam = null; } e.click(); setTimeout(function () { if (dang) diToi(dang.i + 1, 1); }, 350); return; }
        diToi(dang.i + 1, 1);
    }
    function ketThuc() {
        var cd = dang && dang.cd, thay = dang ? dang.daThay : 0, bo = dang ? dang.boQua : 0;
        if (cd && cd.tuChay) ghiDaXem(cd.ma);
        dung("xong");
        if (!cd) return;
        if (!thay) thongBao("Màn này hiện không có phần nào của chỉ dẫn «" + esc(cd.tieuDe) + "» theo quyền của bạn.", cd.quyen && cd.quyen.ma);
        else if (typeof w.showSuccessNotify === "function") w.showSuccessNotify("Xong chỉ dẫn «" + cd.tieuDe + "»" + (bo ? " (bỏ " + bo + " bước không có trên màn)" : ""));
    }
    function dung() {
        if (!dang) return;
        if (dang.goBam) dang.goBam();
        clearInterval(dang.tick); dang = null;
        w.removeEventListener("resize", henVeLai); w.removeEventListener("scroll", henVeLai, true);
        d.documentElement.classList.remove("sbcd-dang"); goUi();
    }
    d.addEventListener("keydown", function (e) {
        if (!dang) { if (e.key === "F1" && e.shiftKey) { e.preventDefault(); e.stopPropagation(); moChon(); } return; }
        if (e.key === "Escape") { e.preventDefault(); e.stopImmediatePropagation(); dung("esc"); }
        else if (e.key === "ArrowRight" && !/INPUT|TEXTAREA|SELECT/.test((e.target || {}).tagName || "")) { e.preventDefault(); bamTiep(); }
        else if (e.key === "ArrowLeft" && !/INPUT|TEXTAREA|SELECT/.test((e.target || {}).tagName || "")) { e.preventDefault(); if (dang.i > 0) diToi(dang.i - 1, -1); }
    }, true);

    /* ---------- Thông báo nhỏ (có ✕) ---------- */
    function thongBao(html, maQuyen) {
        var o = d.querySelector(".sbcd-tb"); if (o) o.remove();
        var t = el("div", "sbcd-tb", "<i class='fas fa-info-circle'></i><span>" + html + "</span>" +
            (maQuyen && w.SBXinQuyen ? "<button type='button' class='btn btn-light border sbcd-xq'>Xin cấp quyền</button>" : "") +
            "<button type='button' class='sbcd-x' aria-label='Đóng'>&times;</button>");
        t.setAttribute("role", "status");
        d.body.appendChild(t);
        t.querySelector(".sbcd-x").addEventListener("click", function () { t.remove(); });
        var xq = t.querySelector(".sbcd-xq"); if (xq) xq.addEventListener("click", function () { t.remove(); w.SBXinQuyen.mo(maQuyen); });
        setTimeout(function () { if (t.isConnected) t.remove(); }, 9000);
    }

    /* ---------- Nút «Hướng dẫn màn này» (footer, cạnh nút Hướng dẫn) + bảng chọn ---------- */
    var nut = null, hop = null;
    function ganNut() {
        if (nut) return;
        var help = d.getElementById("sbHelpBtn");
        nut = el("button", "sbf-btn sbf-chidan", "<i class='fas fa-hand-pointer'></i>");
        nut.type = "button"; nut.id = "sbChiDanBtn"; nut.hidden = true;
        nut.title = "Hướng dẫn màn này — chỉ từng bước ngay trên màn (Shift+F1)"; nut.setAttribute("aria-label", "Hướng dẫn màn này");
        nut.addEventListener("click", function (e) { e.stopPropagation(); hop && hop.isConnected ? dongHop() : moChon(); });
        if (help && help.parentNode && !help.hidden) help.parentNode.insertBefore(nut, help.nextSibling);
        else { nut.classList.add("is-noi"); d.body.appendChild(nut); }   // không có footer (điện thoại / màn nhúng) → nút nổi góc dưới
        capNut();
        ganNhuong();
    }
    // 10/12/2026 — nút nổi (điện thoại / không footer) tự NHƯỜNG khi nằm đè lên nút / ô bấm được bên dưới
    // (vd «Lưu N thay đổi» ở Phân bổ nhanh): mờ đi + không bắt chạm; cuộn lệch ra là hiện lại. Chỉ xét khi nút đang position:fixed.
    var henNhuong = 0, daGanNhuong = false, BAM = "button,a[href],input,select,textarea,label,[role='button'],.k-button,.btn,.k-dropdown,.k-picker";
    function xetNhuong() {
        henNhuong = 0;
        if (!nut || nut.hidden || !nut.isConnected) return;
        if (w.getComputedStyle(nut).position !== "fixed") { nut.classList.remove("is-nhuong"); return; }
        var r = nut.getBoundingClientRect(), de = false, dd = [[.5, .5], [.12, .5], [.88, .5], [.5, .12], [.5, .88]];
        if (!r.width) return;
        for (var i = 0; i < dd.length && !de; i++) {
            var ds = d.elementsFromPoint(r.left + r.width * dd[i][0], r.top + r.height * dd[i][1]);
            for (var j = 0; j < ds.length; j++) {
                var x = ds[j]; if (x === nut || nut.contains(x)) continue;
                if (x.closest && x.closest(BAM)) de = true;
                break;   // chỉ xét phần tử ngay dưới nút
            }
        }
        nut.classList.toggle("is-nhuong", de);
    }
    function henXet() { if (!henNhuong) henNhuong = setTimeout(xetNhuong, 60); }
    function ganNhuong() {
        if (daGanNhuong) return; daGanNhuong = true;
        w.addEventListener("scroll", henXet, { passive: true, capture: true });   // capture: bắt cả khung cuộn bên trong
        w.addEventListener("resize", henXet);
        d.addEventListener("click", function () { setTimeout(henXet, 150); }, true);
        setInterval(function () { if (!d.hidden) henXet(); }, 1500);   // nội dung đổi không do cuộn (nút «Lưu» hiện ra…)
        henXet();
    }
    var henCap = 0;
    function capNut() {
        if (!nut) return; clearTimeout(henCap);
        henCap = setTimeout(function () {
            locTheoQuyen(DS.filter(function (x) { return khopTrang(x) && !x.an && x.trang.indexOf("*") < 0; }))
                .then(function (ds) { nut.hidden = !ds.length; if (ds.length) nut.setAttribute("data-so", ds.length); });
        }, 150);
    }
    function dongHop() { if (hop) { hop.remove(); hop = null; } }
    function moChon() {
        dongHop();
        return dsTrang().then(function (ds) {
            var rieng = ds.filter(function (x) { return x.trang.indexOf("*") < 0; }), chung = ds.filter(function (x) { return x.trang.indexOf("*") >= 0; });
            if (rieng.length === 1 && !chung.length) return start_ui_guide(rieng[0].ma);
            hop = el("div", "sbcd-hop");
            hop.setAttribute("role", "dialog"); hop.setAttribute("aria-label", "Chọn chỉ dẫn trên màn");
            var muc = function (x) {
                return "<button type='button' class='sbcd-muc' data-sbcd='" + esc(x.ma) + "'><i class='fas " + esc(x.icon || "fa-hand-pointer") + "'></i><span><b>" + esc(x.tieuDe) + "</b>" +
                    (x.moTa ? "<small>" + esc(x.moTa) + "</small>" : "") + "</span></button>";
            };
            hop.innerHTML = "<div class='sbcd-dau'><b><i class='fas fa-hand-pointer'></i> Hướng dẫn màn này</b><button type='button' class='sbcd-x' aria-label='Đóng'>&times;</button></div>" +
                (rieng.length ? rieng.map(muc).join("") : "<div class='sbcd-rong'>Màn này chưa có chỉ dẫn riêng.</div>") +
                (chung.length ? "<div class='sbcd-nhom'>Chung</div>" + chung.map(muc).join("") : "") +
                "<div class='sbcd-chan2'><a href='javascript:void(0)' class='sbcd-tl'><i class='fas fa-book-open'></i> Tài liệu hướng dẫn (F1)</a></div>";
            d.body.appendChild(hop);
            hop.querySelector(".sbcd-x").addEventListener("click", dongHop);
            hop.querySelector(".sbcd-tl").addEventListener("click", function () { dongHop(); if (w.SBHelp) w.SBHelp.open(); });
            setTimeout(function () { var f = hop && hop.querySelector(".sbcd-muc"); if (f) f.focus(); }, 0);
        });
    }
    d.addEventListener("click", function (e) {
        var a = e.target.closest && e.target.closest("[data-sbcd]");
        if (a) { e.preventDefault(); dongHop(); if (w.SBHelp) w.SBHelp.hide(); start_ui_guide(a.getAttribute("data-sbcd")); return; }
        if (hop && !hop.contains(e.target) && e.target !== nut && !(nut && nut.contains(e.target))) dongHop();
    });
    d.addEventListener("keydown", function (e) { if (e.key === "Escape" && hop) dongHop(); });

    /* ---------- Trợ lý Hỏi AI: hiểu ý «làm sao / cách…» và «… giúp / hộ» ---------- */
    var HOI_CACH = /(lam sao|lam the nao|the nao de|cach (nao|de|dung|tao|them|lam|xem|tim|loc|giao|duyet|sua|cham|lap|mo)|^cach |huong dan|chi (toi|minh|em|giup)|o dau|cho nao|bam (vao )?dau|nut nao)/;
    var NHO = { "cach": 1, "lam": 1, "sao": 1, "the": 1, "nao": 1, "de": 1, "toi": 1, "minh": 1, "em": 1, "o": 1, "dau": 1, "huong": 1, "dan": 1, "chi": 1, "giup": 1, "voi": 1, "nhu": 1, "va": 1, "cua": 1, "mot": 1, "cho": 1, "trong": 1, "tren": 1, "man": 1, "hinh": 1, "nay": 1, "duoc": 1, "khong": 1, "a": 1, "nhe": 1, "vay": 1, "dung": 1 };
    function tu(s) { return boDau(s).replace(/[^a-z0-9 ]/g, " ").split(/\s+/).filter(function (x) { return x && !NHO[x]; }); }
    function diem(cd, q) {
        var qb = " " + boDau(q).replace(/[^a-z0-9 ]/g, " ").replace(/\s+/g, " ") + " ", s = 0;
        (cd.tuKhoa || []).forEach(function (k) { var kb = boDau(k).trim(); if (kb && qb.indexOf(" " + kb + " ") >= 0) s += 2 + kb.split(" ").length; });
        var tq = tu(q), tt = tu(cd.tieuDe + " " + (cd.moTa || ""));
        tq.forEach(function (x) { if (tt.indexOf(x) >= 0) s += 1; });
        if (khopTrang(cd) && cd.trang.indexOf("*") < 0) s += 1;
        return s;
    }
    // → Promise<{cd, diem, khongQuyen?, canQuyen?, maQuyen?} | null>. Chỉ dẫn khớp nhất mà người dùng KHÔNG có quyền → khongQuyen:true
    //   (trợ lý nói rõ cần quyền gì, không chỉ bước).
    function timTheoCauHoi(q) {
        return napTaiLieu().then(function () {
            var tot = null;
            DS.forEach(function (cd) { if (cd.an) return; var s = diem(cd, q); if (s >= 4 && (!tot || s > tot.diem)) tot = { cd: cd, diem: s }; });
            if (!tot || !tot.cd.quyen) return tot;
            return kiemQuyen(tot.cd.quyen).then(function (r) {
                if (r.duoc === false) { tot.khongQuyen = true; tot.canQuyen = r.ten; tot.maQuyen = r.ma; }
                return tot;
            });
        });
    }
    function tuChoiHtml(k) {
        return "Chức năng <b>" + esc(k.cd.tieuDe) + "</b> cần quyền <b>" + esc(k.canQuyen) + "</b> — tài khoản của bạn chưa có, nên mình không chỉ bước được." +
            (w.SBXinQuyen ? "<div class='sbai-links'><a href='javascript:void(0)' data-sbcd-xinquyen='" + esc(k.maQuyen) + "'><i class='fas fa-key'></i> Xin cấp quyền</a></div>" : "");
    }
    d.addEventListener("click", function (e) {
        var a = e.target.closest && e.target.closest("[data-sbcd-xinquyen]");
        if (a && w.SBXinQuyen) { e.preventDefault(); w.SBXinQuyen.mo(a.getAttribute("data-sbcd-xinquyen")); }
    });
    function laHoiCach(q) { return HOI_CACH.test(boDau(q)); }
    // câu trả lời: tối đa 3 gạch đầu dòng (tomTat do người viết chỉ dẫn soạn, mỗi dòng < 15 từ)
    function traLoiHtml(cd) {
        var ds = (cd.tomTat || []).slice(0, 3);
        if (!ds.length) ds = cd.buoc.slice(0, 3).map(function (b) { return b.tieuDe; });
        return "<b>" + esc(cd.tieuDe) + "</b><ul class='sbai-3dong'>" + ds.map(function (x) { return "<li>" + anToan(x) + "</li>"; }).join("") + "</ul>" +
            "<div class='sbai-links'><a href='javascript:void(0)' data-sbcd='" + esc(cd.ma) + "'><i class='fas fa-hand-pointer'></i> Chỉ lại trên màn</a></div>";
    }

    /* ---------- Thao tác hộ («Tạo giúp…», «Tìm giúp…») — kiểm quyền trước, ghi DB chỉ sau khi người dùng xác nhận trên form ---------- */
    var THAO_TAC = [
        { ma: "congviec", re: /(cong viec|viec moi|giao viec|\bviec\b)/, ten: "công việc", quyen: { ma: "quanlycongvieccontroller", can: "Them", man: "Quản lý công việc" }, prefill: true, url: "/QuanLyCongViec/Index" },
        { ma: "duan", re: /du an/, ten: "dự án", quyen: { ma: "quanlyduancontroller", can: "Them", man: "Dự án" }, url: "/QuanLyDuAn#sbthem" },
        { ma: "nhansu", re: /(nhan su|nhan vien|ho so)/, ten: "hồ sơ nhân sự", quyen: { ma: "thongtinnhansucontroller", can: "Them", man: "Thông tin nhân sự" }, url: "/ThongTinNhanSu#sbthem" },
        { ma: "tamung", re: /tam ung/, ten: "phiếu tạm ứng", quyen: { ma: "quanlytamungcontroller", can: "Them", man: "Tạm ứng" }, url: "/QuanLyTamUng#sbthem" },
        { ma: "phieuchi", re: /phieu chi/, ten: "phiếu chi", quyen: { ma: "quanlychicontroller", can: "Them", man: "Phiếu chi" }, url: "/QuanLyChi#sbthem" },
        { ma: "nghiphep", re: /(nghi phep|don nghi)/, ten: "đơn nghỉ phép", quyen: { ma: "nghiphepcontroller", can: "Them", man: "Nghỉ phép" }, url: "/NghiPhep#sbthem" }
    ];
    var RE_TAO = /^(hay |vui long |nho |ban )?((tao|them|lap|giao)( giup| ho| dum| cho)( toi| minh| em)?|giup (toi |minh |em )?(tao|them|lap|giao))\s+/;
    var RE_TIM = /^(hay |vui long |nho |ban )?((tim|tra|tra cuu)( giup| ho| dum)( toi| minh| em)?|giup (toi |minh |em )?(tim|tra cuu))\s+/;
    function laThaoTac(q) { var b = boDau(q).trim(); return RE_TAO.test(b) ? "tao" : RE_TIM.test(b) ? "tim" : null; }
    // ghiTin(html) → phần tử tin nhắn của trợ lý (sb-ai.js addMsg). Trả Promise<bool đã xử lý>
    function thaoTac(q, ghiTin) {
        var loai = laThaoTac(q); if (!loai) return Promise.resolve(false);
        var b = boDau(q).trim();
        if (loai === "tim") {
            var mGoc = q.trim().split(/\s+/), bo = (b.match(RE_TIM) || [""])[0].trim().split(/\s+/).length;
            var tuKhoa = mGoc.slice(bo).join(" ").trim();
            var loaiTu = /^(du an|nhan su|nhan vien|phieu chi|ho so)\s+/.exec(boDau(tuKhoa));   // «dự án Bình Dương» → «Bình Dương» (Ctrl+K đã chia nhóm)
            if (loaiTu) tuKhoa = tuKhoa.split(/\s+/).slice(loaiTu[1].split(" ").length).join(" ");
            if (!tuKhoa) { ghiTin("Bạn muốn tìm gì? Ví dụ: <i>Tìm giúp dự án Bình Dương</i>."); return Promise.resolve(true); }
            if (w.SBKhung && w.SBKhung.moLenh) {
                ghiTin("Mình mở <b>bảng tìm Ctrl+K</b> với «" + esc(tuKhoa) + "» — chỉ hiện dự án / nhân sự / phiếu chi bạn có quyền xem.");
                setTimeout(function () { w.SBKhung.moLenh(tuKhoa); }, 250);
                return Promise.resolve("dong");
            }
            ghiTin("Gõ «" + esc(tuKhoa) + "» vào ô <b>Tìm</b> trên đầu trang để lọc màn này."); return Promise.resolve(true);
        }
        var tt = null; for (var i = 0; i < THAO_TAC.length; i++) if (THAO_TAC[i].re.test(b)) { tt = THAO_TAC[i]; break; }
        if (!tt) {   // không nhận ra loại → nhờ trợ lý AI (nếu BE bật) đoán loại; không có thì nói rõ loại tạo hộ được
            return hoiAI(q, ghiTin).then(function (kq) {
                if (kq) return kq;
                ghiTin("Mình chỉ tạo hộ được: " + THAO_TAC.map(function (x) { return x.ten; }).join(", ") + ". Bạn nói rõ loại cần tạo nhé.");
                return true;
            });
        }
        // tên: phần sau từ khoá loại (giữ dấu theo câu gốc) — ví dụ «Tạo giúp công việc Kiểm tra hồ sơ BHH» → «Kiểm tra hồ sơ BHH»
        var goc = q.trim(), bGoc = boDau(goc), m = tt.re.exec(bGoc), ten = "";
        if (m) { ten = goc.slice(m.index + m[0].length).replace(/^[\s:«"'–-]+|[\s»"'.?!]+$/g, "").replace(/^(ten|tên|la|là)\s+/i, ""); }
        return taoTheoLoai(tt, ten, ghiTin);
    }
    function taoTheoLoai(tt, ten, ghiTin) {
        return kiemQuyen(tt.quyen).then(function (r) {
            if (r.duoc === false) {
                var tin = ghiTin("Xin lỗi, bạn chưa có quyền <b>" + esc(r.ten) + "</b> nên mình không tạo " + esc(tt.ten) + " hộ được." +
                    (w.SBXinQuyen ? "<div class='sbai-links'><a href='javascript:void(0)' class='sbcd-xinq'><i class='fas fa-key'></i> Xin cấp quyền " + esc(r.ten) + "</a></div>" : ""));
                var a = tin && tin.querySelector && tin.querySelector(".sbcd-xinq"); if (a) a.addEventListener("click", function () { w.SBXinQuyen.mo(r.ma); });
                return true;
            }
            var tin2 = ghiTin("Mình sẽ mở <b>form tạo " + esc(tt.ten) + "</b>" + (ten && tt.prefill ? " điền sẵn tên «<b>" + esc(ten) + "</b>»" : "") +
                ". <b>Chưa có gì được lưu</b> — bạn kiểm tra rồi bấm <b>Lưu</b> trên form để xác nhận." +
                "<div class='sbai-links'><a href='javascript:void(0)' class='sbcd-dongy'><i class='fas fa-check'></i> Mở form</a><a href='javascript:void(0)' class='sbcd-huy'><i class='fas fa-times'></i> Thôi</a></div>");
            var ok = tin2 && tin2.querySelector && tin2.querySelector(".sbcd-dongy"), huy = tin2 && tin2.querySelector && tin2.querySelector(".sbcd-huy");
            if (huy) huy.addEventListener("click", function () { var l = huy.parentNode; l.innerHTML = "<small>Đã huỷ, không tạo gì.</small>"; });
            if (ok) ok.addEventListener("click", function () {
                if (tt.prefill) { try { sessionStorage.setItem("sb_cv_prefill", JSON.stringify({ ten: ten, moTa: "" })); } catch (e) { } }   // màn Công việc đọc sb_cv_prefill → popup Thêm điền sẵn (đã có)
                w.location.href = tt.url;
            });
            return true;
        });
    }

    /* ---------- Trợ lý AI phía máy chủ (Claude Haiku 5.5 — BE cauhinhhethong/trolyai-hoi qua /Home/TroLyHoi) ----------
       Mô hình chỉ CHỌN: mã chỉ dẫn / loại form / từ khoá + ≤ 3 dòng trả lời. Ở đây kiểm lại: mã phải có thật, quyền hiệu lực (start_ui_guide,
       taoTheoLoai đều kiểm), tạo chỉ mở form. BE chưa có khoá → trả null để sb-ai.js dùng luồng cũ. */
    function dsCoQuyen() {
        return taiQuyen(DS.map(function (x) { return x.quyen && String(x.quyen.ma || "").toLowerCase(); }).filter(Boolean))
            .then(function () { return locTheoQuyen(DS.filter(function (x) { return !x.an; })); });
    }
    // ≤ 3 dòng, thoát HTML; KHÔNG BỊA: dòng nêu tên trong «…» / "…" mà không có trên màn, trong tài liệu gửi kèm hay tên chỉ dẫn → bỏ dòng
    function dongTraLoi(txt, nguon) {
        var co = boDau((d.body.innerText || "") + " " + (nguon || "") + " " + DS.map(function (x) { return x.tieuDe + " " + (x.tomTat || []).join(" ") + " " + x.buoc.map(function (b) { return b.tieuDe || ""; }).join(" "); }).join(" "));
        var ds = String(txt || "").split(/\r?\n/).map(function (x) { return x.replace(/^\s*([-•*]|\d+[.)])\s*/, "").trim(); }).filter(Boolean)
            .filter(function (x) { var ten = x.match(/[«"“]([^»"”]{2,40})[»"”]/g) || []; return ten.every(function (t) { return co.indexOf(boDau(t.slice(1, -1)).trim()) >= 0; }); })
            .slice(0, 3);
        return ds.length ? "<ul class='sbai-3dong'>" + ds.map(function (x) { return "<li>" + esc(x) + "</li>"; }).join("") + "</ul>" : "";
    }
    var AI_TAT = false;   // BE báo CHUA_BAT → không hỏi lại trong phiên trang
    function hoiAI(q, ghiTin, taiLieu) {
        if (AI_TAT) return Promise.resolve(null);
        return Promise.all([napTaiLieu(), dsCoQuyen()]).then(function (kq) {
            var ds = kq[1];
            var goi = {
                CauHoi: String(q || "").slice(0, 500), Trang: location.pathname,
                ChiDan: ds.slice(0, 40).map(function (x) { return { ma: x.ma, tieu_de: x.tieuDe, mo_ta: x.moTa || (x.tomTat || []).join("; "), trang: x.trang.join(", ") }; }),
                ThaoTac: THAO_TAC.map(function (x) { return { ma: x.ma, ten: x.ten }; }),
                TaiLieu: (taiLieu || []).slice(0, 3).map(function (x) { return { TieuDe: x.TieuDe, Doan: x.Doan }; })
            };
            return fetch("/Home/TroLyHoi", { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(goi) })
                .then(function (r) { return r.ok ? r.json() : null; });
        }).then(function (r) {
            if (!r) return null;
            if (!r.IsSuccess) {
                if (/CHUA_BAT/.test(r.Message || "")) { AI_TAT = true; return null; }   // chưa bật khoá ở BE → luồng cũ
                return null;   // lỗi tạm (bận, mạng…) → luồng cũ trả lời theo tài liệu, không làm người dùng kẹt
            }
            var dl = r.Data || {}, ts = {}; try { ts = JSON.parse(dl.ThamSo || "{}") || {}; } catch (e) { }
            var tl = dongTraLoi(dl.TraLoi, (taiLieu || []).map(function (x) { return (x.TieuDe || "") + " " + (x.Doan || ""); }).join(" "));
            if (dl.CongCu === "start_ui_guide") {
                var cd = layCd(String(ts.ma || ""));
                if (!cd) { ghiTin("Mình chưa có chỉ dẫn trên màn cho việc này — bạn mở <b>Tài liệu hướng dẫn</b> (F1) nhé."); return true; }   // mã bịa → không chạy, không tin cả lời kèm
                return kiemQuyen(cd.quyen).then(function (k) {
                    if (k.duoc === false) { ghiTin(tuChoiHtml({ cd: cd, canQuyen: k.ten, maQuyen: k.ma })); return true; }
                    ghiTin((tl ? "<b>" + esc(cd.tieuDe) + "</b>" + tl : traLoiHtml(cd)) + "<div class='sbai-links'><a href='javascript:void(0)' data-sbcd='" + esc(cd.ma) + "'><i class='fas fa-hand-pointer'></i> Chỉ lại trên màn</a></div>");
                    return { chay: cd.ma };
                });
            }
            if (dl.CongCu === "mo_form_tao") {
                var tt = null; for (var i = 0; i < THAO_TAC.length; i++) if (THAO_TAC[i].ma === ts.loai) tt = THAO_TAC[i];
                if (!tt) { ghiTin("Mình chỉ tạo hộ được: " + THAO_TAC.map(function (x) { return x.ten; }).join(", ") + "."); return true; }
                return taoTheoLoai(tt, String(ts.tieu_de || "").slice(0, 200), ghiTin);
            }
            if (dl.CongCu === "tim") {
                var tk = String(ts.tu_khoa || "").trim().slice(0, 100);
                if (tk && w.SBKhung && w.SBKhung.moLenh) { ghiTin("Mình mở <b>bảng tìm Ctrl+K</b> với «" + esc(tk) + "» — chỉ hiện mục bạn có quyền xem."); setTimeout(function () { w.SBKhung.moLenh(tk); }, 250); return "dong"; }
            }
            if (!tl) return null;
            ghiTin(tl); return true;
        }).catch(function () { return null; });
    }

    /* ---------- 14/12/2026: tự mời người chưa xem (chủ dự án «làm thêm hướng dẫn tự động cho người dùng mới») ----------
       Chỉ dẫn có `tuChay: true` → lần đầu tài khoản mở màn đó: thẻ mời nhỏ (không tự che màn) «Xem hướng dẫn» / «Để sau» / ✕.
       Đã xem = bấm Xem (dù xem hết hay tắt giữa chừng), bấm ✕, hoặc «Để sau» 3 lần. Ghi theo tài khoản trên trình duyệt
       (localStorage sbChiDanDaXem:<tài khoản>:<mã>); «Để sau» chỉ ẩn trong phiên làm việc. Có popup / chỉ dẫn đang chạy → chờ, không chen. */
    var DA_XEM = "sbChiDanDaXem:", DE_SAU = "sbChiDanDeSau:";
    function nguoiDung() { return String(d.documentElement.getAttribute("data-sb-user") || "").toLowerCase(); }
    function khoaXem(ma) { return DA_XEM + nguoiDung() + ":" + ma; }
    function daXem(ma) { try { return !!localStorage.getItem(khoaXem(ma)); } catch (e) { return true; } }
    function ghiDaXem(ma) { try { localStorage.setItem(khoaXem(ma), String(Date.now())); } catch (e) { } }
    function coPopupMo() {
        return Array.prototype.some.call(d.querySelectorAll(".k-window, .modal.show, .sbcl-hop, .sbcd-hop"), function (e) { return e.offsetParent !== null || w.getComputedStyle(e).position === "fixed" && e.getBoundingClientRect().height > 0; });
    }
    var daMoi = false;
    function moiTuChay(lan) {
        if (daMoi || dang || !nguoiDung()) return;
        lan = lan || 0;
        dsTrang().then(function (ds) {
            var cd = ds.filter(function (x) { return x.tuChay && !daXem(x.ma); })[0];
            if (!cd) return;
            try { if (sessionStorage.getItem(DE_SAU + cd.ma)) return; } catch (e) { }
            if (dang || coPopupMo() || d.querySelector(".sbcd-moi")) { if (lan < 6) setTimeout(function () { moiTuChay(lan + 1); }, 5000); return; }
            daMoi = true;
            var t = el("div", "sbcd-tb sbcd-moi",
                "<i class='fas " + esc(cd.icon || "fa-hand-pointer") + "' aria-hidden='true'></i>" +
                "<span><b>" + anToan(cd.moiTieuDe || cd.tieuDe) + "</b><br><small>" + anToan(cd.moiChu || cd.moTa || "") + "</small></span>" +
                "<button type='button' class='btn btn-primary' data-moi='xem'><i class='fas fa-play' aria-hidden='true'></i> Xem hướng dẫn</button>" +
                "<button type='button' class='btn btn-light border' data-moi='sau'>Để sau</button>" +
                "<button type='button' class='sbcd-x' data-moi='tat' title='Không hiện lại (vẫn mở được ở nút «Hướng dẫn màn này»)' aria-label='Không hiện lại'>&times;</button>");
            t.setAttribute("role", "dialog"); t.setAttribute("aria-label", "Mời xem hướng dẫn");
            d.body.appendChild(t);
            /* 17/12/2026 (chủ dự án «Sửa luôn»): thẻ mời hiện trước, popup / ngăn chi tiết mở SAU (vd «Xem chi tiết» Xử lý nhanh QLCV) → thẻ (z-index rất cao)
               đè chân ngăn. Khi có cửa sổ / ngăn đang mở thì tạm ẩn thẻ, đóng xong hiện lại; nhẹ: 0,6 s / lần, chỉ khi thẻ còn. */
            var anTam = setInterval(function () {
                if (!t.isConnected) { clearInterval(anTam); return; }
                var mo = !dang && (coPopupMo() || Array.prototype.some.call(d.querySelectorAll("[aria-modal='true']"), function (e) { return e !== t && !t.contains(e) && e.getBoundingClientRect().height > 0; }));
                t.style.visibility = mo ? "hidden" : "";
            }, 600);
            var dong = function () { clearInterval(anTam); t.remove(); d.removeEventListener("keydown", phim, true); };
            var phim = function (e) { if (e.key === "Escape" && t.isConnected && !dang && t.style.visibility !== "hidden") { e.preventDefault(); e.stopPropagation(); deSau(); } };
            var deSau = function () {
                dong();
                try {
                    sessionStorage.setItem(DE_SAU + cd.ma, "1");
                    var k = DE_SAU + nguoiDung() + ":" + cd.ma, n = (+localStorage.getItem(k) || 0) + 1;
                    localStorage.setItem(k, String(n)); if (n >= 3) ghiDaXem(cd.ma);
                } catch (e) { }
            };
            d.addEventListener("keydown", phim, true);
            t.addEventListener("click", function (e) {
                var b = e.target.closest("[data-moi]"); if (!b) return;
                var l = b.getAttribute("data-moi");
                if (l === "xem") { dong(); ghiDaXem(cd.ma); start_ui_guide(cd.ma); }
                else if (l === "sau") deSau();
                else { dong(); ghiDaXem(cd.ma); thongBao("Đã ẩn lời mời. Xem lại bất cứ lúc nào ở nút <b>Hướng dẫn màn này</b> (<i class='fas fa-hand-pointer'></i>, Shift+F1)."); }
            });
        });
    }

    /* ---------- Khởi động ---------- */
    function khoiDong() {
        ganNut();
        // chỉ dẫn chuyển màn: start_ui_guide ở màn khác → tới đây chạy tiếp
        var cho = null; try { cho = JSON.parse(sessionStorage.getItem(CHO_KHOA) || "null"); sessionStorage.removeItem(CHO_KHOA); } catch (e) { }
        if (cho && Date.now() - cho.l < 60000) setTimeout(function () { start_ui_guide(cho.ma); }, 900);
        var m = /[?&]sbchidan=([\w-]+)/.exec(location.search); if (m) setTimeout(function () { start_ui_guide(m[1]); }, 900);
        if (!(cho && Date.now() - cho.l < 60000) && !m && !/[?&]sbembed=1/.test(location.search) && w.top === w.self) setTimeout(moiTuChay, 3000);   // 14/12: lời mời người chưa xem
    }
    if (d.readyState !== "loading") setTimeout(khoiDong, 0); else d.addEventListener("DOMContentLoaded", function () { setTimeout(khoiDong, 0); });

    w.SBChiDan = {
        start_ui_guide: start_ui_guide, batDau: start_ui_guide, dung: dung, dangKy: dangKy, dsTrang: dsTrang, moChon: moChon,
        timTheoCauHoi: timTheoCauHoi, tuChoiHtml: tuChoiHtml, laHoiCach: laHoiCach, traLoiHtml: traLoiHtml, laThaoTac: laThaoTac, thaoTac: thaoTac,
        kiemQuyen: kiemQuyen, hoiAI: hoiAI, dangChay: function () { return !!dang; },
        moiLai: function (ma) { try { localStorage.removeItem(khoaXem(ma)); localStorage.removeItem(DE_SAU + nguoiDung() + ":" + ma); sessionStorage.removeItem(DE_SAU + ma); } catch (e) { } daMoi = false; moiTuChay(); },
        // mô tả công cụ cho mô hình AI phía máy chủ (nếu bật LLM): gửi kèm câu hỏi để mô hình chỉ chọn mã có thật
        congCu: function () {
            return dsTrang().then(function (ds) {
                return ds.map(function (x) { return { ma: x.ma, tieu_de: x.tieuDe, mo_ta: x.moTa || "", so_buoc: x.buoc.length }; });
            });
        }
    };

    /* =====================================================================================================
       DANH SÁCH CHỈ DẪN MẶC ĐỊNH — selector lấy từ view thật (07/12/2026). Mỗi bước: chon (selector / mảng), [chu] lọc theo chữ,
       tieuDe, noiDung, [bam: true | "mo"] (bấm ô sáng để tiếp; "mo" = «Mở giúp» được bấm hộ vì chỉ mở popup/tab), [cho] ms chờ phần tử.
       quyen: chỉ dẫn chỉ hiện khi có quyền (mã quyền dùng chung). Tài liệu trong DB cùng «ma» sẽ ghi đè.
       ===================================================================================================== */
    dangKy([
        {
            ma: "lam-quen", tieuDe: "Làm quen giao diện", icon: "fa-compass", trang: ["*"], moTa: "Menu, tìm kiếm, thêm nhanh, trợ lý, thông báo",
            tuKhoa: ["lam quen", "giao dien", "bat dau", "su dung phan mem", "menu o dau", "thong bao o dau"],
            tomTat: ["Menu trái mở mọi chức năng theo quyền", "Kính lúp tìm trong trang, Ctrl+K tìm mọi thứ", "«Thêm» tạo nhanh phiếu, dự án, nhân sự"],
            buoc: [
                { chon: [".main-sidebar .sbm-ph__dau", ".main-sidebar nav", "a.sb-menu-btn[data-widget='pushmenu']", "[data-widget='pushmenu']"], tieuDe: "Menu chức năng", noiDung: "Mọi chức năng bạn <b>có quyền</b> nằm ở menu, gom theo nghiệp vụ. Trên điện thoại bấm nút ☰ để mở." },
                { chon: ["#sbTimNut", "#sbAiQuick"], tieuDe: "Tìm kiếm", noiDung: "Tìm nhanh trong màn đang mở (phím <kbd>/</kbd>). <kbd>Ctrl</kbd>+<kbd>K</kbd> tìm chức năng, dự án, nhân sự." },
                { chon: "#sbkThemNut", tieuDe: "Thêm nhanh", noiDung: "Tạo nhanh phiếu chi, tạm ứng, đơn nghỉ phép, dự án… — chỉ hiện loại bạn được thêm." },
                { chon: ["#sbkAiNut", "#sbAiAttach"], tieuDe: "Trợ lý AI", noiDung: "Hỏi «Làm sao để…» — trợ lý trả lời ngắn và <b>chỉ ngay trên màn</b> như thế này." },
                { chon: ["#sbkChuongNut", "#sbApprovalTrigger"], tieuDe: "Thông báo & việc chờ", noiDung: "Việc cần duyệt, nhắc việc, thông báo mới. Số đỏ là số việc đang chờ bạn." },
                { chon: ["#sbChiDanBtn:not(.is-noi)", "#sbHelpBtn"], tieuDe: "Hướng dẫn", noiDung: "Bấm khi cần: <b>chỉ dẫn trên màn</b> (Shift+F1) hoặc tài liệu hướng dẫn (F1)." }
            ]
        },
        {
            ma: "cv-viec-moi", tieuDe: "Tạo / giao việc mới", icon: "fa-plus-circle", trang: ["/XuLyCongViec"], url: "/XuLyCongViec/Index",
            moTa: "Nút «Việc mới» → điền tên, người làm, hạn → Lưu", quyen: { ma: "quanlycongvieccontroller", can: "Them", man: "Quản lý công việc" },
            tuKhoa: ["tao cong viec", "them cong viec", "giao viec", "viec moi", "tao viec", "them viec", "giao cong viec"],
            tomTat: ["Bấm «Việc mới» ở màn Xử lý công việc", "Điền tên việc, người thực hiện, ngày, giờ công", "Kiểm tra lại rồi bấm «Lưu»"],
            buoc: [
                { chon: "[data-x='them']", tieuDe: "Bấm «Việc mới»", noiDung: "Mở form tạo việc. Bấm vào nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: "#TenCongViec", cho: 4000, tieuDe: "Tên công việc", noiDung: "Gõ tên ngắn gọn, rõ việc cần làm. Ô có dấu * là bắt buộc." },
                { chon: ".k-window #DuAnId", tieuDe: "Dự án", noiDung: "Chọn dự án nếu việc thuộc dự án — giờ công sẽ tính vào dự án đó." },
                { chon: ".k-window #NguoiThucHienId", tieuDe: "Người thực hiện", noiDung: "Chọn người làm. Nút <b>Tôi</b> bên phải để tự nhận việc." },
                { chon: ".k-window #DuKienDenNgay", tieuDe: "Hạn hoàn thành", noiDung: "Chọn ngày, hoặc bấm nhanh <b>Hôm nay / 3 ngày / 1 tuần</b> bên dưới." },
                { chon: ".k-window #btnLuu", tieuDe: "Lưu", noiDung: "Kiểm tra lại rồi bấm <b>Lưu</b> (hoặc «Lưu và thêm» để tạo tiếp). Chỉ khi bấm Lưu việc mới được ghi." }
            ]
        },
        {
            ma: "cv-xu-ly", tieuDe: "Xử lý việc của tôi", icon: "fa-tasks", trang: ["/XuLyCongViec"], url: "/XuLyCongViec/Index",
            moTa: "Thẻ đếm, tab danh sách, lọc nhanh",
            tuKhoa: ["viec cua toi", "xu ly cong viec", "viec qua han", "loc cong viec", "cho toi duyet", "duyet cong viec", "tim viec"],
            tomTat: ["Thẻ số trên cùng: bấm để lọc ngay", "Tab: Của tôi, Chờ tôi duyệt, Tôi giao…", "Chip lọc nhanh: Quá hạn, Hôm nay, Ưu tiên"],
            buoc: [
                { chon: "[data-x='the']", tieuDe: "Đếm nhanh", noiDung: "Hôm nay / Quá hạn / Sắp hạn / Đang làm / Chờ tôi duyệt — bấm một thẻ để lọc danh sách." },
                { chon: "[data-x='tab']", tieuDe: "Danh sách việc", noiDung: "<b>Của tôi</b>: việc bạn làm. <b>Chờ tôi duyệt</b>: việc cần bạn xác nhận. <b>Tôi giao</b>: việc bạn giao." },
                { chon: ".xl2-gat", tieuDe: "Lọc nhanh", noiDung: "Thu hẹp danh sách theo hạn, trạng thái, ưu tiên." },
                { chon: "select[data-theo]", tieuDe: "Nhóm danh sách", noiDung: "Xếp nhóm theo hạn, theo dự án hoặc theo trạng thái." },
                { chon: "[data-x='them']", tieuDe: "Việc mới", noiDung: "Tạo hoặc giao việc mới ngay từ đây.", quyen: { ma: "quanlycongvieccontroller", can: "Them" } }
            ]
        },
        {
            ma: "qlcv-tim-loc", tieuDe: "Tìm & lọc công việc", icon: "fa-filter", trang: ["/QuanLyCongViec"], url: "/QuanLyCongViec/Index",
            moTa: "Khoảng ngày, nhóm việc, chip lọc, bộ lọc nâng cao",
            tuKhoa: ["loc cong viec", "tim cong viec", "tra cuu cong viec", "quan ly cong viec", "bo loc"],
            tomTat: ["Chọn tab «Công việc» trên đầu màn", "Đổi khoảng ngày, chọn nhóm việc", "Bấm chip lọc hoặc mở bộ lọc nâng cao"],
            buoc: [
                { chon: "a.nav-link[href='#noi-dung']", tieuDe: "Tab Công việc", noiDung: "Danh sách mọi việc theo quyền của bạn. Bấm để mở.", bam: "mo" },
                { chon: "#wmDateNavValue", cho: 2500, tieuDe: "Khoảng ngày", noiDung: "Bấm để chọn khoảng ngày; mũi tên hai bên lùi / tiến một kỳ." },
                { chon: "#wmDateRangeInfo ~ * button.nav-link, button.nav-link.btn-block", tieuDe: "Nhóm việc", noiDung: "Việc đến, Cá nhân, Chờ xác nhận, Theo dõi, Hoàn thành, Tra cứu — số bên cạnh là số việc." },
                { chon: ".wm-ln-o", tieuDe: "Lọc nhanh", noiDung: "Quá hạn, Hôm nay, 7 ngày tới, Tôi giao, Ưu tiên cao… bấm để bật / tắt." },
                { chon: ["button[title='Tìm kiếm và bộ lọc']"], tieuDe: "Bộ lọc nâng cao", noiDung: "Lọc theo dự án, người, trạng thái, tỉnh… và lưu bộ lọc hay dùng." }
            ]
        },
        {
            ma: "ns-tim-xem", tieuDe: "Tìm & xem hồ sơ nhân sự", icon: "fa-user", trang: ["/ThongTinNhanSu"], url: "/ThongTinNhanSu",
            moTa: "Ô tìm, lọc theo dự án, chip lọc nhanh, thêm nhân sự", quyen: { ma: "thongtinnhansucontroller", can: "Xem", man: "Thông tin nhân sự" },
            tuKhoa: ["tim nhan su", "xem ho so", "ho so nhan su", "tim nhan vien", "thong tin nhan su", "loc nhan su"],
            tomTat: ["Gõ mã, họ tên hoặc CCCD vào ô tìm", "Lọc theo dự án hoặc chip Đang làm / Đã nghỉ", "Bấm tên để xem hồ sơ"],
            buoc: [
                { chon: ["#TextSearch", "#sbTimNut", "#sbAiQuick"], tieuDe: "Tìm nhân sự", noiDung: "Gõ mã, họ tên hoặc số CCCD — danh sách lọc ngay." },
                { chon: ".hr-duan .k-widget, #FilterDuAnId", tieuDe: "Lọc theo dự án", noiDung: "Chỉ hiện người đang tham gia dự án đã chọn (kể cả thời vụ)." },
                { chon: "#hrChips", tieuDe: "Lọc nhanh", noiDung: "Đang làm / Đã nghỉ / loại nhân viên — số bên cạnh là số người." },
                { chon: "#gridNhanSu .k-grid-content tr:first-child [data-open-id], [data-open-id]", tieuDe: "Xem hồ sơ", noiDung: "Bấm mã / tên để mở hồ sơ: thông tin, hợp đồng, lương, QR chấm công." },
                { chon: ".hr-add, button[onclick='themThongTin()']", tieuDe: "Thêm nhân sự", noiDung: "Thêm hồ sơ mới — <b>SĐT và CCCD bắt buộc</b>. Chỉ hiện khi bạn có quyền Thêm.", quyen: { ma: "thongtinnhansucontroller", can: "Them" } }
            ]
        },
        {
            ma: "da-them-xem", tieuDe: "Dự án: xem danh sách & thêm mới", icon: "fa-folder-plus", trang: ["/QuanLyDuAn"], url: "/QuanLyDuAn",
            moTa: "Tab theo vòng đời dự án, thêm dự án", quyen: { ma: "quanlyduancontroller", can: "Xem", man: "Dự án" },
            tuKhoa: ["xem du an", "danh sach du an", "du an cua toi", "quan ly du an"],
            tomTat: ["Tab «Danh sách» / «Dự án của tôi» trên đầu màn", "Bấm dòng dự án để xem, có mã QR", "«Thêm dự án» để tạo mới rồi Lưu"],
            buoc: [
                { chon: "#btnProjectList", tieuDe: "Danh sách dự án", noiDung: "Mọi dự án bạn được xem. Bấm một dự án để mở chi tiết (kèm mã QR)." },
                { chon: "#pjTab a[href='#cua-toi']", tieuDe: "Dự án của tôi", noiDung: "Chỉ các dự án bạn được phân công." },
                { chon: "#pjTab a[href='#theo-han']", tieuDe: "Theo hạn", noiDung: "Dự án trễ hạn / sắp tới hạn / còn hạn." },
                { chon: "#pjTab .pj-nhom", tieuDe: "Nhóm chức năng", noiDung: "Kế hoạch & tiến độ, Tài chính, Hồ sơ, Bản đồ — bấm nhóm để hiện các màn con." },
                { chon: ".pj2-nut .btn-primary", chu: "Thêm dự án", tieuDe: "Thêm dự án", noiDung: "Mở form tạo dự án; điền thông tin rồi bấm <b>Lưu</b>. Chỉ hiện khi bạn có quyền Thêm.", quyen: { ma: "quanlyduancontroller", can: "Them" } }
            ]
        },
        // 07/12/2026 — màn Tạm ứng (/QuanLyTamUng, PopupDetail) và Chấm công (/ChamCongTaiHienTruong + popup ChamCongMobile, /QuanLyChamCong).
        // Nút ghi (Gửi / Lưu nháp / Chụp chấm công) KHÔNG bao giờ bấm hộ — chỉ chỉ vào để người dùng tự bấm.
        {
            ma: "tu-de-nghi", tieuDe: "Lập đề nghị tạm ứng", icon: "fa-hand-holding-usd", trang: ["/QuanLyTamUng"], url: "/QuanLyTamUng",
            moTa: "Nút «Thêm đề nghị» → dự án, lý do, số tiền, người xử lý → lưu", quyen: { ma: "quanlytamungcontroller", can: "Them", man: "Tạm ứng" },
            tuKhoa: ["tam ung", "de nghi tam ung", "lap tam ung", "tao tam ung", "xin tam ung", "ung tien", "lap de nghi tam ung"],
            tomTat: ["Bấm «Thêm đề nghị» ở màn Tạm ứng", "Chọn dự án, ghi lý do, số tiền, người xử lý", "Tự bấm nút lưu ở chân form (Gửi / Xử lý)"],
            buoc: [
                { chon: "button[onclick='themThongTin()']", tieuDe: "Bấm «Thêm đề nghị»", noiDung: "Mở form đề nghị tạm ứng. Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: ".k-window #DuAnId", cho: 4000, tieuDe: "Dự án", noiDung: "Chọn dự án được tạm ứng — khoản này sẽ tính vào chi phí dự án đó." },
                { chon: ".k-window #LyDo", tieuDe: "Lý do", noiDung: "Ghi rõ tạm ứng để làm gì (công tác, mua vật tư…)." },
                { chon: ".k-window #SoTienTamUng", tieuDe: "Số tiền", noiDung: "Gõ số tiền; dòng chữ bên dưới tự đọc thành chữ để bạn đối chiếu." },
                { chon: ".k-window #NguoiXacNhanId", tieuDe: "Người xử lý", noiDung: "Chọn người duyệt đề nghị — họ nhận thông báo khi bạn lưu." },
                { chon: ".k-window #btnLuu", tieuDe: "Lưu đề nghị", noiDung: "Kiểm tra lại rồi tự bấm nút đang sáng (<b>Gửi</b> hoặc <b>Xử lý</b>; có <b>Lưu nháp</b> thì dùng để sửa tiếp). Chỉ khi bạn bấm, đề nghị mới được ghi." }
            ]
        },
        {
            ma: "tu-theo-doi", tieuDe: "Theo dõi đề nghị tạm ứng", icon: "fa-search-dollar", trang: ["/QuanLyTamUng"], url: "/QuanLyTamUng",
            moTa: "Thẻ số theo bước duyệt, thời gian, tab trạng thái, tìm đề nghị", quyen: { ma: "quanlytamungcontroller", can: "Xem", man: "Tạm ứng" },
            tuKhoa: ["xem tam ung", "theo doi tam ung", "tim tam ung", "tam ung cho duyet", "duyet tam ung", "danh sach tam ung", "tra cuu tam ung"],
            tomTat: ["Thẻ số trên cùng: bấm để lọc theo bước duyệt", "Chọn thời gian, tab Chờ xử lý / Đã xử lý", "Gõ người hoặc nội dung vào ô tìm"],
            buoc: [
                { chon: "[data-pay-kpi='step0'], [data-pay-kpi]", tieuDe: "Đếm theo bước duyệt", noiDung: "Mỗi thẻ là số đề nghị ở một bước — bấm thẻ để lọc danh sách." },
                { chon: "#payKy", tieuDe: "Thời gian", noiDung: "Mọi lúc, tháng này, quý này… — danh sách lọc ngay." },
                { chon: "#payTabs", tieuDe: "Trạng thái", noiDung: "<b>Chờ xử lý</b>: đề nghị đang chờ duyệt / chi. <b>Đã xử lý</b>: đã xong. <b>Tất cả</b>." },
                { chon: ["#TextSearch", "#sbTimNut", "#sbAiQuick"], tieuDe: "Tìm đề nghị", noiDung: "Gõ người đề nghị, nội dung hoặc dự án — danh sách lọc ngay." },
                { chon: "button[onclick='themThongTin()']", tieuDe: "Thêm đề nghị", noiDung: "Lập đề nghị mới ngay từ đây.", quyen: { ma: "quanlytamungcontroller", can: "Them" } }
            ]
        },
        {
            ma: "cc-hien-truong", tieuDe: "Chấm công vào / ra ca bằng camera", icon: "fa-camera", trang: ["/ChamCongTaiHienTruong"], url: "/ChamCongTaiHienTruong",
            moTa: "Nút «Chấm công» → Vào ca / Ra ca → nơi làm việc → chờ GPS → Chụp", quyen: { ma: "chamcongtaihientruongcontroller", can: "Xem", man: "Chấm công tại hiện trường" },
            tuKhoa: ["cham cong", "vao ca", "ra ca", "cham cong vao", "cham cong ra", "cham cong hien truong", "cham cong camera", "cham cong bang anh", "tu cham cong"],
            tomTat: ["Bấm «Chấm công» ở màn Chấm công tại hiện trường", "Chọn Vào ca / Ra ca và nơi làm việc", "Chờ GPS xanh rồi tự bấm nút chụp"],
            buoc: [
                { chon: ".tk-rp-loc", tieuDe: "Lịch sử chấm công", noiDung: "Chọn ca, khoảng ngày rồi bấm xem để kiểm lại các lần đã chấm." },
                { chon: "#ccmTopAction", tieuDe: "Bấm «Chấm công»", noiDung: "Mở khung chấm công bằng camera + vị trí. Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: ".ccm-seg", cho: 4000, tieuDe: "Vào ca / Ra ca", noiDung: "Chọn <b>Vào ca</b> lúc bắt đầu, <b>Ra ca</b> lúc kết thúc." },
                { chon: ".ccm-noi-seg", tieuDe: "Nơi làm việc", noiDung: "Tại công ty hay tại dự án — chọn dự án thì chọn thêm tên dự án bên dưới." },
                { chon: "#ccmGps", tieuDe: "Vị trí GPS", noiDung: "Chờ vị trí sẵn sàng. Trình duyệt hỏi quyền vị trí / camera thì bấm <b>Cho phép</b>." },
                { chon: "#ccmBtn", choTat: true, tieuDe: "Chụp để chấm công", noiDung: "Nút mở khi đã có vị trí. Nhìn thẳng camera rồi <b>tự bấm</b> — giờ, ảnh và vị trí được ghi khi bạn bấm." }
            ]
        },
        {
            ma: "cc-quan-ly", tieuDe: "Quản lý chấm công: lọc, thiếu vào / ra, bản đồ", icon: "fa-user-clock", trang: ["/QuanLyChamCong"], url: "/QuanLyChamCong",
            moTa: "Thẻ thiếu vào / ra, kỳ, đơn vị, tìm, bản đồ điểm danh, phân tích", quyen: { ma: "quanlychamcongcontroller", can: "Xem", man: "Quản lý chấm công" },
            tuKhoa: ["quan ly cham cong", "xem cham cong", "thieu cham cong", "quen cham cong", "di tre", "ve som", "ban do cham cong", "loc cham cong", "kiem tra cham cong"],
            tomTat: ["Thẻ số trên cùng: thiếu vào / ra — bấm để lọc", "Chọn kỳ, đơn vị, gõ tên nhân viên", "Nút bản đồ / phân tích / thống kê bên phải"],
            buoc: [
                { chon: ".cc-kpi", tieuDe: "Tình trạng chấm công", noiDung: "Tổng lượt, thiếu giờ vào, thiếu giờ ra, thiếu cả hai… — bấm thẻ để lọc danh sách." },
                { chon: "#ccPresets", tieuDe: "Kỳ", noiDung: "Hôm nay, tuần, tháng… — danh sách và thẻ số đổi theo." },
                { chon: ".cc-o-dv", tieuDe: "Đơn vị / phòng ban", noiDung: "Chỉ xem nhân viên của đơn vị đã chọn." },
                { chon: ["#ccQuick #TextSearch", "#sbTimNut", "#sbAiQuick"], tieuDe: "Tìm nhân viên", noiDung: "Gõ mã hoặc tên nhân viên — danh sách lọc ngay." },
                { chon: "button[data-target='#ccMap']", tieuDe: "Bản đồ điểm danh", noiDung: "Xem nơi chấm vào / ra và lộ trình trong ngày." },
                { chon: "#ccNutThongKe", tieuDe: "Thống kê", noiDung: "Đi trễ / về sớm / không điểm danh, xếp hạng theo người." },
                { chon: ".cc-cong button[onclick='themThongTin()']", tieuDe: "Thêm chấm công", noiDung: "Bổ sung lượt chấm cho người quên chấm (phím N).", quyen: { ma: "quanlychamcongcontroller", can: "Them" } }
            ]
        },
        // 07/12/2026 — Sổ lương (/Luong/SoLuong, sb-soluong.js; quyền = payrollcontroller vì dữ liệu qua /Luong/* — mã phân hệ luongcontroller KHÔNG có trong SYS_MENU) và Chi phí dự án (/ChiPhiDuAn/IndexNew, sb-cp-ban.js).
        // Trình duyệt / Duyệt / Lưu / Lưu liên kết chỉ tô sáng — người dùng tự bấm.
        {
            ma: "luong-xem", tieuDe: "Sổ lương: xem bảng lương tháng", icon: "fa-file-invoice-dollar", trang: ["/Luong/SoLuong"], url: "/Luong/SoLuong",
            moTa: "Chọn tháng, đơn vị, sheet, lọc người, in / xuất Excel", quyen: { ma: "payrollcontroller", can: "Xem", man: "Sổ lương (Lương hàng tháng)" },
            tuKhoa: ["so luong", "bang luong", "xem luong", "bang luong thang", "xuat bang luong", "in bang luong", "xem bang luong", "luong thang"],
            tomTat: ["Chọn tháng, năm và đơn vị ở Sổ lương", "Bấm tab sheet: lương chính thức, CTV…", "Lọc tên rồi In hoặc Xuất Excel"],
            buoc: [
                { chon: "#slThang", tieuDe: "Tháng", noiDung: "Chọn tháng (và năm bên cạnh) — mọi sheet nạp lại theo tháng đó." },
                { chon: "#slDonVi", tieuDe: "Đơn vị", noiDung: "Chỉ xem nhân sự của đơn vị đã chọn." },
                { chon: "#slTabs", tieuDe: "Các sheet", noiDung: "Mỗi tab là một sheet của sổ lương (lương chính thức, CTV, BHXH, chuyển khoản…) — bấm để chuyển." },
                { chon: ["#slLoc", "#sbTimNut"], tieuDe: "Lọc dòng", noiDung: "Gõ tên, mã nhân sự hoặc phòng — sheet lọc ngay." },
                { chon: ["#slChiTra .sl-ctnhan", "#slChiTra .sl-nut"], choTat: true, tieuDe: "Tình trạng tháng", noiDung: "Dự kiến / chờ duyệt / đã duyệt / đã chi của bảng lương tháng này." },
                { chon: "#slXuat", tieuDe: "Xuất Excel", noiDung: "Xuất tất cả sheet của tháng ra một tệp theo mẫu công ty. Nút in ngay bên cạnh." }
            ]
        },
        {
            ma: "luong-sua-trinh", tieuDe: "Sổ lương: sửa ô, kiểm tra, trình duyệt", icon: "fa-user-check", trang: ["/Luong/SoLuong"], url: "/Luong/SoLuong",
            moTa: "Nhấp đúp ô để sửa (có lịch sử, phục hồi), kiểm tra, trình duyệt", quyen: { ma: "payrollcontroller", can: "CapNhat", man: "Sổ lương (Lương hàng tháng)" },
            tuKhoa: ["sua luong", "sua bang luong", "trinh duyet luong", "duyet luong", "trinh luong", "phuc hoi luong", "kiem tra luong", "chot luong", "sua o luong"],
            tomTat: ["Nhấp đúp ô trong sheet để sửa, ghi lý do", "Nút ✎ xem ô đã sửa, phục hồi theo lần", "Bấm «Trình duyệt» khi đã rà soát xong"],
            buoc: [
                { chon: "#slThang", tieuDe: "Chọn tháng", noiDung: "Tháng đã chi trả bị khoá: số không đổi, chỉ đánh dấu được." },
                { chon: "#slThan", tieuDe: "Sửa tại ô", noiDung: "<b>Nhấp đúp</b> vào ô để sửa và ghi lý do. Ô khác nguyên tắc tô đỏ; ô sửa tay bị số liên kết đè sẽ được cảnh báo." },
                { chon: "#slSua", tieuDe: "Ô đã sửa", noiDung: "Danh sách ô đã sửa (ai, khi nào, lý do) — phục hồi về số gốc theo từng lần." },
                { chon: ["#slKiemBT", "#slKiemTra"], tieuDe: "Kiểm tra", noiDung: "Máy chủ so số bất thường / liên kết công thức trước khi trình." },
                { chon: ["#slChiTra [data-ld='TRINH']", "#slChiTra .sl-ctnhan", "#slChiTra .sl-nut"], choTat: true, tieuDe: "Trình duyệt", noiDung: "Rà soát xong thì tự bấm <b>Trình duyệt</b> ở đây — người duyệt nhận nhắc việc + thư. Bị trả lại thì sửa rồi trình lại." }
            ]
        },
        {
            ma: "cp-xem", tieuDe: "Chi phí dự án: xem kế hoạch ↔ thực tế", icon: "fa-chart-pie", trang: ["/ChiPhiDuAn/IndexNew"], url: "/ChiPhiDuAn/IndexNew",
            moTa: "Bộ số chung, kỳ, tìm dự án, chi tiết từng dự án, xuất Excel", quyen: { ma: "chiphiduancontroller", can: "Xem", man: "Chi phí dự án" },
            tuKhoa: ["chi phi du an", "xem chi phi", "chi phi thuc te", "vuot ke hoach", "theo doi chi phi", "so sanh chi phi", "ngan sach du an"],
            tomTat: ["Chọn kỳ tháng / quý / năm ở màn Chi phí dự án", "Tìm dự án, bấm để xem chi tiết bên phải", "Màu đỏ: vượt kế hoạch hoặc chi khi chưa có kế hoạch"],
            buoc: [
                { chon: ".cpb-ky", tieuDe: "Kỳ", noiDung: "Tháng / quý / năm — mọi số trên màn tính theo kỳ này." },
                { chon: ".cpb-so", tieuDe: "Bộ số chung", noiDung: "Tổng kế hoạch, đã chi, dự kiến và số dự án vượt / sắp vượt của mọi dự án bạn được xem." },
                { chon: [".cpb-tim", "#sbTimNut"], tieuDe: "Tìm dự án", noiDung: "Gõ tên hoặc mã dự án để lọc danh sách." },
                { chon: ".cpb-ds .cpb-d", tieuDe: "Mở một dự án", noiDung: "Bấm một dự án để xem chi tiết. Nhãn màu: vượt, sắp vượt, trong kế hoạch, chưa có kế hoạch.", bam: "mo" },
                { chon: ".cpb-ct-so", cho: 3000, tieuDe: "Số của dự án", noiDung: "Kế hoạch, đã chi, dự kiến, còn lại của dự án đang chọn; bên dưới là theo khoản, theo nguồn chi, theo tháng." },
                { chon: ".cpb-xuat", tieuDe: "Xuất Excel", noiDung: "Xuất danh sách dự án đang lọc ra Excel." }
            ]
        },
        {
            ma: "cp-ke-hoach", tieuDe: "Lập / sửa kế hoạch chi phí, ghi nhận chi", icon: "fa-file-invoice-dollar", trang: ["/ChiPhiDuAn/IndexNew"], url: "/ChiPhiDuAn/IndexNew",
            moTa: "Chọn dự án → Lập / Sửa kế hoạch, Ghi nhận chi ngay trong cột phải", quyen: { ma: "chiphiduancontroller", can: "Xem", man: "Chi phí dự án" },
            tuKhoa: ["lap ke hoach chi phi", "ke hoach chi phi", "sua ke hoach", "du tru chi phi", "ghi nhan chi phi", "ghi nhan chi", "nhap chi phi", "lap du tru"],
            tomTat: ["Chọn dự án ở màn Chi phí dự án", "«Lập kế hoạch» / «Sửa kế hoạch» ở cột phải", "«Ghi nhận chi» theo dòng kế hoạch rồi Lưu"],
            buoc: [
                { chon: ".cpb-ds .cpb-d", tieuDe: "Chọn dự án", noiDung: "Bấm dự án cần lập / sửa kế hoạch.", bam: "mo" },
                { chon: ".cpb-ct [data-lenh='lap']", cho: 3000, tieuDe: "Lập kế hoạch", noiDung: "Dự án chưa có kế hoạch: mở form dự trù ngay trong cột phải (chép dự án tương tự, từ chấm công…).", quyen: { ma: "kehoachchiphicontroller", can: "Them" } },
                { chon: ".cpb-ct [data-lenh='sua']", tieuDe: "Sửa kế hoạch", noiDung: "Sửa dự trù ngay trong cột phải; tự bấm <b>Lưu</b>, Esc để huỷ.", quyen: { ma: "kehoachchiphicontroller", can: "CapNhat" } },
                { chon: ".cpb-ct [data-lenh='ghi']", tieuDe: "Ghi nhận chi", noiDung: "Ghi chi phí thực tế theo từng dòng kế hoạch — số vượt kế hoạch được cảnh báo.", quyen: { ma: "ghinhanchiphithucteduancontroller", can: "Them" } },
                { chon: ".cpb-ct [data-lenh='xem']", tieuDe: "Xem kế hoạch", noiDung: "Xem kế hoạch đầy đủ, xuất Excel và lịch sử thay đổi." }
            ]
        },
        // 07/12/2026 — Phân công dự án (/PhanCongDuAn, ngăn nhúng dưới dòng pcMoHang: pc/dd/cc/ld) và Nhân sự (/ThongTinNhanSu: popup Thêm, các tab).
        // Lưu phân công / điểm danh / hồ sơ chỉ tô sáng — người dùng tự bấm.
        {
            ma: "pc-phan-cong", tieuDe: "Phân công người lao động vào dự án", icon: "fa-user-plus", trang: ["/PhanCongDuAn"], url: "/PhanCongDuAn",
            moTa: "Tìm dự án → «Phân công» mở ngay dưới dòng → tick người → Lưu", quyen: { ma: "phancongduancontroller", can: "Xem", man: "Phân công dự án" },
            tuKhoa: ["phan cong", "phan cong du an", "phan cong nhan su", "them nguoi vao du an", "bot nguoi", "giao nguoi", "phan cong nguoi lao dong", "nhan luc du an"],
            tomTat: ["Tìm dự án ở màn Phân công dự án", "Bấm «Phân công» trên dòng dự án", "Tick thêm / bớt người rồi tự bấm «Lưu»"],
            buoc: [
                { chon: ".pc-kpi", tieuDe: "Nhân lực hôm nay", noiDung: "Dự án đang chạy, người đang làm, đã chấm hôm nay, chờ duyệt — thẻ có viền bấm được để xem danh sách." },
                { chon: ["#pcLocNhanh", "#sbTimNut"], tieuDe: "Lọc / tìm dự án", noiDung: "Chỉ hiện dự án bạn được phân công hoặc quản lý chấm công. Gõ mã, tên dự án ở ô Tìm." },
                { chon: ".pcnl-nut .sbqr-nho", tieuDe: "Mã QR dự án", noiDung: "Người lao động quét mã này để tự chấm công. Bấm để phóng to / in." },
                { chon: ".pcnl-nut [data-pcnl-l='pc']", tieuDe: "Bấm «Phân công»", noiDung: "Mở bảng phân công ngay dưới dòng dự án. Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: "#gridData tr.pch-tr", cho: 4000, tieuDe: "Thêm / bớt người", noiDung: "Tick người cần đưa vào hoặc bỏ khỏi dự án; người quản lý chấm công chọn ngay bên dưới (khi có quyền). Esc / ✕ để đóng." },
                { chon: "#gridData tr.pch-tr button", chu: "Lưu", choTat: true, tieuDe: "Lưu phân công", noiDung: "Nút sáng lên khi có thay đổi. Kiểm tra lại rồi tự bấm <b>Lưu</b> — chỉ khi bấm, phân công mới được ghi.", quyen: { ma: "phancongduancontroller", can: "CapNhat" } },
                { chon: "#pcTab [data-pc-tab='phan-cong']", tieuDe: "Phân công nhanh nhiều dự án", noiDung: "Bảng hai khung dự án | nhân sự — phân công nhiều người, nhiều dự án một lần.", quyen: { ma: "phancongduancontroller", can: "CapNhat" } }
            ]
        },
        {
            ma: "pc-diem-danh", tieuDe: "Điểm danh, người lao động, sửa công theo dự án", icon: "fa-clipboard-check", trang: ["/PhanCongDuAn"], url: "/PhanCongDuAn",
            moTa: "«Điểm danh» cả tổ, «Người LĐ» duyệt đăng ký, «Sửa công» ngay trên dòng dự án", quyen: { ma: "phancongduancontroller", can: "Xem", man: "Phân công dự án" },
            tuKhoa: ["diem danh", "diem danh ca to", "duyet dang ky", "nguoi lao dong", "sua cong", "sua gio cong", "duyet nguoi lao dong", "ai da cham cong", "cham cong ca to"],
            tomTat: ["«Điểm danh» trên dòng dự án: tick người có mặt", "«Người LĐ»: duyệt đăng ký, nhắn tin, thẻ QR", "«Sửa công»: sửa giờ / khối lượng đã chấm"],
            buoc: [
                { chon: "[data-pcnl-mo='cham'], [data-pcnl-mo='duyet']", tieuDe: "Đã chấm / chờ duyệt", noiDung: "Bấm thẻ để xem ai đã chấm công hôm nay, ai đăng ký đang chờ bạn duyệt." },
                { chon: ".pcnl-nut [data-pcnl-l='dd']", tieuDe: "Bấm «Điểm danh»", noiDung: "Mở điểm danh cả tổ ngay dưới dòng. Không thấy nút: bạn không quản lý chấm công dự án này. Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: "#gridData tr.pch-tr", cho: 4000, tieuDe: "Điểm danh cả tổ", noiDung: "Tick người có mặt, giờ vào / ra rồi tự bấm lưu. Tab <b>Duyệt</b> để duyệt lượt người lao động tự chấm." },
                { chon: ".pcnl-nut [data-pcnl-l='ld']", tieuDe: "Người lao động", noiDung: "Duyệt / trả lại đăng ký (số đỏ = chờ xử lý), nhắn tin, thẻ QR riêng từng người." },
                { chon: ".pcnl-nut [data-pcnl-l='cc']", tieuDe: "Sửa công", noiDung: "Sửa giờ / khối lượng đã chấm tại chỗ. Tháng đã chi: phải ghi lý do, số đã chi giữ nguyên, có lịch sử." }
            ]
        },
        {
            ma: "ns-them", tieuDe: "Thêm hồ sơ nhân sự", icon: "fa-user-plus", trang: ["/ThongTinNhanSu"], url: "/ThongTinNhanSu",
            moTa: "Nút «Thêm» → họ tên, CCCD (quét QR), SĐT, phòng ban, loại nhân viên → Lưu", quyen: { ma: "thongtinnhansucontroller", can: "Them", man: "Thông tin nhân sự" },
            tuKhoa: ["them nhan su", "them ho so", "tao ho so nhan su", "them nhan vien", "tao nhan vien", "nhap nhan su moi", "them nguoi moi", "quet cccd"],
            tomTat: ["Bấm «Thêm» ở màn Thông tin nhân sự", "Họ tên, CCCD (bấm Quét CCCD), SĐT là bắt buộc", "Chọn phòng ban, loại nhân viên rồi tự bấm «Lưu»"],
            buoc: [
                { chon: ".hr-add, button[onclick='themThongTin()']", tieuDe: "Bấm «Thêm»", noiDung: "Mở form hồ sơ mới (phím tắt Ctrl + N). Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: ".k-window #HoTen", cho: 5000, tieuDe: "Họ tên", noiDung: "Gõ đầy đủ họ và tên." },
                { chon: ".k-window #CCCD", tieuDe: "Số CCCD", noiDung: "Bắt buộc, 12 số — trùng người đã có sẽ bị chặn. Nút <b>Quét CCCD</b> bên trên tự điền từ mã QR trên thẻ." },
                { chon: [".k-window #SoDienThoai", ".k-window #section-contact .ttns-muc__dau"], tieuDe: "Số điện thoại", noiDung: "Bắt buộc — dùng cho Zalo, nhắc việc và chấm công. Ô nằm ở mục <b>Liên hệ</b>: mục đang thu gọn thì bấm tiêu đề mục để mở." },
                { chon: ".k-window #PhongBanId", tieuDe: "Phòng ban", noiDung: "Chọn phòng ban làm việc." },
                { chon: ".k-window #LoaiNhanVienId", tieuDe: "Loại nhân viên", noiDung: "Chính thức, thử việc (lương 85%), cộng tác viên, thời vụ… — quyết định cách tính lương." },
                { chon: [".k-window #ttnsTimO", ".k-window .ttns-tim"], tieuDe: "Tìm ô", noiDung: "Form nhiều ô: gõ tên ô (vd «ngân hàng») để nhảy tới. Điện thoại: bấm 🔍 rồi gõ." },
                { chon: ".k-window #btnLuu", tieuDe: "Lưu hồ sơ", noiDung: "Kiểm tra lại rồi tự bấm <b>Lưu</b>. Chỉ khi bấm, hồ sơ mới được ghi." }
            ]
        },
        {
            ma: "ns-cac-tab", tieuDe: "Nhân sự: quản lý nhanh, theo dự án, sắp hết hạn", icon: "fa-users-cog", trang: ["/ThongTinNhanSu"], url: "/ThongTinNhanSu",
            moTa: "Các tab: Quản lý nhanh, Phòng ban, Dự án, Biến động, Sắp hết hạn; cây đơn vị", quyen: { ma: "thongtinnhansucontroller", can: "Xem", man: "Thông tin nhân sự" },
            tuKhoa: ["quan ly nhanh nhan su", "sua nhanh nhan su", "nhan su theo du an", "nhan su theo phong ban", "bien dong nhan su", "het han hop dong", "sap het han", "co cau nhan su"],
            tomTat: ["Tab «Quản lý nhanh»: sửa nhiều người tại chỗ", "Tab Phòng ban / Dự án / Biến động để xem theo nhóm", "Tab «Sắp hết hạn»: hợp đồng, giấy tờ sắp hết"],
            buoc: [
                { chon: "[data-view='nhanh']", tieuDe: "Quản lý nhanh", noiDung: "Sửa thông tin nhiều người ngay trên bảng, có lịch sử và phục hồi.", quyen: { ma: "thongtinnhansucontroller", can: "CapNhat" } },
                { chon: "[data-view='phongban']", tieuDe: "Theo phòng ban", noiDung: "Nhân sự xếp theo đơn vị / phòng ban." },
                { chon: "[data-view='duan']", tieuDe: "Theo dự án", noiDung: "Ai đang làm dự án nào, kể cả thời vụ." },
                { chon: "[data-view='biendong']", tieuDe: "Biến động", noiDung: "Vào làm, nghỉ việc, chuyển nhóm theo tháng." },
                { chon: "[data-view='duesoon']", tieuDe: "Sắp hết hạn", noiDung: "Hợp đồng, thử việc, giấy tờ sắp hết hạn cần xử lý." },
                { chon: ["#hrTreeMo button", ".hr-rail__main"], tieuDe: "Cây đơn vị", noiDung: "Mở cây đơn vị / phòng ban, nhóm trả lương để lọc danh sách." }
            ]
        },
        // 07/12/2026 tối — màn Quản lý công việc (/QuanLyCongViec: tab Công việc #gridData, form PopupDetail, thanh hàng loạt #wmLoat) và Dự án
        // (/QuanLyDuAn: dòng .dsa-ten, cửa sổ Xem dự án nhiều tab, form PopupAddNew). Máy tính: dòng lưới (k-i-expand, tên đậm, nút Báo cáo);
        // điện thoại: thẻ .wmc-* — mảng bộ chọn thử lần lượt. Không bấm hộ Lưu / Hoàn thành / Xoá.
        // 14/12/2026 — «Làm quen Quản lý việc mới» (QLCV P0–P2): TỰ MỜI người chưa xem (tuChay). Bộ chọn lấy từ trang thật PROD 14/12.
        // Bước nào không có trên màn (theo quyền / thiết bị) tự bỏ. Không bấm hộ nút ghi (Chép, Nộp tuần, Dọn việc…), chỉ «Mở giúp» tab.
        {
            ma: "qlcv-bat-dau", tuChay: true, tieuDe: "Làm quen Quản lý việc mới", icon: "fa-rocket", trang: ["/QuanLyCongViec"], url: "/QuanLyCongViec/Index",
            moiTieuDe: "Quản lý việc có cách làm mới",
            moiChu: "Xem hướng dẫn khoảng 1 phút: còn bao nhiêu việc, ghi giờ một chạm, chép hôm qua, nộp tuần, tạo việc nhanh.",
            moTa: "Dải «Việc của tôi còn», ghi giờ một chạm, Chép hôm qua, Nộp / duyệt tuần, Xử lý nhanh, Kiểu xem, tạo việc nhanh, phím tắt",
            quyen: { ma: "quanlycongvieccontroller", can: "Xem", man: "Quản lý công việc" },
            tuKhoa: ["lam quen quan ly viec", "huong dan qlcv", "ghi gio mot cham", "chep hom qua", "nop tuan", "duyet tuan", "con bao nhieu viec", "tom tat tuan", "viec thuong ky", "bang tai viec", "don viec ton", "kieu xem", "gantt"],
            tomTat: ["Dải «Việc của tôi còn»: bấm số để mở danh sách, ghi giờ một chạm", "«Chép hôm qua» và «Nộp tuần» — khai giờ cả tuần nhanh", "Xử lý nhanh phím 1–5, ＋ (Ctrl+N) tạo việc, «?» xem phím tắt"],
            buoc: [
                { chon: "#sbConLaiDai", cho: 4000, tieuDe: "Việc của tôi còn", noiDung: "Luôn ở đầu màn: số việc <b>đang mở</b>, <b>quá hạn</b>, <b>đến hạn tuần này</b>, việc lâu không động. Số đỏ là việc cần lo trước." },
                { chon: ["#sbConLaiDai [data-loai='quahan']", "#sbConLaiDai [data-loai='mo']"], tieuDe: "Bấm số để mở danh sách", noiDung: "Mỗi ô số mở danh sách việc đó. Trên từng dòng: <b>ghi giờ một chạm</b> (0,5 / 1 / 2 / 4 / 8 giờ), bấm giờ, mở việc để hoàn thành / dời hạn." },
                { chon: "#sbConLaiDai [data-loai='giotreo']", tieuDe: "Giờ chưa vào KPI", noiDung: "Giờ bạn đã khai ở việc <b>chưa hoàn thành</b>. Hoàn thành việc thì giờ mới tính vào giờ công / KPI — bấm để xem việc nào." },
                { chon: "#sbConLaiDai .sbcl-dai__gio", tieuDe: "Giờ đã khai tuần này", noiDung: "Tổng giờ bạn đã ghi từ thứ Hai. Khai trong ngày giúp số liệu đúng và không bị nhắc thiếu giờ." },
                { chon: "#sbConLaiDai button[title^='Chép các dòng giờ']", tieuDe: "Chép hôm qua", noiDung: "Làm việc giống hôm trước? Bấm để chép các dòng giờ của ngày làm gần nhất sang hôm nay, sửa lại nếu cần rồi lưu." },
                { chon: "#sbConLaiDai button[title^='Nộp giờ công cả tuần']", tieuDe: "Nộp tuần", noiDung: "Cuối tuần bấm <b>Nộp tuần</b> một lần thay vì trình từng dòng. Người quản lý duyệt cả tuần của bạn một lần." },
                { chon: "#sbConLaiDai button[title^='Duyệt giờ công theo tuần']", tieuDe: "Duyệt tuần (người quản lý)", noiDung: "Nếu bạn duyệt giờ cho người khác: mỗi người × tuần duyệt một lần, trả lại kèm lý do khi cần." },
                { chon: "#sbConLaiDai button[title^='Tóm tắt tuần']", tieuDe: "Tóm tắt tuần", noiDung: "Phần mềm tự viết tóm tắt từ các dòng giờ + việc có nguy cơ trễ hạn — sửa rồi gửi người quản lý." },
                { chon: "#sbConLaiDai a[href$='/LapLai']", tieuDe: "Việc thường kỳ", noiDung: "Việc lặp lại hằng tuần / tháng (họp, báo cáo…) khai một lần, phần mềm tự sinh việc mỗi kỳ." },
                { chon: "#sbConLaiDai button[title^='Bảng tải việc']", tieuDe: "Bảng tải việc", noiDung: "Xem ai trong nhóm quá tải, ai còn rảnh trước khi giao việc." },
                { chon: "a.nav-link[href='#nhanh']", tieuDe: "Xử lý nhanh", noiDung: "Việc cần làm ngay, xử lý không cần mở cửa sổ. Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: ".qxn-ds", cho: 4000, tieuDe: "Các nhóm việc", noiDung: "<b>Hôm nay · Việc của tôi · Tôi giao · Chờ tôi xác nhận · Quá hạn</b> — bấm hoặc phím <kbd>1</kbd>–<kbd>5</kbd>. Số bên cạnh là số việc." },
                { chon: "a.qxn-ten", tieuDe: "Xem và xử lý việc", noiDung: "Bấm tên việc để xem chi tiết, cập nhật tiến độ, hoàn thành." },
                { chon: "a.nav-link[href='#noi-dung']", tieuDe: "Công việc", noiDung: "Toàn bộ việc theo quyền của bạn, lọc và xử lý hàng loạt. Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: ".qlcv-kieuxem", cho: 3000, tieuDe: "Kiểu xem", noiDung: "Đổi cách xem: <b>Danh sách · Kanban · Gantt · Lịch</b>. Phần mềm nhớ kiểu xem lần trước." },
                { chon: "a.nav-link[href='#duyet-ht']", tieuDe: "Chờ tôi duyệt", noiDung: "Việc hoàn thành và giờ công đang chờ bạn xác nhận — số đỏ là số việc chờ." },
                { chon: "#sbWorkQuickAddButton", tieuDe: "Tạo việc nhanh", noiDung: "Nút ＋ (phím <kbd>Ctrl</kbd>+<kbd>N</kbd>): chỉ cần <b>Tên · Dự án · Người · Hạn</b> là tạo được; «Form đầy đủ» khi cần thêm chi tiết." },
                { chon: "button[title='Phím tắt (?)']", tieuDe: "Phím tắt", noiDung: "Bấm hoặc gõ <kbd>?</kbd> để xem mọi phím tắt của màn." },
                { chon: ["#sbChiDanBtn", "#sbHelpBtn"], tieuDe: "Xem lại khi cần", noiDung: "Hướng dẫn này và các hướng dẫn khác luôn ở nút <b>Hướng dẫn màn này</b> (Shift+F1). Chúc bạn làm việc hiệu quả!" }
            ]
        },
        {
            ma: "qlcv-giao-viec", tieuDe: "Giao việc ở Quản lý công việc", icon: "fa-user-check", trang: ["/QuanLyCongViec"], url: "/QuanLyCongViec/Index",
            moTa: "Nút «Thêm công việc» → tên, dự án, người thực hiện, người kiểm tra, hạn, giờ công → Lưu", quyen: { ma: "quanlycongvieccontroller", can: "Them", man: "Quản lý công việc" },
            tuKhoa: ["giao viec", "giao cong viec", "them cong viec", "tao cong viec", "viec moi", "nguoi kiem tra", "nguoi duyet", "gio cong du kien", "giao viec cho nhan vien"],
            tomTat: ["Bấm nút «＋» (Thêm công việc, Ctrl + N)", "Điền tên, dự án, người thực hiện, người kiểm tra, hạn", "Kiểm tra lại rồi tự bấm «Lưu»"],
            buoc: [
                { chon: "#sbWorkQuickAddButton", tieuDe: "Bấm «Thêm công việc»", noiDung: "Nút ＋ góc dưới (phím Ctrl + N). Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: ".k-window #TenCongViec", cho: 5000, tieuDe: "Tên công việc", noiDung: "Gõ ngắn gọn, rõ việc cần làm." },
                { chon: ".k-window #DuAnId", tieuDe: "Dự án", noiDung: "Chọn dự án — giờ công và chi phí tính vào dự án đó." },
                { chon: ".k-window #NguoiThucHienId", tieuDe: "Người thực hiện", noiDung: "Người làm việc này. Nút <b>Tôi</b> để tự nhận." },
                { chon: ".k-window #NguoiKiemTraId", tieuDe: "Người kiểm tra", noiDung: "Người xác nhận hoàn thành và duyệt giờ công." },
                { chon: ".k-window #DuKienDenNgay", tieuDe: "Hạn hoàn thành", noiDung: "Chọn ngày, hoặc bấm nhanh <b>Hôm nay / 3 ngày / 1 tuần / 2 tuần</b>." },
                { chon: ".k-window #GioCongDuKien", tieuDe: "Giờ công dự kiến", noiDung: "Bấm nhanh 0,5 / 1 / 2 / 4 / 8 giờ — dùng để tính giờ công và cảnh báo thiếu giờ." },
                { chon: ".k-window #btnLuu", tieuDe: "Lưu", noiDung: "Kiểm tra lại rồi tự bấm <b>Lưu</b> (hoặc «Lưu và thêm» để giao tiếp việc khác). Chỉ khi bấm, việc mới được ghi." }
            ]
        },
        {
            ma: "qlcv-xu-ly-dong", tieuDe: "Xem, báo cáo, xử lý việc ngay trên danh sách", icon: "fa-clipboard-list", trang: ["/QuanLyCongViec"], url: "/QuanLyCongViec/Index",
            moTa: "Bấm tên để xem nhanh, «Xử lý» trên dòng, «Báo cáo» kết quả, tick nhiều việc để xử lý hàng loạt",
            quyen: { ma: "quanlycongvieccontroller", can: "Xem", man: "Quản lý công việc" },
            tuKhoa: ["bao cao cong viec", "bao cao ket qua", "cap nhat tien do", "xu ly cong viec", "xem chi tiet cong viec", "hoan thanh cong viec", "xu ly hang loat", "doi han", "chuyen xu ly", "giao lai"],
            tomTat: ["Bấm tên việc để xem nhanh (phím V)", "«Báo cáo» để cập nhật kết quả, tiến độ", "Máy tính: tick nhiều việc → thanh hàng loạt Hoàn thành, Giao cho, Dời hạn…"],
            buoc: [
                { chon: "a.nav-link[href='#noi-dung']", tieuDe: "Tab Công việc", noiDung: "Danh sách việc theo quyền của bạn. Bấm để mở.", bam: "mo" },
                { chon: ["#gridData tr.k-master-row .wmc-ten", "#gridData tr.k-master-row a.font-weight-bold"], cho: 5000, tieuDe: "Xem nhanh", noiDung: "Bấm tên việc để xem tóm tắt, tệp, bình luận ngay trên màn (phím V / Space)." },
                { chon: ["#gridData tr.k-master-row .wmc-mo", "#gridData tr.k-master-row a.k-i-expand"], tieuDe: "Xử lý trên dòng", noiDung: "Mở khung xử lý ngay dưới dòng: nhận việc, chuyển, xác nhận… không cần mở cửa sổ." },
                { chon: ["#gridData tr.k-master-row .wmc-main", "#gridData tr.k-master-row .btn-primary"], tieuDe: "Báo cáo kết quả", noiDung: "Cập nhật tiến độ, giờ công, tệp kết quả — tự bấm <b>Lưu</b> trong form." },
                { chon: "#gridData tr.k-master-row .k-checkbox", tieuDe: "Chọn nhiều việc", noiDung: "(Máy tính) Tick các việc cần xử lý cùng lúc — thanh <b>hàng loạt</b> hiện ra: Hoàn thành, Đổi ưu tiên, Giao cho, Chuyển xử lý, Dời hạn, Sao chép." }
            ]
        },
        {
            ma: "qlcv-cac-tab", tieuDe: "Các tab Quản lý công việc", icon: "fa-columns", trang: ["/QuanLyCongViec"], url: "/QuanLyCongViec/Index",
            moTa: "Dự án của tôi, Xử lý nhanh, Kanban, Lịch, Chờ tôi duyệt, Chấm công, Điểm của tôi",
            quyen: { ma: "quanlycongvieccontroller", can: "Xem", man: "Quản lý công việc" },
            tuKhoa: ["kanban", "lich cong viec", "cho toi duyet", "duyet gio cong", "xu ly nhanh", "diem cua toi", "viec cho duyet"],
            tomTat: ["«Xử lý nhanh»: việc cần làm ngay", "«Kanban» / «Lịch»: xem việc theo cột trạng thái, theo ngày", "«Chờ tôi duyệt»: việc, giờ công cần bạn xác nhận"],
            buoc: [
                { chon: "a.nav-link[href='#duan-cuatoi']", tieuDe: "Dự án của tôi", noiDung: "Dự án bạn tham gia / quản lý chấm công: người lao động, sản lượng, chi phí." },
                { chon: "a.nav-link[href='#nhanh']", tieuDe: "Xử lý nhanh", noiDung: "Việc cần làm ngay — xử lý từng việc bằng phím, không mở cửa sổ." },
                { chon: "a.nav-link[href='#chamcong']", tieuDe: "Chấm công", noiDung: "Chấm công theo việc và dự án của bạn." },
                { chon: "a.nav-link[href='#kanban']", tieuDe: "Kanban", noiDung: "Việc theo cột trạng thái, kéo thả để chuyển bước." },
                { chon: "a.nav-link[href='#lich']", tieuDe: "Lịch", noiDung: "Việc theo ngày / tuần / tháng." },
                { chon: "a.nav-link[href='#duyet-ht']", tieuDe: "Chờ tôi duyệt", noiDung: "Việc hoàn thành và giờ công đang chờ bạn xác nhận." },
                { chon: "a.nav-link[href='#diem-cua-toi']", tieuDe: "Điểm của tôi", noiDung: "Điểm tháng, sao đánh giá, điểm tích luỹ." }
            ]
        },
        {
            ma: "da-them", tieuDe: "Thêm dự án mới", icon: "fa-folder-plus", trang: ["/QuanLyDuAn"], url: "/QuanLyDuAn",
            moTa: "«Thêm dự án» → tên, mã (tự sinh), trạng thái, Bên A, tỉnh, thời gian → Lưu dự án", quyen: { ma: "quanlyduancontroller", can: "Them", man: "Dự án" },
            tuKhoa: ["them du an", "tao du an", "lap du an", "du an moi", "nhap du an", "ma du an"],
            tomTat: ["Bấm «Thêm dự án» ở màn Dự án", "Điền tên, trạng thái, Bên A (CĐT), tỉnh — mã tự sinh", "Kiểm tra rồi tự bấm «Lưu dự án»"],
            buoc: [
                { chon: [".pj2-nut .btn-primary", "button[onclick='themThongTin()']"], chu: "Thêm dự án", tieuDe: "Bấm «Thêm dự án»", noiDung: "Mở form dự án mới. Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: ".k-window #TenDuAn", cho: 5000, tieuDe: "Tên dự án", noiDung: "Tên đầy đủ của dự án." },
                { chon: [".k-window #qaGenCode", ".k-window #MaDuAn"], tieuDe: "Mã dự án", noiDung: "Bấm ⟳ để sinh mã tự động, hoặc gõ mã riêng — mã dùng cho QR chấm công." },
                { chon: ".k-window #TrangThaiDuAnId", tieuDe: "Trạng thái", noiDung: "Bắt buộc. Tự xác định theo các mốc ngày; người quản lý chọn khi xác nhận Hoàn thành, Tạm dừng hoặc Đã huỷ." },
                { chon: ".k-window #ChuDauTuId", tieuDe: "Bên A (CĐT)", noiDung: "Bắt buộc — chọn khách hàng dùng chung; chưa có thì thêm ngay trong ô." },
                { chon: ".k-window #TinhThanhId", tieuDe: "Tỉnh / Thành", noiDung: "Bắt buộc — dùng để lọc công việc, dự án theo tỉnh." },
                { chon: ".k-window #ThoiGianKetThuc", tieuDe: "Thời gian thực hiện", noiDung: "Ngày bắt đầu – kết thúc: dùng cho cảnh báo quá hạn, sắp hết hạn." },
                { chon: ".k-window #qaTabPlan", tieuDe: "Các bước còn lại", noiDung: "Kế hoạch & tiến độ, Nhân sự & chi phí, Công việc, Tệp — điền sau cũng được." },
                { chon: ".k-window #btnLuu", tieuDe: "Lưu dự án", noiDung: "Kiểm tra lại rồi tự bấm <b>Lưu dự án</b>. Chỉ khi bấm, dự án mới được ghi." }
            ]
        },
        {
            ma: "da-xem", tieuDe: "Xem dự án: kế hoạch, công việc, chi phí, hồ sơ, báo cáo", icon: "fa-folder-open", trang: ["/QuanLyDuAn"], url: "/QuanLyDuAn",
            moTa: "Lọc trạng thái / chip nhanh, mã QR, bấm tên dự án → các tab Kế hoạch, Công việc, Chi phí, Nhân sự, Hồ sơ, Báo cáo",
            quyen: { ma: "quanlyduancontroller", can: "Xem", man: "Dự án" },
            tuKhoa: ["xem chi tiet du an", "chi tiet du an", "tien do du an", "chi phi du an", "ho so du an", "bao cao du an", "du an qua han", "du an cham tien do", "vuot chi phi", "sua du an", "cap nhat du an", "qr du an"],
            tomTat: ["Lọc: Đang thực hiện / Quá hạn, chip Chậm tiến độ, Vượt chi phí", "Bấm tên dự án → tab Kế hoạch, Công việc, Chi phí, Hồ sơ, Báo cáo", "«Cập nhật» trong cửa sổ để sửa (khi có quyền)"],
            buoc: [
                { chon: ".dsa-tt", tieuDe: "Trạng thái", noiDung: "Tất cả / Đang thực hiện / Quá hạn / Hoàn thành — số bên cạnh là số dự án." },
                { chon: ".dsa-ln__o", tieuDe: "Lọc nhanh", noiDung: "Sắp hết hạn, Chậm tiến độ, Vượt chi phí, Tôi chủ trì… bấm để bật / tắt." },
                { chon: ".dsa-ten .sbqr-nho, .sbqr-nho", tieuDe: "Mã QR dự án", noiDung: "Người lao động quét để chấm công. Bấm để phóng to / in." },
                { chon: [".dsa-ten button", ".dsa-tde"], tieuDe: "Mở dự án", noiDung: "Bấm tên để xem chi tiết. Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: ".k-window [data-target='#kehoachxem']", cho: 5000, tieuDe: "Kế hoạch", noiDung: "Giai đoạn, mốc, tiến độ dự án." },
                { chon: ".k-window [data-target='#congviecxem']", tieuDe: "Công việc", noiDung: "Việc của dự án, người làm, hạn, trạng thái." },
                { chon: ".k-window [data-target='#chiphi']", tieuDe: "Chi phí", noiDung: "Kế hoạch ↔ thực chi, cảnh báo vượt." },
                { chon: ".k-window [data-target='#hosoduan']", tieuDe: "Hồ sơ", noiDung: "Hồ sơ, tài liệu theo dõi của dự án." },
                { chon: ".k-window [data-target='#baocaoxem']", tieuDe: "Báo cáo & Thống kê", noiDung: "Báo cáo ngày / tuần / đột xuất, kiến nghị, khối lượng thi công." },
                { chon: ".k-window [data-sua]", tieuDe: "Cập nhật", noiDung: "Sửa thông tin dự án — tự bấm Lưu trong form.", quyen: { ma: "quanlyduancontroller", can: "CapNhat" } }
            ]
        },
        {
            ma: "them-nhanh-phieu", tieuDe: "Tạo phiếu / đơn bằng Thêm nhanh", icon: "fa-bolt", trang: ["*"], moTa: "Phiếu chi, tạm ứng, nghỉ phép… từ mọi màn",
            tuKhoa: ["tao phieu chi", "xin nghi phep", "don nghi phep", "tao phieu thu", "de nghi thanh toan", "de xuat mua hang", "them nhanh"],
            tomTat: ["Bấm «Thêm» trên thanh đầu trang", "Chọn loại phiếu / đơn cần tạo", "Điền form rồi bấm «Lưu»"],
            buoc: [
                { chon: "#sbkThemNut", tieuDe: "Bấm «Thêm»", noiDung: "Mở danh sách tạo nhanh. Bấm nút đang sáng (hoặc «Mở giúp»).", bam: "mo" },
                { chon: ".sbk-hop", cho: 1500, tieuDe: "Chọn loại cần tạo", noiDung: "Chỉ có loại bạn được thêm. Bấm một mục: phần mềm mở đúng màn và mở sẵn form Thêm." }
            ]
        }
    ]);
})(window, document);
