/* =========================================================
   06/12/2026 — XEM TỆP OFFICE NGAY TRÊN TRÌNH DUYỆT, GIAO DIỆN GIỐNG ỨNG DỤNG GỐC (chỉ đọc)
   - Excel (.xlsx/.xlsm): lưới ô có tiêu đề cột A B C…, số dòng, ô tên + thanh fx (công thức / giá trị), chọn vùng → Trung bình · Đếm · Tổng,
     vùng cố định (freeze panes), tab trang tính dưới đáy, thu phóng. Dữ liệu ô đọc bằng window.sbXlsx.doc (site.js).
   - Word (.docx): trang giấy đúng khổ / lề trên nền xám, tự chia trang; đoạn, kiểu chữ, danh sách, bảng (gộp ô), hình, liên kết.
   - PowerPoint (.pptx): dải thu nhỏ + trang chiếu, vị trí / chữ / hình / bảng theo layout & master, chủ đề màu; trình chiếu toàn màn hình.
   Gọi: window.sbXemOffice.mo($el, arrayBuffer, { loai: "excel"|"word"|"slide"|"pdf", ten, chiXem }) → Promise (lỗi → trình xem dùng cách cũ).
   Nạp khi cần từ sbXemTep (site.js). Giải nén: window.sbJSZip() (JSZip 3 cô lập, không đụng JSZip 2 của Kendo).
   ========================================================= */
(function (root, $) {
    "use strict";
    if (root.sbXemOffice) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return "&#" + c.charCodeAt(0) + ";"; }); };
    var TEN = function (x) { return x.localName || String(x.nodeName).split(":").pop(); };
    function con(x, t) { var o = []; if (x) for (var c = x.firstChild; c; c = c.nextSibling) if (c.nodeType === 1 && (!t || TEN(c) === t)) o.push(c); return o; }
    function mot(x, t) { if (!x) return null; for (var c = x.firstChild; c; c = c.nextSibling) if (c.nodeType === 1 && TEN(c) === t) return c; return null; }
    function moi(x, t) { var o = []; (function di(y) { if (!y) return; for (var c = y.firstChild; c; c = c.nextSibling) if (c.nodeType === 1) { if (TEN(c) === t) o.push(c); di(c); } })(x); return o; }
    function duong(x) { var a = arguments; for (var i = 1; i < a.length && x; i++) x = mot(x, a[i]); return x; }
    function A(x, k) { if (!x || !x.getAttribute) return null; var v = x.getAttribute(k); if (v == null && k.indexOf(":") > 0) v = x.getAttribute(k.split(":")[1]); return v; }
    function rid(x, k) { return A(x, "r:" + (k || "id")) || (x && x.getAttributeNS ? x.getAttributeNS("http://schemas.openxmlformats.org/officeDocument/2006/relationships", k || "id") : null); }
    function XML(s) { return new DOMParser().parseFromString(s, "application/xml").documentElement; }
    var MIME = { png: "image/png", jpg: "image/jpeg", jpeg: "image/jpeg", gif: "image/gif", bmp: "image/bmp", svg: "image/svg+xml", webp: "image/webp", tif: "image/tiff", tiff: "image/tiff", emf: "image/emf", wmf: "image/wmf" };

    // ---- gói zip: đọc xml, rels, ảnh (blob URL — thu hồi khi đóng)
    function Goi(z) { this.z = z; this.xml = {}; this.url = []; }
    Goi.prototype.chu = function (p) { var f = this.z.file(p); return f ? f.async("string") : Promise.resolve(null); };
    Goi.prototype.doc = function (p) { var g = this; if (g.xml[p] !== undefined) return Promise.resolve(g.xml[p]); return g.chu(p).then(function (s) { g.xml[p] = s ? XML(s) : null; return g.xml[p]; }); };
    Goi.prototype.rels = function (p) {
        var bo = p.split("/"), tep = bo.pop(), r = bo.concat("_rels", tep + ".rels").join("/");
        return this.doc(r).then(function (x) {
            var o = {}; con(x, "Relationship").forEach(function (q) {
                var d = A(q, "Target") || "", ngoai = A(q, "TargetMode") === "External";
                if (ngoai) { o[A(q, "Id")] = { ngoai: true, dich: d, kieu: A(q, "Type") }; return; }
                var g = d[0] === "/" ? d.slice(1) : bo.concat(d).join("/"), s = []; g.split("/").forEach(function (z) { if (z === "..") s.pop(); else if (z && z !== ".") s.push(z); });
                o[A(q, "Id")] = { dich: s.join("/"), kieu: A(q, "Type") };
            }); return o;
        });
    };
    Goi.prototype.anh = function (p) {
        var g = this, f = g.z.file(p); if (!f) return Promise.resolve(null); var d = p.split(".").pop().toLowerCase();
        if (d === "emf" || d === "wmf") return Promise.resolve(null);   // trình duyệt không vẽ được
        return f.async("blob").then(function (b) { var u = URL.createObjectURL(new Blob([b], { type: MIME[d] || "application/octet-stream" })); g.url.push(u); return u; });
    };
    Goi.prototype.don = function () { this.url.forEach(function (u) { URL.revokeObjectURL(u); }); this.url = []; };
    function moGoi(buf) { return root.sbJSZip().then(function (Z) { return Z.loadAsync(buf); }).then(function (z) { return new Goi(z); }); }

    // ---- khung chung: thanh trên, thân, thanh trạng thái + thu phóng
    function khung($el, loai, o, giua) {
        var ten = { excel: ["Excel", "file-excel"], word: ["Word", "file-word"], slide: ["PowerPoint", "file-powerpoint"], nen: ["Tệp nén", "file-archive"], pdf: ["PDF", "file-pdf"] }[loai];
        $el.addClass("sx sx--" + loai).html(
            "<div class='sx-dau'><span class='sx-app'><i class='fas fa-" + ten[1] + "' aria-hidden='true'></i>" + ten[0] + "</span><b class='sx-ten' title='" + E(o.ten) + "'>" + E(o.ten) + "</b><span class='sx-nhan'>Chỉ đọc</span><button type='button' class='sx-nut' data-sx='timmo' title='Tìm (Ctrl+F)' aria-label='Tìm'><i class='fas fa-search' aria-hidden='true'></i><span class='sx-nut-chu'>Tìm</span></button>" + (giua || "") + "</div>" +
            "<div class='sx-tim' data-sx='timkhung' role='search' hidden><i class='fas fa-search' aria-hidden='true'></i><input type='search' data-sx='timo' placeholder='Tìm trong tệp…' aria-label='Tìm trong tệp' autocomplete='off'><span class='sx-tim-so' data-sx='timso' aria-live='polite'></span>" +
            "<button type='button' data-sx='timtr' title='Kết quả trước (Shift+Enter)' aria-label='Kết quả trước'><i class='fas fa-chevron-up' aria-hidden='true'></i></button><button type='button' data-sx='timsau' title='Kết quả sau (Enter)' aria-label='Kết quả sau'><i class='fas fa-chevron-down' aria-hidden='true'></i></button>" +
            "<button type='button' data-sx='timdong' title='Đóng (Esc)' aria-label='Đóng tìm'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sx-than' data-sx='than'><p class='sx-cho'>Đang dựng tệp…</p></div>" +
            "<div class='sx-chan'><span class='sx-tt' data-sx='tt'></span><span class='sx-zoom' role='group' aria-label='Thu phóng'><button type='button' data-sx='nho' title='Thu nhỏ' aria-label='Thu nhỏ'><i class='fas fa-minus' aria-hidden='true'></i></button>" +
            "<input type='range' min='25' max='300' step='5' value='100' data-sx='keo' aria-label='Mức thu phóng'><button type='button' data-sx='to' title='Phóng to' aria-label='Phóng to'><i class='fas fa-plus' aria-hidden='true'></i></button>" +
            "<button type='button' class='sx-phantram' data-sx='vua' title='Vừa khung'>100%</button></span></div>");
        return function (k) { return $el.find("[data-sx='" + k + "']"); };
    }
    // ---- tìm chữ dùng chung: bỏ dấu tiếng Việt, không phân biệt hoa/thường; tim(q) → danh sách kết quả, den(kq, i) → đưa tới kết quả
    function boDau(s) { return String(s == null ? "" : s).replace(/[đĐ]/g, "d").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase(); }
    function boDauTung(s) { var r = ""; for (var i = 0; i < s.length; i++) { var c = boDau(s[i]); r += c.length === 1 ? c : (s[i].toLowerCase().charAt(0) || " "); } return r; }
    function ganTim($el, el, tim, den, xoa) {
        var kq = [], i = -1, hen;
        function so() { el("timso").text(el("timo").val() ? (kq.length ? (i + 1) + "/" + kq.length : "Không thấy") : ""); }
        function tim_() { var q = boDau(el("timo").val()).trim(); if (xoa) xoa(); kq = q ? tim(q) || [] : []; i = kq.length ? 0 : -1; if (i >= 0) den(kq, i); so(); }
        function buoc(d) { if (!kq.length) return tim_(); i = (i + d + kq.length) % kq.length; den(kq, i); so(); }
        function mo() { el("timkhung").prop("hidden", false); el("timo").trigger("focus").trigger("select"); }
        function dong() { el("timkhung").prop("hidden", true); el("timo").val(""); kq = []; i = -1; so(); if (xoa) xoa(); }
        $el.on("click.sx", "[data-sx='timmo']", function () { el("timkhung").prop("hidden") ? mo() : dong(); }).on("click.sx", "[data-sx='timdong']", dong)
            .on("click.sx", "[data-sx='timtr']", function () { buoc(-1); }).on("click.sx", "[data-sx='timsau']", function () { buoc(1); })
            .on("input.sx", "[data-sx='timo']", function () { clearTimeout(hen); hen = setTimeout(tim_, 200); })
            .on("keydown.sx", "[data-sx='timo']", function (e) { e.stopPropagation(); if (e.key === "Enter") { e.preventDefault(); clearTimeout(hen); if (!kq.length) tim_(); else buoc(e.shiftKey ? -1 : 1); } else if (e.key === "Escape") { e.preventDefault(); dong(); } })
            .on("keydown.sx", function (e) { if ((e.ctrlKey || e.metaKey) && /^f$/i.test(e.key)) { e.preventDefault(); e.stopPropagation(); mo(); } });
    }
    function ganZoom($el, el, lay, dat) {
        function ve(z) { z = Math.max(25, Math.min(300, Math.round(z))); el("keo").val(z); el("vua").text(z + "%"); dat(z / 100); }
        $el.on("click.sx", "[data-sx='nho']", function () { ve(lay() * 100 - 10); }).on("click.sx", "[data-sx='to']", function () { ve(lay() * 100 + 10); })
            .on("input.sx", "[data-sx='keo']", function () { ve(+this.value); });
        return ve;
    }

    /* ===================== PDF (pdf.js) =====================
       06/12/2026: trình duyệt không tự đọc PDF trong khung (Chrome Android, iPhone/iPad chỉ thấy trang đầu…) → vẽ từng trang bằng pdf.js 3.11
       (bản legacy, /lib/pdfjs — 12/12 bỏ CDN; nạp khi cần, chạy luồng nền). Trang ngoài tầm nhìn được giải phóng canvas; tìm chữ theo trang. Máy tính có
       trình đọc PDF sẵn vẫn dùng khung PDF của trình duyệt (site.js quyết định). */
    // 12/12/2026: pdfjs-dist 3.11.174 chép về /lib/pdfjs (đúng bản npm, xem README-SmartBee.md) — bỏ CDN jsdelivr. ?v= đổi khi thay bản.
    var PDFG = root.location.origin + "/lib/pdfjs/", PDFB = PDFG + "legacy/build/", PDFV = "?v=3.11.174", huaPdf;
    function napPdf() {
        if (root.pdfjsLib && root.pdfjsLib.getDocument) return Promise.resolve(root.pdfjsLib);
        if (!huaPdf) huaPdf = fetch(PDFB + "pdf.min.js" + PDFV).then(function (r) { if (!r.ok) throw new Error("Không nạp được bộ đọc PDF"); return r.text(); }).then(function (s) {
            new Function("define", "module", "exports", s)();   // UMD: che define/module (Kendo/AMD) để gắn vào window.pdfjsLib
            var L = root.pdfjsLib; if (!L || !L.getDocument) throw new Error("Không nạp được bộ đọc PDF");
            L.GlobalWorkerOptions.workerSrc = PDFB + "pdf.worker.min.js" + PDFV;   // 12/12: cùng miền → nạp thẳng (trước bọc importScripts vì CDN khác miền)
            return L;
        }).catch(function (e) { huaPdf = null; throw e; });
        return huaPdf;
    }
    // 06/12/2026: ảnh trang 1 của PDF (thẻ tệp Hồ sơ chung) → Promise<Blob JPEG> rộng ~rong px; tài liệu huỷ ngay sau khi vẽ
    function trangDau(buf, rong) {
        return napPdf().then(function (L) {
            var tl = L.getDocument({ data: new Uint8Array(buf), cMapUrl: PDFG + "cmaps/", cMapPacked: true, standardFontDataUrl: PDFG + "standard_fonts/", isEvalSupported: false });
            return tl.promise.then(function (d) {
                return d.getPage(1).then(function (p) {
                    var v0 = p.getViewport({ scale: 1 }), v = p.getViewport({ scale: Math.min(3, (rong || 360) / v0.width) }), c = document.createElement("canvas");
                    c.width = Math.max(1, Math.round(v.width)); c.height = Math.max(1, Math.round(v.height));
                    var g = c.getContext("2d"); g.fillStyle = "#fff"; g.fillRect(0, 0, c.width, c.height);
                    return p.render({ canvasContext: g, viewport: v }).promise.then(function () {
                        return new Promise(function (ok, ko) { c.toBlob(function (j) { c.width = c.height = 0; j ? ok(j) : ko(new Error("toBlob")); }, "image/jpeg", 0.85); });
                    });
                }).then(function (j) { try { d.destroy(); } catch (e) { } return j; }, function (e) { try { d.destroy(); } catch (e2) { } throw e; });
            });
        });
    }
    function pdfTuVe() { var nv = root.navigator || {}; if (nv.pdfViewerEnabled === false) return true; if (/iPad|iPhone|iPod/.test(nv.userAgent || "") || nv.platform === "MacIntel" && nv.maxTouchPoints > 1) return true; try { return root.matchMedia("(pointer: coarse)").matches && root.innerWidth < 768; } catch (e) { return false; } }   // cùng điều kiện site.js
    function pdf($el, buf, o) {
        var tl;
        return napPdf().then(function (L) {
            tl = L.getDocument({ data: new Uint8Array(buf), cMapUrl: PDFG + "cmaps/", cMapPacked: true, standardFontDataUrl: PDFG + "standard_fonts/", isEvalSupported: false });
            return tl.promise;
        }).then(function (d) { return vePdf($el, d, o).then(function () { return { don: function () { try { d.destroy(); } catch (e) { } } }; }); });
    }
    function vePdf($el, d, o) {
        var el = khung($el, "pdf", o), n = d.numPages, PX = 96 / 72, z = 1, tuChinh = false, ds = [], chu = {}, dangChu = null, quan = null, thay = {}, henV;
        var dpr = Math.min(2, root.devicePixelRatio || 1);
        el("than").html("<div class='sxw-giay sxf-giay'></div>"); var $g = el("than").children();
        function hep() { return el("than")[0].clientWidth < 576; }
        function kt(t) { t.$.css({ width: Math.round(t.w * z * PX) + "px", height: Math.round(t.h * z * PX) + "px" }); }
        function ve1(t) {
            if (t.ve === z || t.dang) return; t.dang = 1;
            d.getPage(t.k).then(function (p) {
                var v1 = p.getViewport({ scale: 1 }); if (v1.width !== t.w || v1.height !== t.h) { t.w = v1.width; t.h = v1.height; kt(t); }
                var tl = Math.min(z * PX * dpr, Math.sqrt(16e6 / (v1.width * v1.height))), vp = p.getViewport({ scale: tl }), c = t.$.children("canvas")[0], zz = z;   // trần ~16 triệu điểm ảnh / trang
                c.width = Math.floor(vp.width); c.height = Math.floor(vp.height);
                t.task = p.render({ canvasContext: c.getContext("2d"), viewport: vp });
                return t.task.promise.then(function () { t.ve = zz; t.dang = 0; if (zz !== z) ve1(t); }, function () { t.dang = 0; });
            }).catch(function () { t.dang = 0; });
        }
        function boVe(t) { if (t.task) try { t.task.cancel(); } catch (e) { } var c = t.$.children("canvas")[0]; c.width = 0; c.height = 0; t.ve = 0; t.dang = 0; }
        function kiem() { Object.keys(thay).forEach(function (k) { ve1(ds[k - 1]); }); }
        function tt() {
            var s = el("than")[0], top = s.scrollTop + 40, cur = 1;
            for (var j = 0; j < ds.length; j++) { var e = ds[j].$[0]; if (e.offsetTop + e.offsetHeight > top) { cur = j + 1; break; } }
            el("tt").text("Trang " + cur + " / " + n);
        }
        function dat(zz) { var s = el("than")[0], ty = s.scrollHeight ? s.scrollTop / s.scrollHeight : 0; z = zz; ds.forEach(function (t) { kt(t); t.ve = t.ve === z ? z : -1; }); s.scrollTop = ty * s.scrollHeight; kiem(); tt(); }
        var veZ = ganZoom($el, el, function () { return z; }, function (zz) { tuChinh = true; dat(zz); });
        function vua() { var r = el("than")[0].clientWidth - (hep() ? 20 : 48), w = (ds[0] ? ds[0].w : 595) * PX; return Math.max(25, Math.min(hep() ? 300 : 100, Math.floor(r / w * 100))); }
        function veVua() { tuChinh = false; veZ(vua()); }
        $el.on("click.sx", "[data-sx='vua']", veVua);
        // tìm chữ theo trang (đọc chữ các trang khi mở ô tìm)
        function docChu() {
            if (dangChu) return dangChu; var viec = [];
            for (var k = 1; k <= n; k++) (function (k) { viec.push(d.getPage(k).then(function (p) { return p.getTextContent(); }).then(function (tc) { chu[k] = boDau(tc.items.map(function (x) { return x.str; }).join(" ")); }).catch(function () { chu[k] = ""; })); })(k);
            return (dangChu = Promise.all(viec));
        }
        ganTim($el, el, function (q) { var r = []; for (var k = 1; k <= n; k++) if (chu[k] && chu[k].indexOf(q) >= 0) r.push(k); if (!r.length && Object.keys(chu).length < n) docChu().then(function () { el("timo").trigger("input"); }); return r; },
            function (kq, i) { var t = ds[kq[i] - 1]; el("than")[0].scrollTop = t.$[0].offsetTop - 8; ds.forEach(function (x) { x.$.removeClass("is-tim"); }); t.$.addClass("is-tim"); },
            function () { ds.forEach(function (x) { x.$.removeClass("is-tim"); }); });
        $el.on("click.sx", "[data-sx='timmo']", function () { docChu(); });
        return d.getPage(1).then(function (p1) {
            var v1 = p1.getViewport({ scale: 1 }), h = "";
            for (var k = 1; k <= n; k++) h += "<div class='sxw-trang sxf-trang' data-k='" + k + "' role='img' aria-label='Trang " + k + "'><canvas></canvas></div>";
            $g.html(h);
            $g.children().each(function (j) { ds.push({ k: j + 1, w: v1.width, h: v1.height, ve: 0, $: $(this) }); });
            z = vua() / 100; ds.forEach(kt); el("keo").val(Math.round(z * 100)); el("vua").text(Math.round(z * 100) + "%");
            if (root.IntersectionObserver) {
                quan = new IntersectionObserver(function (es) { es.forEach(function (e) { var k = +e.target.getAttribute("data-k"); if (e.isIntersecting) { thay[k] = 1; ve1(ds[k - 1]); } else { delete thay[k]; boVe(ds[k - 1]); } }); }, { root: el("than")[0], rootMargin: "600px 0px" });
                ds.forEach(function (t) { quan.observe(t.$[0]); });
            } else ds.forEach(function (t) { thay[t.k] = 1; ve1(t); });
            el("than").on("scroll", function () { clearTimeout(henV); henV = setTimeout(tt, 60); }); tt();
            var henW; $(window).on("resize.sxf", function () { clearTimeout(henW); henW = setTimeout(function () { if (!document.contains($el[0])) { $(window).off("resize.sxf"); return; } if (!tuChinh) veZ(vua()); }, 150); });
            $el.on("remove", function () { if (quan) quan.disconnect(); $(window).off("resize.sxf"); });
        });
    }

    /* ===================== EXCEL ===================== */
    function chuCot(i) { var s = ""; i++; while (i > 0) { var m = (i - 1) % 26; s = String.fromCharCode(65 + m) + s; i = Math.floor((i - 1) / 26); } return s; }
    function excel($el, buf, o) {
        if (!root.sbXlsx || !root.sbXlsx.doc) return Promise.reject(new Error("Thiếu bộ đọc Excel"));
        return moGoi(buf).then(function (g) {
            var chu = {}, anh = {}, viec = [];
            g.z.forEach(function (p, f) {
                if (f.dir) return; var d = p.split(".").pop().toLowerCase();
                if (/\.(xml|rels)$/i.test(p)) viec.push(f.async("string").then(function (s) { chu[p] = s; }));
                else if (MIME[d] && d !== "emf" && d !== "wmf") viec.push(f.async("blob").then(function (b) { var u = URL.createObjectURL(new Blob([b], { type: MIME[d] })); g.url.push(u); anh[p] = u; }));
            });
            return Promise.all(viec).then(function () {
                var ds = root.sbXlsx.doc(function (t) { return chu[t]; }, function (t) { return anh[t]; }, function (s) { return new DOMParser().parseFromString(s, "application/xml"); });
                if (!ds.length) throw new Error("Tệp không có trang tính");
                veExcel($el, ds, o, g); return g;
            });
        });
    }
    function veExcel($el, ds, o, g) {
        var el = khung($el, "excel", o, ""), si = 0, z = 1, chon = null, neo = null, SO = 500, den = 0, keo = false;
        el("than").replaceWith("<div class='sxe-fx'><input class='sxe-o' data-sx='o' readonly aria-label='Ô đang chọn' value='A1'><span class='sxe-fxchu' aria-hidden='true'><i>f</i>x</span><div class='sxe-gt' data-sx='gt' role='textbox' aria-readonly='true' aria-label='Nội dung ô'></div></div>" +
            "<div class='sx-than sxe-luoi' data-sx='than' tabindex='0' aria-label='Trang tính'></div><div class='sxe-tab' data-sx='tab' role='tablist' aria-label='Trang tính'></div>");
        function cao(t, r) { var h = t.hang[r]; return h && h.an ? 0 : Math.round((h && h.cao || t.cm || 15) * 4 / 3); }
        function o_(t, r, c) { var h = t.hang[r]; return h && h.o[c]; }
        function kieuO(t, r, c, e) {
            var g0 = t.gop[r + "," + c], k = e && e.k || { f: {}, b: {} }, s = [];
            if (k.n) s.push("background:" + k.n); if (k.f.b) s.push("font-weight:700"); if (k.f.i) s.push("font-style:italic");
            if (k.f.u || k.f.s) s.push("text-decoration:" + (k.f.u ? "underline" : "") + (k.f.s ? " line-through" : ""));
            if (k.f.sz) s.push("font-size:" + k.f.sz + "pt"); if (k.f.c) s.push("color:" + k.f.c); if (k.f.n) s.push("font-family:'" + String(k.f.n).replace(/['"<>]/g, "") + "',Calibri,Arial,sans-serif");
            var bo = k.b || {}; if (g0) { var cuoi = o_(t, g0.r, g0.c2), day = o_(t, g0.r2, g0.c); bo = { left: bo.left, top: bo.top, right: cuoi && cuoi.k.b.right || bo.right, bottom: day && day.k.b.bottom || bo.bottom }; }
            ["left", "right", "top", "bottom"].forEach(function (q) { if (bo[q]) s.push("border-" + q + ":" + bo[q]); });
            var al = k.h === "centerContinuous" ? "center" : k.h === "general" || !k.h ? (e && e.so ? "right" : "") : k.h === "fill" ? "left" : k.h; if (al) s.push("text-align:" + al);
            s.push("vertical-align:" + (k.v === "center" ? "middle" : k.v || "bottom")); if (k.t) s.push("padding-left:" + (3 + k.t * 9) + "px");
            var tr = e ? E(e.t) : "", xuong = k.w || tr.indexOf("\n") >= 0;
            if (xuong) s.push("white-space:pre-wrap"); else if (tr && !e.so && !g0 && al !== "center" && al !== "right" && !(o_(t, r, c + 1) && o_(t, r, c + 1).t !== "")) s.push("overflow:visible");
            return { s: s.join(";"), t: tr };
        }
        /* đo chữ từng ô (không xuống dòng, không gộp ô) → cột rộng tối thiểu bằng chữ + đệm, tối đa 420px; cột ẩn (0) giữ nguyên */
        var doCv = null;
        function vuaChu(t, cot, hc) {
            if (t._vua) { for (var c0 = 0; c0 < hc; c0++) if (t._vua[c0]) cot[c0] = Math.max(cot[c0], t._vua[c0]); return; }
            var g = (doCv = doCv || document.createElement("canvas")).getContext("2d"), v = t._vua = {}, toi = Math.min(t.maxR + 1, 2000);
            for (var r = 0; r < toi; r++) {
                var h = t.hang[r]; if (!h || h.an) continue;
                for (var c = 0; c <= t.maxC && c < hc; c++) {
                    var e = h.o[c]; if (!e || e.t === "" || e.t == null || cot[c] === 0 || t.gop[r + "," + c] || t.che[r + "," + c]) continue;
                    var k = e.k || { f: {} }, tx = String(e.t); if (k.w || tx.indexOf("\n") >= 0) continue;
                    var sz = (k.f && k.f.sz || 11) * 4 / 3; g.font = (k.f && k.f.b ? "700 " : "") + sz + "px Calibri, Arial, sans-serif";
                    var w = Math.min(420, Math.ceil(g.measureText(tx).width) + 12 + (k.t ? k.t * 9 : 0));
                    if (w > (v[c] || 0)) v[c] = w;
                }
            }
            for (c = 0; c < hc; c++) if (v[c]) cot[c] = Math.max(cot[c], v[c]);
        }
        function veTrang(them) {
            var t = ds[si], hc = Math.max(t.maxC + 1, 26), hr = Math.max(t.maxR + 1, 60), cot = [], rong = 0;
            for (var c = 0; c < hc; c++) { cot[c] = t.cot[c] != null ? t.cot[c] : 64; }
            vuaChu(t, cot, hc);   /* 06/12/2026: cột tự giãn vừa chữ dài nhất — không cắt chữ trong ô */
            den = them ? Math.min(hr, den + SO * 4) : Math.min(hr, SO);
            var fx = t.dong || { x: 0, y: 0 }, trai = [46], tren = [22];
            for (c = 0; c < fx.x; c++) trai.push(trai[trai.length - 1] + cot[c]);
            for (var r = 0; r < fx.y; r++) tren.push(tren[tren.length - 1] + cao(t, r));
            var h = "<div class='sxe-giay'><table class='sxe-bang" + (t.luoi ? " co-luoi" : "") + "'><colgroup><col style='width:46px'>";
            for (c = 0; c < hc; c++) { h += "<col style='width:" + cot[c] + "px'>"; rong += cot[c]; }
            h = h.replace("<table class='sxe-bang", "<table style='width:" + (46 + rong) + "px' class='sxe-bang");   /* table-layout:fixed chỉ có hiệu lực khi bảng có độ rộng cụ thể */
            h += "</colgroup><thead><tr><th class='sxe-goc' aria-label='Chọn tất cả'></th>";
            for (c = 0; c < hc; c++) h += "<th class='sxe-cot" + (c < fx.x ? " is-dinh" : "") + "' data-c='" + c + "'" + (c < fx.x ? " style='left:" + trai[c] + "px'" : "") + (cot[c] === 0 ? " hidden" : "") + ">" + chuCot(c) + "</th>";
            h += "</tr></thead><tbody>";
            for (r = 0; r < den; r++) {
                var w = t.hang[r]; if (w && w.an) continue; var dinhR = r < fx.y;
                h += "<tr style='height:" + cao(t, r) + "px'><th class='sxe-so" + (dinhR ? " is-dinh" : "") + "' data-r='" + r + "'" + (dinhR ? " style='top:" + tren[r] + "px'" : "") + ">" + (r + 1) + "</th>";
                for (c = 0; c < hc; c++) {
                    if (t.che[r + "," + c]) continue; var g0 = t.gop[r + "," + c];
                    if (cot[c] === 0 && !g0) { h += "<td class='sxe-an'></td>"; continue; }
                    var e = c <= t.maxC ? o_(t, r, c) : null, k = kieuO(t, r, c, e), dinh = (c < fx.x ? " is-dinhc" : "") + (dinhR ? " is-dinhr" : ""), st = k.s;
                    if (c < fx.x) st += ";left:" + trai[c] + "px"; if (dinhR) st += ";top:" + tren[r] + "px";
                    h += "<td data-r='" + r + "' data-c='" + c + "'" + (dinh ? " class='" + dinh.trim() + "'" : "") + (g0 ? (g0.r2 > g0.r ? " rowspan='" + (Math.min(g0.r2, den - 1) - g0.r + 1) + "'" : "") + (g0.c2 > g0.c ? " colspan='" + (Math.min(g0.c2, hc - 1) - g0.c + 1) + "'" : "") : "") + " style=\"" + st + "\">" + k.t + "</td>";
                }
                h += "</tr>";
            }
            h += "</tbody></table>";
            if (t.anh.length) h += "<div class='sxe-anh' style='left:46px;top:22px'>" + t.anh.map(function (a) { return "<img alt='' src='" + a.u + "' style='left:" + Math.round(a.l) + "px;top:" + Math.round(a.t) + "px;width:" + Math.round(a.w) + "px;height:" + Math.round(a.h) + "px'>"; }).join("") + "</div>";
            h += "</div>";
            var cuon = el("than")[0], y = them ? cuon.scrollTop : 0, x = them ? cuon.scrollLeft : 0;
            el("than").html(h); cuon.scrollTop = y; cuon.scrollLeft = x; datZoom(z, true);
            el("tab").html(ds.map(function (s, j) { return "<button type='button' role='tab' data-t='" + j + "' aria-selected='" + (j === si) + "'>" + E(s.ten) + "</button>"; }).join(""));
            if (!them) { chon = null; neo = null; chonO(0, 0); }
            else veChon();
        }
        function veChon() {
            var t = ds[si]; el("than").find(".is-chon").removeClass("is-chon"); el("than").find(".is-hl").removeClass("is-hl"); if (!chon) return;
            var r1 = Math.min(chon.r1, chon.r2), r2 = Math.max(chon.r1, chon.r2), c1 = Math.min(chon.c1, chon.c2), c2 = Math.max(chon.c1, chon.c2), dem = 0, so = 0, tong = 0;
            el("than").find("td[data-r]").each(function () { var r = +this.getAttribute("data-r"), c = +this.getAttribute("data-c"); if (r >= r1 && r <= r2 && c >= c1 && c <= c2) { this.classList.add("is-chon"); var e = o_(t, r, c); if (e && e.t !== "") { dem++; if (e.so && !isNaN(+e.v)) { so++; tong += +e.v; } } } });
            el("than").find("th[data-c]").each(function () { var c = +this.getAttribute("data-c"); if (c >= c1 && c <= c2) this.classList.add("is-hl"); });
            el("than").find("th[data-r]").each(function () { var r = +this.getAttribute("data-r"); if (r >= r1 && r <= r2) this.classList.add("is-hl"); });
            var e0 = o_(t, chon.r1, chon.c1), dc = chuCot(chon.c1) + (chon.r1 + 1);
            el("o").val(r1 === r2 && c1 === c2 ? dc : chuCot(c1) + (r1 + 1) + ":" + chuCot(c2) + (r2 + 1));
            el("gt").text(e0 ? (e0.f ? "=" + e0.f : e0.so ? e0.v : e0.t) : "");
            var fm = function (n) { return root.kendo ? kendo.toString(n, "n2").replace(/,00$/, "") : String(Math.round(n * 100) / 100); };
            el("tt").html(dem > 1 ? (so ? "Trung bình: <b>" + fm(tong / so) + "</b> · " : "") + "Đếm: <b>" + dem + "</b>" + (so ? " · Tổng: <b>" + fm(tong) + "</b>" : "") : "<span>Sẵn sàng</span> · " + E(ds[si].ten) + (ds.length > 1 ? " (" + (si + 1) + "/" + ds.length + ")" : ""));
        }
        function chep() {
            if (o.chiXem) { el("tt").html("<b>Tệp chỉ xem</b> — không cho sao chép"); return; }
            var t = ds[si], r1 = Math.min(chon.r1, chon.r2), r2 = Math.min(Math.max(chon.r1, chon.r2), t.maxR), c1 = Math.min(chon.c1, chon.c2), c2 = Math.min(Math.max(chon.c1, chon.c2), t.maxC), dong = [], n = 0;
            for (var r = r1; r <= r2; r++) { var w = t.hang[r]; if (w && w.an) continue; var o2 = []; for (var c = c1; c <= c2; c++) { if (t.cot[c] === 0) continue; var e = o_(t, r, c), v = e ? String(e.t) : ""; if (/[\t\n"]/.test(v)) v = '"' + v.replace(/"/g, '""') + '"'; o2.push(v); n++; } dong.push(o2.join("\t")); }
            var chu = dong.join("\r\n"), xong = function () { el("tt").html("Đã chép <b>" + n.toLocaleString("vi-VN") + "</b> ô — dán (Ctrl+V) vào Excel / Google Sheets"); };
            var cu = function () { var ta = document.createElement("textarea"); ta.value = chu; ta.setAttribute("readonly", ""); ta.style.cssText = "position:fixed;left:-9999px;top:0"; document.body.appendChild(ta); ta.select(); try { document.execCommand("copy"); xong(); } catch (x) { } ta.remove(); el("than").trigger("focus"); };
            if (navigator.clipboard && root.isSecureContext) navigator.clipboard.writeText(chu).then(xong, cu); else cu();
        }
        function chonO(r, c, mo) { var t = ds[si]; r = Math.max(0, r); c = Math.max(0, c); var g0 = t.gop[r + "," + c]; chon = mo && neo ? { r1: neo.r, c1: neo.c, r2: g0 ? g0.r2 : r, c2: g0 ? g0.c2 : c } : { r1: r, c1: c, r2: g0 ? g0.r2 : r, c2: g0 ? g0.c2 : c }; if (!mo) neo = { r: r, c: c }; veChon(); }
        function datZoom(v, khongVe) { z = v; el("than").find(".sxe-giay").css("zoom", z); if (!khongVe) { el("keo").val(Math.round(z * 100)); el("vua").text(Math.round(z * 100) + "%"); } }
        var veZ = ganZoom($el, el, function () { return z; }, function (v) { datZoom(v, true); });
        $el.on("click.sx", "[data-sx='vua']", function () { veZ(100); })
            .on("click.sx", "[data-t]", function () { si = +this.getAttribute("data-t"); veTrang(); })
            .on("mousedown.sx", ".sxe-luoi td[data-r]", function (e) { keo = true; chonO(+this.getAttribute("data-r"), +this.getAttribute("data-c"), e.shiftKey); el("than").trigger("focus"); e.preventDefault(); })
            .on("mouseover.sx", ".sxe-luoi td[data-r]", function () { if (!keo || !chon) return; chon.r2 = +this.getAttribute("data-r"); chon.c2 = +this.getAttribute("data-c"); veChon(); })
            .on("click.sx", ".sxe-luoi th[data-c]", function () { var c = +this.getAttribute("data-c"); chon = { r1: 0, c1: c, r2: Math.max(ds[si].maxR, 0), c2: c }; veChon(); })
            .on("click.sx", ".sxe-luoi th[data-r]", function () { var r = +this.getAttribute("data-r"); chon = { r1: r, c1: 0, r2: r, c2: Math.max(ds[si].maxC, 0) }; veChon(); })
            .on("keydown.sx", ".sxe-luoi", function (e) {
                if (!chon) return;
                if ((e.ctrlKey || e.metaKey) && /^c$/i.test(e.key)) { e.preventDefault(); e.stopPropagation(); chep(); return; } var d = { ArrowUp: [-1, 0], ArrowDown: [1, 0], ArrowLeft: [0, -1], ArrowRight: [0, 1], Enter: [1, 0], Tab: [0, e.shiftKey ? -1 : 1] }[e.key]; if (!d) return;
                e.preventDefault(); e.stopPropagation(); var t = ds[si], r = (d[0] > 0 ? Math.max(chon.r1, chon.r2) : chon.r1) + d[0], c = (d[1] > 0 ? Math.max(chon.c1, chon.c2) : chon.c1) + d[1];
                while (t.che[r + "," + c] && r > 0 && c > 0) { if (d[0]) r += d[0]; else c += d[1]; }
                chonO(r, c, e.shiftKey && e.key.indexOf("Arrow") === 0); var td = el("than").find("td[data-r='" + Math.max(0, r) + "'][data-c='" + Math.max(0, c) + "']")[0]; if (td && td.scrollIntoView) td.scrollIntoView({ block: "nearest", inline: "nearest" });
            });
        ganTim($el, el, function (q) {
            var kq = []; ds.forEach(function (t, s_) { Object.keys(t.hang).map(Number).sort(function (a, b) { return a - b; }).forEach(function (r) { var w = t.hang[r]; if (!w || !w.o) return; Object.keys(w.o).map(Number).sort(function (a, b) { return a - b; }).forEach(function (c) { var e = w.o[c]; if (e && boDau(e.t).indexOf(q) >= 0) kq.push({ s: s_, r: r, c: c }); }); }); });
            return kq;
        }, function (kq, i) {
            var k = kq[i]; if (k.s !== si) { si = k.s; veTrang(); }
            var hr = Math.max(ds[si].maxR + 1, 60); while (den <= k.r && den < hr) veTrang(true);
            chonO(k.r, k.c); var td = el("than").find("td[data-r='" + k.r + "'][data-c='" + k.c + "']")[0]; if (td && td.scrollIntoView) td.scrollIntoView({ block: "center", inline: "nearest" });
            el("tt").html("Tìm thấy ở <b>" + E(ds[si].ten) + "!" + chuCot(k.c) + (k.r + 1) + "</b>");
        });
        $(document).on("mouseup.sxe", function () { keo = false; });
        el("than").on("scroll", function () { var t = ds[si]; if (den < Math.max(t.maxR + 1, 60) && this.scrollTop + this.clientHeight > this.scrollHeight - 400) veTrang(true); });
        veTrang();
    }

    /* ===================== WORD ===================== */
    var TW = 1 / 15;   // twip → px (1440 twip = 96 px)
    function word($el, buf, o) {
        return moGoi(buf).then(function (g) {
            return Promise.all([g.doc("word/document.xml"), g.doc("word/styles.xml"), g.doc("word/numbering.xml"), g.rels("word/document.xml"), g.doc("word/theme/theme1.xml")]).then(function (k) {
                if (!k[0]) throw new Error("Không phải tệp Word hợp lệ");
                var rels = k[3], viec = [], anh = {};
                Object.keys(rels).forEach(function (id) { var q = rels[id]; if (!q.ngoai && /image/.test(q.kieu || "")) viec.push(g.anh(q.dich).then(function (u) { anh[id] = u; })); });
                return Promise.all(viec).then(function () { veWord($el, { doc: k[0], st: k[1], num: k[2], rels: rels, anh: anh, theme: k[4] }, o); return g; });
            });
        });
    }
    function bat(x) { if (!x) return undefined; var v = A(x, "w:val"); return v == null || !/^(0|false|off|none)$/i.test(v); }
    function docR(rp, d) {
        d = d || {}; if (!rp) return d; var q;
        if ((q = mot(rp, "b"))) d.b = bat(q); if ((q = mot(rp, "i"))) d.i = bat(q); if ((q = mot(rp, "strike"))) d.s = bat(q); if ((q = mot(rp, "caps"))) d.caps = bat(q); if ((q = mot(rp, "vanish"))) d.an = bat(q);
        if ((q = mot(rp, "u"))) d.u = A(q, "w:val") !== "none"; if ((q = mot(rp, "sz"))) d.sz = +A(q, "w:val") / 2;
        if ((q = mot(rp, "color")) && A(q, "w:val") && A(q, "w:val") !== "auto") d.mau = "#" + A(q, "w:val");
        if ((q = mot(rp, "highlight")) && A(q, "w:val") !== "none") d.nen = { yellow: "#ffff00", green: "#00ff00", cyan: "#00ffff", magenta: "#ff00ff", blue: "#0000ff", red: "#ff0000", darkBlue: "#000080", darkCyan: "#008080", darkGreen: "#008000", darkMagenta: "#800080", darkRed: "#800000", darkYellow: "#808000", darkGray: "#808080", lightGray: "#c0c0c0", black: "#000" }[A(q, "w:val")] || null;
        if ((q = mot(rp, "shd")) && A(q, "w:fill") && !/auto/i.test(A(q, "w:fill"))) d.nen = "#" + A(q, "w:fill");
        if ((q = mot(rp, "rFonts"))) d.font = A(q, "w:ascii") || A(q, "w:hAnsi") || A(q, "w:cs") || (A(q, "w:asciiTheme") ? (/major/.test(A(q, "w:asciiTheme")) ? "+mj" : "+mn") : d.font);
        if ((q = mot(rp, "vertAlign"))) d.va = A(q, "w:val");
        return d;
    }
    function docP(pp, d) {
        d = d || {}; if (!pp) return d; var q;
        if ((q = mot(pp, "jc"))) d.jc = A(q, "w:val");
        if ((q = mot(pp, "spacing"))) { if (A(q, "w:before") != null) d.truoc = +A(q, "w:before"); if (A(q, "w:after") != null) d.sau = +A(q, "w:after"); if (A(q, "w:line") != null) { d.dong = +A(q, "w:line"); d.kieuDong = A(q, "w:lineRule") || "auto"; } if (A(q, "w:beforeAutospacing") === "1") d.truoc = 280; if (A(q, "w:afterAutospacing") === "1") d.sau = 280; }
        if ((q = mot(pp, "ind"))) { var l = A(q, "w:left") || A(q, "w:start"); if (l != null) d.trai = +l; var r = A(q, "w:right") || A(q, "w:end"); if (r != null) d.phai = +r; if (A(q, "w:firstLine") != null) { d.dau = +A(q, "w:firstLine"); d.treo = 0; } if (A(q, "w:hanging") != null) { d.treo = +A(q, "w:hanging"); d.dau = 0; } }
        if ((q = mot(pp, "numPr"))) { var ni = mot(q, "numId"), il = mot(q, "ilvl"); if (ni) d.numId = A(ni, "w:val"); if (il) d.ilvl = +A(il, "w:val"); }
        if ((q = mot(pp, "pageBreakBefore"))) d.ngat = bat(q);
        if ((q = mot(pp, "shd")) && A(q, "w:fill") && !/auto/i.test(A(q, "w:fill"))) d.nen = "#" + A(q, "w:fill");
        if ((q = mot(pp, "pBdr"))) { var bd = mot(q, "bottom"), tp = mot(q, "top"); if (bd && A(bd, "w:val") !== "nil" && A(bd, "w:val") !== "none") d.vienDuoi = vien(bd); if (tp && A(tp, "w:val") !== "nil" && A(tp, "w:val") !== "none") d.vienTren = vien(tp); }
        return d;
    }
    function vien(b) { if (!b) return null; var v = A(b, "w:val"); if (!v || v === "nil" || v === "none") return "none"; var w = Math.max(1, Math.round((+A(b, "w:sz") || 4) / 8 * 1.33)), c = A(b, "w:color"); return w + "px " + (v === "double" ? "double" : /dash/i.test(v) ? "dashed" : /dot/i.test(v) ? "dotted" : "solid") + " " + (c && c !== "auto" ? "#" + c : "#000"); }
    function soLaMa(n) { var m = [[1000, "m"], [900, "cm"], [500, "d"], [400, "cd"], [100, "c"], [90, "xc"], [50, "l"], [40, "xl"], [10, "x"], [9, "ix"], [5, "v"], [4, "iv"], [1, "i"]], s = ""; m.forEach(function (x) { while (n >= x[0]) { s += x[1]; n -= x[0]; } }); return s; }
    function dinhSo(n, f) { switch (f) { case "lowerLetter": return String.fromCharCode(96 + ((n - 1) % 26) + 1); case "upperLetter": return String.fromCharCode(64 + ((n - 1) % 26) + 1); case "lowerRoman": return soLaMa(n); case "upperRoman": return soLaMa(n).toUpperCase(); case "decimalZero": return (n < 10 ? "0" : "") + n; case "none": return ""; default: return String(n); } }
    function veWord($el, d, o) {
        // kiểu (styles) có kế thừa basedOn
        var KIEU = {}, macP = {}, macR = { sz: 11 }, macDinhP = null, macDinhB = null;
        if (d.st) {
            var dd = mot(d.st, "docDefaults"); if (dd) { macR = docR(duong(dd, "rPrDefault", "rPr"), macR); macP = docP(duong(dd, "pPrDefault", "pPr"), macP); }
            con(d.st, "style").forEach(function (s) { var id = A(s, "w:styleId"); KIEU[id] = { loai: A(s, "w:type"), goc: A(mot(s, "basedOn"), "w:val"), ten: A(mot(s, "name"), "w:val"), p: docP(mot(s, "pPr")), r: docR(mot(s, "rPr")), tb: duong(s, "tblPr", "tblBorders"), x: s }; if (A(s, "w:default") === "1") { if (A(s, "w:type") === "paragraph") macDinhP = id; if (A(s, "w:type") === "table") macDinhB = id; } });
        }
        function kieu(id, k, seen) { var s = KIEU[id]; seen = seen || {}; if (!s || seen[id]) return {}; seen[id] = 1; return $.extend({}, s.goc ? kieu(s.goc, k, seen) : {}, s[k]); }
        // chữ chủ đề
        var fChu = { "+mn": "Calibri", "+mj": "Calibri Light" }; if (d.theme) { var fs = moi(d.theme, "fontScheme")[0]; if (fs) { var mn = duong(fs, "minorFont", "latin"), mj = duong(fs, "majorFont", "latin"); if (mn) fChu["+mn"] = A(mn, "typeface"); if (mj) fChu["+mj"] = A(mj, "typeface"); } }
        if (!macR.font) macR.font = "+mn";
        // đánh số
        var NUM = {}, ABS = {}, dem = {};
        if (d.num) { con(d.num, "abstractNum").forEach(function (a) { var l = {}; con(a, "lvl").forEach(function (v) { l[A(v, "w:ilvl")] = { f: A(mot(v, "numFmt"), "w:val") || "decimal", t: A(mot(v, "lvlText"), "w:val") || "", bd: +A(mot(v, "start"), "w:val") || 1, p: docP(mot(v, "pPr")), r: docR(mot(v, "rPr")) }; }); ABS[A(a, "w:abstractNumId")] = l; }); con(d.num, "num").forEach(function (n) { NUM[A(n, "w:numId")] = A(mot(n, "abstractNumId"), "w:val"); }); }
        function dauMuc(numId, il) {
            var lv = (ABS[NUM[numId]] || {})[il]; if (!lv || numId === "0") return null; var c = dem[numId] || (dem[numId] = []);
            c[il] = (c[il] == null ? lv.bd - 1 : c[il]) + 1; for (var j = il + 1; j < 10; j++) c[j] = null;
            if (lv.f === "bullet") { var ch = lv.t || "•", m = ch.charCodeAt(0); if (m >= 0xF000 || /Symbol|Wingdings/i.test(lv.r.font || "")) ch = m === 0xF0A7 || m === 0xA7 ? "▪" : m === 0xF06F || ch === "o" ? "◦" : "•"; return { t: ch, lv: lv }; }
            return { t: lv.t.replace(/%(\d)/g, function (x, k) { var lk = (ABS[NUM[numId]] || {})[k - 1]; return dinhSo(c[k - 1] == null ? (lk ? lk.bd : 1) : c[k - 1], lk ? lk.f : "decimal"); }), lv: lv };
        }
        function cssR(r) {
            var s = []; if (r.b) s.push("font-weight:700"); if (r.i) s.push("font-style:italic"); var dc = (r.u ? "underline " : "") + (r.s ? "line-through" : ""); if (dc) s.push("text-decoration:" + dc.trim());
            if (r.sz) s.push("font-size:" + r.sz + "pt"); if (r.mau) s.push("color:" + r.mau); if (r.nen) s.push("background:" + r.nen); if (r.caps) s.push("text-transform:uppercase");
            if (r.font) s.push("font-family:'" + String(fChu[r.font] || r.font).replace(/['"<>]/g, "") + "',Calibri,Arial,sans-serif");
            if (r.va === "superscript") s.push("vertical-align:super;font-size:smaller"); else if (r.va === "subscript") s.push("vertical-align:sub;font-size:smaller");
            return s.join(";");
        }
        function cssP(p, r) {
            var s = []; if (p.jc) s.push("text-align:" + ({ both: "justify", distribute: "justify", center: "center", right: "right", end: "right", left: "left", start: "left" }[p.jc] || "left"));
            s.push("margin:" + Math.round((p.truoc || 0) * TW) + "px 0 " + Math.round((p.sau || 0) * TW) + "px 0");
            if (p.trai || p.phai) s.push("padding-left:" + Math.round((p.trai || 0) * TW) + "px;padding-right:" + Math.round((p.phai || 0) * TW) + "px");
            if (p.dau) s.push("text-indent:" + Math.round(p.dau * TW) + "px"); if (p.treo) s.push("text-indent:" + -Math.round(p.treo * TW) + "px");
            if (p.dong) s.push(p.kieuDong === "auto" ? "line-height:" + (p.dong / 240 * 1.15).toFixed(2) : "line-height:" + Math.round(p.dong * TW) + "px");
            if (p.nen) s.push("background:" + p.nen); if (p.vienDuoi && p.vienDuoi !== "none") s.push("border-bottom:" + p.vienDuoi + ";padding-bottom:2px"); if (p.vienTren && p.vienTren !== "none") s.push("border-top:" + p.vienTren);
            s.push(cssR(r)); return s.join(";");
        }
        var nhom = [];   // khối: { h: html, ngat: bool }
        function chay(rEl, rBase, pTong) {
            var r = $.extend({}, rBase, rEl.rcs ? {} : {}), rp = mot(rEl, "rPr"); var rs = mot(rp, "rStyle"); if (rs) r = $.extend(r, kieu(A(rs, "w:val"), "r")); r = docR(rp, r); if (r.an) return "";
            var h = ""; con(rEl).forEach(function (n) {
                var t = TEN(n);
                if (t === "t") h += E(n.textContent); else if (t === "tab") h += "<span class='sxw-tab'></span>"; else if (t === "noBreakHyphen") h += "‑"; else if (t === "sym") h += "•";
                else if (t === "br") { if (A(n, "w:type") === "page") pTong.ngat = true, h += "<span class='sxw-ngat'></span>"; else h += "<br>"; }
                else if (t === "cr") h += "<br>";
                else if (t === "drawing" || t === "pict") { moi(n, "blip").concat(moi(n, "imagedata")).forEach(function (b) { var id = rid(b, "embed") || rid(b, "id"), u = d.anh[id]; var ex = moi(n, "extent")[0], w = ex ? Math.round(+A(ex, "cx") / 9525) : 0, hh = ex ? Math.round(+A(ex, "cy") / 9525) : 0; h += u ? "<img class='sxw-anh' alt='' src='" + u + "'" + (w ? " style='width:" + w + "px;height:" + hh + "px'" : "") + ">" : "<span class='sxw-thieu'>[hình]</span>"; }); }
            });
            return h ? "<span style=\"" + cssR(r) + "\">" + h + "</span>" : "";
        }
        function doan(p, trongBang) {
            var pp = mot(p, "pPr"), ps = A(mot(pp, "pStyle"), "w:val") || macDinhP, P = $.extend({}, macP, kieu(ps, "p")), R = $.extend({}, macR, kieu(ps, "r"));
            P = docP(pp, P); var mr = mot(pp, "rPr"); var Rm = docR(mr, $.extend({}, R));
            var tong = { ngat: false }, h = "", dm = P.numId ? dauMuc(P.numId, P.ilvl || 0) : null;
            if (dm) { P = $.extend({}, dm.lv.p, P.trai != null && mot(pp, "ind") ? { trai: P.trai, treo: P.treo, dau: P.dau } : {}, { jc: P.jc, truoc: P.truoc, sau: P.sau, dong: P.dong, kieuDong: P.kieuDong }); if (P.trai == null) P.trai = 720 * ((+(P.ilvl || 0)) + 1); if (!P.treo && !P.dau) P.treo = 360; }
            con(p).forEach(function (n) {
                var t = TEN(n);
                if (t === "r") h += chay(n, R, tong);
                else if (t === "hyperlink") { var q = d.rels[rid(n)], href = q && q.ngoai && /^(https?:|mailto:)/i.test(q.dich) ? q.dich : null; var inner = con(n, "r").map(function (x) { return chay(x, $.extend({}, R, { mau: "#0563c1", u: true }), tong); }).join(""); h += href ? "<a href='" + E(href) + "' target='_blank' rel='noopener noreferrer'>" + inner + "</a>" : inner; }
                else if (t === "ins" || t === "smartTag" || t === "fldSimple" || t === "customXml") con(n, "r").forEach(function (x) { h += chay(x, R, tong); });
                else if (t === "sdt") moi(n, "r").forEach(function (x) { h += chay(x, R, tong); });
            });
            if (dm) h = "<span class='sxw-dau' style=\"" + cssR($.extend({}, R, dm.lv.r)) + "\">" + E(dm.t) + "</span>" + h;
            var tenK = (KIEU[ps] || {}).ten || "", tag = /^(Heading|Title|Tiêu đề|Tieude)/i.test(tenK) ? "h" : "p";
            var ol = mot(pp, "outlineLvl"), cap = ol ? +A(ol, "w:val") + 1 : /^Title$/i.test(tenK) ? 1 : +((/^(?:Heading|Tiêu đề|Tieude)\s*(\d)/i.exec(tenK) || [])[1] || 0);
            if (cap > 0 && cap < 10 && h) tag = "h"; else cap = 0;
            var html = "<div class='sxw-p" + (tag === "h" ? " is-tieude" : "") + "'" + (cap ? " data-cap='" + cap + "'" : "") + " style=\"" + cssP(P, R) + "\">" + (h || "&#8203;") + "</div>";
            var sect = mot(pp, "sectPr");
            return { h: html, ngat: tong.ngat && !trongBang, ngatTruoc: !!P.ngat && !trongBang, sau: !!sect };
        }
        function bang(tb) {
            var tp = mot(tb, "tblPr"), ts = A(mot(tp, "tblStyle"), "w:val") || macDinhB, vb = mot(tp, "tblBorders") || (KIEU[ts] && KIEU[ts].tb) || (KIEU[ts] && KIEU[ts].goc && KIEU[KIEU[ts].goc] && KIEU[KIEU[ts].goc].tb);
            var vienM = {}; if (vb) ["top", "left", "bottom", "right", "insideH", "insideV"].forEach(function (k) { vienM[k] = vien(mot(vb, k)); });
            var cot = con(mot(tb, "tblGrid"), "gridCol").map(function (c) { return Math.round((+A(c, "w:w") || 0) * TW); });
            var jc = A(mot(tp, "jc"), "w:val"), hang = con(tb, "tr"), luoi = [], h = "<table class='sxw-bang' style='" + (jc === "center" ? "margin-left:auto;margin-right:auto;" : "") + "'><colgroup>" + cot.map(function (w) { return "<col style='width:" + w + "px'>"; }).join("") + "</colgroup><tbody>";
            var cuoiR = hang.length - 1, oTren = {};
            var o2 = hang.map(function (tr, ri) {
                var ci = 0, ds = [];
                con(tr, "tc").forEach(function (tc) { var pr = mot(tc, "tcPr"), sp = +A(mot(pr, "gridSpan"), "w:val") || 1, vm = mot(pr, "vMerge"), tiep = vm && A(vm, "w:val") !== "restart"; var o = { tc: tc, pr: pr, c: ci, sp: sp, rs: 1 }; if (tiep && oTren[ci]) { oTren[ci].rs++; } else { ds.push(o); oTren[ci] = vm ? o : null; if (!vm) delete oTren[ci]; } ci += sp; });
                return { tr: tr, ds: ds, n: ci };
            });
            o2.forEach(function (row, ri) {
                var hp = duong(row.tr, "trPr", "trHeight"); h += "<tr" + (hp ? " style='height:" + Math.round(+A(hp, "w:val") * TW) + "px'" : "") + ">";
                row.ds.forEach(function (o) {
                    var s = [], pr = o.pr, sh = mot(pr, "shd"), va = A(mot(pr, "vAlign"), "w:val"), vc = mot(pr, "tcBorders");
                    var tren = ri === 0 ? vienM.top : vienM.insideH, duoi = ri + o.rs - 1 >= cuoiR ? vienM.bottom : vienM.insideH, trai = o.c === 0 ? vienM.left : vienM.insideV, phai = o.c + o.sp >= row.n ? vienM.right : vienM.insideV;
                    if (vc) { var q; if ((q = mot(vc, "top"))) tren = vien(q); if ((q = mot(vc, "bottom"))) duoi = vien(q); if ((q = mot(vc, "left") || mot(vc, "start"))) trai = vien(q); if ((q = mot(vc, "right") || mot(vc, "end"))) phai = vien(q); }
                    [["top", tren], ["bottom", duoi], ["left", trai], ["right", phai]].forEach(function (b) { if (b[1] && b[1] !== "none") s.push("border-" + b[0] + ":" + b[1]); });
                    if (sh && A(sh, "w:fill") && !/auto/i.test(A(sh, "w:fill"))) s.push("background:#" + A(sh, "w:fill"));
                    s.push("vertical-align:" + (va === "center" ? "middle" : va === "bottom" ? "bottom" : "top"));
                    h += "<td" + (o.sp > 1 ? " colspan='" + o.sp + "'" : "") + (o.rs > 1 ? " rowspan='" + o.rs + "'" : "") + " style=\"" + s.join(";") + "\">" + khoi(o.tc, true).map(function (k) { return k.h; }).join("") + "</td>";
                });
                h += "</tr>";
            });
            return { h: h + "</tbody></table>", ngat: false };
        }
        function khoi(x, trongBang) {
            var o = []; con(x).forEach(function (n) { var t = TEN(n); if (t === "p") o.push(doan(n, trongBang)); else if (t === "tbl") o.push(bang(n)); else if (t === "sdt") o = o.concat(khoi(mot(n, "sdtContent"), trongBang)); else if (t === "customXml") o = o.concat(khoi(n, trongBang)); }); return o;
        }
        var than = mot(d.doc, "body"), ds = khoi(than, false), sp = mot(than, "sectPr"), pg = mot(sp, "pgSz"), mg = mot(sp, "pgMar");
        var W = Math.round((+A(pg, "w:w") || 11906) * TW), H = Math.round((+A(pg, "w:h") || 16838) * TW), mT = Math.round(Math.abs(+A(mg, "w:top") || 1440) * TW), mB = Math.round(Math.abs(+A(mg, "w:bottom") || 1440) * TW), mL = Math.round((+A(mg, "w:left") || 1440) * TW), mR = Math.round((+A(mg, "w:right") || 1440) * TW);
        var el = khung($el, "word", o, "<button type='button' class='sx-nut' data-sx='ml' title='Mục lục — các tiêu đề trong tài liệu' aria-label='Mục lục' aria-expanded='false' hidden><i class='fas fa-list-ul' aria-hidden='true'></i><span class='sx-nut-chu'>Mục lục</span></button>" + (o.chiXem ? "" : "<button type='button' class='sx-nut' data-sx='in' title='In tài liệu (Ctrl+P)'><i class='fas fa-print' aria-hidden='true'></i><span class='sx-nut-chu'>In</span></button>")), z = 1;
        // đo chiều cao từng khối trong một cột rộng bằng vùng chữ rồi chia trang (khối không bị cắt đôi)
        var $do = $("<div class='sxw-trang sxw-do' style='width:" + W + "px;padding:0 " + mR + "px 0 " + mL + "px'></div>").appendTo(el("than").empty());
        $do.html(ds.map(function (k) { return k.h; }).join("") + "<div class='sxw-moc'></div>");
        var kids = $do.children().toArray(), top = kids.map(function (k) { return k.offsetTop; }), vung = H - mT - mB, trang = [[]], dau = 0;
        ds.forEach(function (k, i) {
            var cao = top[i + 1] - top[i];
            if (trang[trang.length - 1].length && (k.ngatTruoc || top[i + 1] - dau > vung)) { trang.push([]); dau = top[i]; }
            trang[trang.length - 1].push(kids[i]);
            if (k.ngat || k.sau) { trang.push([]); dau = top[i + 1]; }
            if (cao > vung) dau = top[i + 1];
        });
        trang = trang.filter(function (t) { return t.length; }); if (!trang.length) trang = [[]];
        var $giay = $("<div class='sxw-giay'></div>");
        trang.forEach(function (t, i) { var $t = $("<div class='sxw-trang' style='width:" + W + "px;min-height:" + H + "px;padding:" + mT + "px " + mR + "px " + mB + "px " + mL + "px' data-trang='" + (i + 1) + "' aria-label='Trang " + (i + 1) + "'></div>"); t.forEach(function (n) { $t[0].appendChild(n); }); $giay.append($t); });
        $do.remove(); el("than").append($giay);
        var tu = ($giay.text().match(/[\p{L}\p{N}]+/gu) || []).length;
        function tt() { var cu = el("than")[0], n = 1; $giay.children().each(function (i) { if (this.offsetTop * z - cu.scrollTop < cu.clientHeight / 3) n = i + 1; }); el("tt").html("Trang <b>" + n + "</b> / " + trang.length + " · " + tu.toLocaleString("vi-VN") + " từ"); }
        function datZ(v) { z = v; $giay.css("zoom", z); tt(); }
        var veZ = ganZoom($el, el, function () { return z; }, datZ);
        /* 06/12/2026: điện thoại (khung < 576px) — «vừa» theo CỘT CHỮ (lề giấy trắng ra ngoài màn, cuộn ngang tới cột chữ) để chữ đủ to đọc được;
           máy tính — vừa cả trang như cũ */
        function hep() { return el("than").innerWidth() < 576; }
        function vua() { var r = el("than").innerWidth(); if (hep()) return Math.min(100, Math.floor((r - 4) / (W - mL - mR + 24) * 100)); return Math.min(100, Math.floor((r - 32) / (W + 2) * 100)); }
        function vaoCot() { if (!hep()) return; var c = el("than")[0], t = $giay.children()[0]; if (!t) return; c.scrollLeft += t.getBoundingClientRect().left - c.getBoundingClientRect().left + (mL - 12) * z; }
        function veVua() { veZ(vua()); vaoCot(); }
        $el.on("click.sx", "[data-sx='vua']", function () { veVua(); });
        el("than").on("scroll", tt); veVua();
        /* đổi cỡ cửa sổ (xoay máy, thu nhỏ khung) → tự vừa lại, trừ khi người xem đã tự chỉnh thu phóng */
        var tuChinh = false, henW; $el.on("click.sx input.sx", "[data-sx='nho'], [data-sx='to'], [data-sx='keo']", function () { tuChinh = true; }).on("click.sx", "[data-sx='vua']", function () { tuChinh = false; });
        $(window).on("resize.sxw", function () { clearTimeout(henW); henW = setTimeout(function () { if (!document.contains($el[0])) return $(window).off("resize.sxw"); if (!tuChinh) veVua(); }, 150); });
        /* Mục lục: liệt kê tiêu đề (theo cấp), bấm → cuộn tới; Esc / bấm ngoài / ✕ để đóng */
        var $td = $giay.find("[data-cap]").filter(function () { return $.trim($(this).text()).replace(/\u200b/g, ""); });
        if (!$td.length) {
            /* tệp không dùng kiểu Heading (định dạng trực tiếp): nhận tiêu đề theo cỡ chữ lớn hơn chữ thân bài, hoặc dòng in đậm đánh số «1.», «1.2» */
            var ung = [], dem = {};
            $giay.find(".sxw-trang > .sxw-p").each(function () {
                var t = $.trim($(this).text()).replace(/\u200b/g, ""), sp = $(this).children("span").not(".sxw-dau").toArray(); if (!t || !sp.length) return;
                var co = Math.max.apply(null, sp.map(function (x) { return parseFloat(getComputedStyle(x).fontSize) || 0; })), dam = sp.every(function (x) { return +getComputedStyle(x).fontWeight >= 600 || !$.trim(x.textContent); });
                dem[co] = (dem[co] || 0) + t.length; ung.push({ n: this, t: t, co: co, dam: dam });
            });
            var than_ = +Object.keys(dem).sort(function (a, b) { return dem[b] - dem[a]; })[0] || 0;
            var cac = ung.filter(function (u) { return u.t.length <= 140 && (u.co >= than_ * 1.2 || (u.dam && /^([IVXLC]+|\d+(\.\d+)*|[A-Z])[.)]\s/.test(u.t))); });
            var bac = cac.map(function (u) { return u.co; }).filter(function (v, i, m) { return m.indexOf(v) === i; }).sort(function (a, b) { return b - a; });
            cac.forEach(function (u) { var c = u.co >= than_ * 1.2 ? bac.indexOf(u.co) + 1 : Math.min(4, (u.t.match(/^\d+(\.\d+)*/) || ["1"])[0].split(".").length + (bac.filter(function (b) { return b >= than_ * 1.2; }).length ? 1 : 0)); u.n.setAttribute("data-cap", Math.min(c, 4)); });
            if (cac.length > 1) $td = $(cac.map(function (u) { return u.n; })); else $td = $();
        }
        if ($td.length) {
            el("ml").prop("hidden", false);
            var $ml = $("<div class='sxw-ml' data-sx='mlkhung' role='dialog' aria-label='Mục lục' hidden><div class='sxw-ml-dau'><b>Mục lục</b><span>" + $td.length + " tiêu đề</span><button type='button' data-sx='mldong' title='Đóng (Esc)' aria-label='Đóng mục lục'><i class='fas fa-times' aria-hidden='true'></i></button></div><ol class='sxw-ml-ds'>" +
                $td.map(function (i) { var c = Math.min(+this.getAttribute("data-cap"), 4), tr = $(this).closest(".sxw-trang").attr("data-trang"); return "<li><button type='button' data-ml='" + i + "' style='padding-left:" + (10 + (c - 1) * 16) + "px' class='cap-" + c + "'><span>" + E($.trim($(this).text()).replace(/\u200b/g, "")) + "</span><small>" + (tr || "") + "</small></button></li>"; }).get().join("") + "</ol></div>");
            $el.find(".sx-dau").after($ml);
            var dongMl = function () { $ml.prop("hidden", true); el("ml").attr("aria-expanded", "false"); };
            $el.on("click.sx", "[data-sx='ml']", function (e) { e.stopPropagation(); var an = $ml.prop("hidden"); $ml.prop("hidden", !an); el("ml").attr("aria-expanded", String(an)); if (an) $ml.find("button[data-ml]").first().trigger("focus"); })
                .on("click.sx", "[data-sx='mldong']", dongMl)
                .on("click.sx", "[data-ml]", function () { var n = $td[+this.getAttribute("data-ml")]; dongMl(); if (n) { el("than")[0].scrollTop = Math.max(0, ($(n).offset().top - el("than").offset().top) + el("than")[0].scrollTop - 12); n.classList.add("is-den"); setTimeout(function () { n.classList.remove("is-den"); }, 1600); } })
                .on("keydown.sx", ".sxw-ml", function (e) { if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); dongMl(); el("ml").trigger("focus"); } })
                .on("mousedown.sx", ".sx-than", function () { if (!$ml.prop("hidden")) dongMl(); });
        }
        function xoaTo() { $giay.find("mark.sx-hit").each(function () { var p = this.parentNode; while (this.firstChild) p.insertBefore(this.firstChild, this); p.removeChild(this); p.normalize(); }); }
        ganTim($el, el, function (q) {
            var kq = [], tw = document.createTreeWalker($giay[0], NodeFilter.SHOW_TEXT, null), n, nut = [];
            while ((n = tw.nextNode())) nut.push(n);
            nut.forEach(function (n) {
                var g = boDauTung(n.nodeValue), vt = [], j = 0, ra = []; while ((j = g.indexOf(q, j)) >= 0) { vt.push(j); j += q.length; }
                for (var x = vt.length - 1; x >= 0; x--) { var m = document.createElement("mark"); m.className = "sx-hit"; var giua = n.splitText(vt[x]); giua.splitText(q.length); giua.parentNode.insertBefore(m, giua); m.appendChild(giua); ra.unshift(m); }
                kq = kq.concat(ra);
            });
            return kq;
        }, function (kq, i) { $(kq).removeClass("is-cur"); var m = kq[i]; m.classList.add("is-cur"); if (m.scrollIntoView) m.scrollIntoView({ block: "center", inline: "nearest" }); }, xoaTo);
        // In: từng trang giấy đúng khổ (khổ / lề lấy từ tệp), ảnh dùng lại blob đang xem
        function inTaiLieu() {
            var $f = $("<iframe title='In' style='position:fixed;right:0;bottom:0;width:0;height:0;border:0'></iframe>").appendTo("body"), w = $f[0].contentWindow, dd = w.document;
            dd.open(); dd.write("<!doctype html><html><head><meta charset='utf-8'><title>" + E(o.ten) + "</title><style>@page{size:" + W + "px " + H + "px;margin:0}*{box-sizing:border-box}body{margin:0;-webkit-print-color-adjust:exact;print-color-adjust:exact}" +
                ".sxw-trang{position:relative;overflow:hidden;background:#fff;color:#000;font:11pt Calibri,Arial,sans-serif;line-height:1.15;overflow-wrap:break-word;break-after:page;page-break-after:always;height:" + H + "px}.sxw-trang:last-child{break-after:auto;page-break-after:auto}" +
                ".sxw-tab{display:inline-block;width:48px}.sxw-dau{display:inline-block;min-width:24px;text-indent:0}.sxw-anh{max-width:100%;height:auto;vertical-align:bottom}.sxw-bang{border-collapse:collapse;table-layout:fixed;max-width:100%;margin:4px 0}.sxw-bang td{padding:2px 6px;overflow-wrap:break-word}.sxw-p{min-height:1em}a{color:var(--primary-color, #0563c1)}</style></head><body>" +
                $giay.html().replace(/<mark class="sx-hit[^"]*">|<\/mark>/g, "").replace(/min-height:\s*\d+px/g, "") + "</body></html>"); dd.close();
            setTimeout(function () { w.focus(); w.print(); setTimeout(function () { $f.remove(); }, 60000); }, 400);
        }
        $el.on("click.sx", "[data-sx='in']", inTaiLieu).on("keydown.sx", function (e) { if ((e.ctrlKey || e.metaKey) && /^p$/i.test(e.key) && !o.chiXem) { e.preventDefault(); inTaiLieu(); } });
    }

    /* ===================== POWERPOINT ===================== */
    var EMU = 1 / 9525;
    function slide($el, buf, o) {
        return moGoi(buf).then(function (g) {
            return Promise.all([g.doc("ppt/presentation.xml"), g.rels("ppt/presentation.xml")]).then(function (k) {
                var pr = k[0], rr = k[1]; if (!pr) throw new Error("Không phải tệp PowerPoint hợp lệ");
                var sz = mot(pr, "sldSz"), W = Math.round((+A(sz, "cx") || 12192000) * EMU), H = Math.round((+A(sz, "cy") || 6858000) * EMU);
                var dsTrang = con(mot(pr, "sldIdLst"), "sldId").map(function (s) { return rr[rid(s)] && rr[rid(s)].dich; }).filter(Boolean);
                if (!dsTrang.length) throw new Error("Bản trình chiếu không đọc được trang nào");   // 06/12: tệp hỏng / không có trang → trình xem chuyển máy chủ PDF (trước đây khung trống «1 / 0»)
                var nho = {};   // bộ nhớ layout/master/theme theo đường dẫn
                function phan(p) { if (nho[p]) return nho[p]; return (nho[p] = Promise.all([g.doc(p), g.rels(p)]).then(function (x) { return { x: x[0], r: x[1], p: p }; })); }
                function anhCua(part) { var o2 = {}, v = []; Object.keys(part.r).forEach(function (id) { var q = part.r[id]; if (!q.ngoai && /image/.test(q.kieu || "")) v.push(g.anh(q.dich).then(function (u) { o2[id] = u; })); }); return Promise.all(v).then(function () { return o2; }); }
                return Promise.all(dsTrang.map(function (p) {
                    return phan(p).then(function (sl) {
                        var lp = Object.keys(sl.r).map(function (id) { return sl.r[id]; }).filter(function (q) { return /slideLayout/.test(q.kieu || ""); })[0];
                        return (lp ? phan(lp.dich) : Promise.resolve(null)).then(function (ly) {
                            var mp = ly && Object.keys(ly.r).map(function (id) { return ly.r[id]; }).filter(function (q) { return /slideMaster/.test(q.kieu || ""); })[0];
                            return (mp ? phan(mp.dich) : Promise.resolve(null)).then(function (ms) {
                                var tp = ms && Object.keys(ms.r).map(function (id) { return ms.r[id]; }).filter(function (q) { return /theme/.test(q.kieu || ""); })[0];
                                return Promise.all([tp ? g.doc(tp.dich) : null, anhCua(sl), ly ? anhCua(ly) : {}, ms ? anhCua(ms) : {}]).then(function (q) { return { sl: sl, ly: ly, ms: ms, th: q[0], a: q[1], la: q[2], ma: q[3] }; });
                            });
                        });
                    });
                })).then(function (ds) { veSlide($el, ds, W, H, o); return g; });
            });
        });
    }
    function hsl(hex) { var r = parseInt(hex.substr(0, 2), 16) / 255, g = parseInt(hex.substr(2, 2), 16) / 255, b = parseInt(hex.substr(4, 2), 16) / 255, M = Math.max(r, g, b), m = Math.min(r, g, b), h = 0, s = 0, l = (M + m) / 2; if (M !== m) { var d = M - m; s = l > .5 ? d / (2 - M - m) : d / (M + m); h = M === r ? (g - b) / d + (g < b ? 6 : 0) : M === g ? (b - r) / d + 2 : (r - g) / d + 4; h /= 6; } return [h, s, l]; }
    function hex(h, s, l) { function f(p, q, t) { if (t < 0) t += 1; if (t > 1) t -= 1; return t < 1 / 6 ? p + (q - p) * 6 * t : t < .5 ? q : t < 2 / 3 ? p + (q - p) * (2 / 3 - t) * 6 : p; } var r, g, b; if (!s) r = g = b = l; else { var q = l < .5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q; r = f(p, q, h + 1 / 3); g = f(p, q, h); b = f(p, q, h - 1 / 3); } return [r, g, b].map(function (x) { return ("0" + Math.round(Math.max(0, Math.min(1, x)) * 255).toString(16)).slice(-2); }).join(""); }
    function veSlide($el, ds, W, H, o) {
        function bangMau(th, ms) {
            var m = {}, sc = th && moi(th, "clrScheme")[0]; if (sc) con(sc).forEach(function (c) { var x = mot(c, "srgbClr"), y = mot(c, "sysClr"); m[TEN(c)] = x ? A(x, "val") : y ? A(y, "lastClr") : "000000"; });
            var map = ms && mot(ms.x, "clrMap"), ten = { bg1: "lt1", tx1: "dk1", bg2: "lt2", tx2: "dk2" }; if (map) Object.keys(ten).forEach(function (k) { if (A(map, k)) ten[k] = A(map, k); });
            Object.keys(ten).forEach(function (k) { m[k] = m[ten[k]]; }); return m;
        }
        function fontTheme(th) { var f = { mj: "Calibri Light", mn: "Calibri" }, fs = th && moi(th, "fontScheme")[0]; if (fs) { var a = duong(fs, "majorFont", "latin"), b = duong(fs, "minorFont", "latin"); if (a) f.mj = A(a, "typeface"); if (b) f.mn = A(b, "typeface"); } return f; }
        function mau(x, M) {
            if (!x) return null; var c = mot(x, "srgbClr") || mot(x, "schemeClr") || mot(x, "sysClr") || mot(x, "prstClr"); if (!c) return null; var t = TEN(c), h = t === "srgbClr" ? A(c, "val") : t === "schemeClr" ? M[A(c, "val")] || (A(c, "val") === "phClr" ? M.accent1 : null) : t === "sysClr" ? A(c, "lastClr") : ({ black: "000000", white: "ffffff", red: "ff0000", blue: "0000ff", green: "008000" }[A(c, "val")]);
            if (!h) return null; var lm = mot(c, "lumMod"), lo = mot(c, "lumOff"), sh = mot(c, "shade"), ti = mot(c, "tint"), al = mot(c, "alpha");
            if (lm || lo || sh || ti) { var q = hsl(h); if (lm) q[2] *= +A(lm, "val") / 1e5; if (lo) q[2] += +A(lo, "val") / 1e5; if (sh) q[2] *= +A(sh, "val") / 1e5; if (ti) q[2] += (1 - q[2]) * (1 - +A(ti, "val") / 1e5); h = hex(q[0], q[1], Math.max(0, Math.min(1, q[2]))); }
            if (al) { var a = +A(al, "val") / 1e5; return "rgba(" + [0, 2, 4].map(function (k) { return parseInt(h.substr(k, 2), 16); }).join(",") + "," + a.toFixed(2) + ")"; }
            return "#" + h;
        }
        function phKhoa(sp) { var ph = moi(mot(sp, "nvSpPr") || mot(sp, "nvPicPr") || sp, "ph")[0]; return ph ? { type: A(ph, "type") || "body", idx: A(ph, "idx") } : null; }
        function timPh(part, k) {
            if (!part || !part.x || !k) return null; var ds0 = moi(duong(part.x, "cSld", "spTree"), "sp"), hit = null;
            ds0.forEach(function (s) { var q = phKhoa(s); if (!q || hit) return; if (k.idx != null && q.idx === k.idx) hit = s; }); if (hit) return hit;
            var ty = k.type === "ctrTitle" ? ["ctrTitle", "title"] : k.type === "subTitle" ? ["subTitle", "body"] : [k.type];
            ds0.forEach(function (s) { var q = phKhoa(s); if (!q || hit) return; if (ty.indexOf(q.type) >= 0) hit = s; }); return hit;
        }
        function xfrm(sp) { var x = duong(sp, "spPr", "xfrm") || duong(sp, "grpSpPr", "xfrm") || mot(sp, "xfrm"); if (!x) return null; var of = mot(x, "off"), ex = mot(x, "ext"); if (!of || !ex) return null; return { x: +A(of, "x"), y: +A(of, "y"), w: +A(ex, "cx"), h: +A(ex, "cy"), rot: +A(x, "rot") || 0, fh: A(x, "flipH") === "1", fv: A(x, "flipV") === "1", co: mot(x, "chOff"), ce: mot(x, "chExt") }; }
        function lvlPr(lst, lv) { return lst ? mot(lst, "lvl" + (lv + 1) + "pPr") : null; }
        function veMot(t, i) {
            var M = bangMau(t.th, t.ms), F = fontTheme(t.th);
            var txs = t.ms && duong(t.ms.x, "txStyles");
            function nenCua(part) { var bg = part && duong(part.x, "cSld", "bg"); if (!bg) return null; var bp = mot(bg, "bgPr"), br = mot(bg, "bgRef"); if (bp) { var sf = mot(bp, "solidFill"); if (sf) return "background:" + mau(sf, M); var gf = mot(bp, "gradFill"); if (gf) { var st = moi(gf, "gs").map(function (gs) { return mau(gs, M) + " " + Math.round(+A(gs, "pos") / 1000) + "%"; }); return "background:linear-gradient(180deg," + st.join(",") + ")"; } var bf = mot(bp, "blipFill"); if (bf) { var b = moi(bf, "blip")[0], anh = part === t.sl ? t.a : part === t.ly ? t.la : t.ma, u = b && anh[rid(b, "embed")]; if (u) return "background:url('" + u + "') center/cover"; } } if (br) { var c = mau(br, M); if (c) return "background:" + c; } return null; }
            var nen = nenCua(t.sl) || nenCua(t.ly) || nenCua(t.ms) || "background:#fff";
            function chuoiKieu(k) {   // danh sách lstStyle theo thứ tự ưu tiên cho placeholder
                var l = []; if (!k) return [txs && mot(txs, "otherStyle")]; [t.ly, t.ms].forEach(function (p) { var s = timPh(p, k); if (s) l.push(duong(s, "txBody", "lstStyle")); });
                l.push(txs && mot(txs, /title/i.test(k.type) || k.type === "ctrTitle" ? "titleStyle" : /body|subTitle|obj/.test(k.type) || !k.type ? "bodyStyle" : "otherStyle")); return l;
            }
            function hinh(sp, tf, anh, laNen) {
                var tn = TEN(sp);
                if (tn === "grpSp") { var x = xfrm(sp); if (!x || !x.co) return con(duong(sp) || sp).map(function (c) { return hinh(c, tf, anh, laNen); }).join(""); var co = { x: +A(x.co, "x"), y: +A(x.co, "y") }, ce = { w: +A(x.ce, "cx") || 1, h: +A(x.ce, "cy") || 1 }; var tf2 = function (q) { var a = { x: x.x + (q.x - co.x) * x.w / ce.w, y: x.y + (q.y - co.y) * x.h / ce.h, w: q.w * x.w / ce.w, h: q.h * x.h / ce.h, rot: q.rot, fh: q.fh, fv: q.fv }; return tf ? tf(a) : a; }; return con(sp).map(function (c) { return hinh(c, tf2, anh, laNen); }).join(""); }
                if (tn !== "sp" && tn !== "pic" && tn !== "graphicFrame" && tn !== "cxnSp") return "";
                var k = phKhoa(sp); if (laNen && k) return "";   // placeholder của layout/master không vẽ (chỉ là khung mẫu)
                var x = xfrm(sp); if (!x && k) { var s1 = timPh(t.ly, k), s2 = timPh(t.ms, k); x = (s1 && xfrm(s1)) || (s2 && xfrm(s2)); }
                if (!x) return ""; if (tf) x = tf(x);
                var st = ["left:" + (x.x * EMU).toFixed(1) + "px", "top:" + (x.y * EMU).toFixed(1) + "px", "width:" + (x.w * EMU).toFixed(1) + "px", "height:" + (x.h * EMU).toFixed(1) + "px"], tr = [];
                if (x.rot) tr.push("rotate(" + (x.rot / 60000) + "deg)"); if (x.fh) tr.push("scaleX(-1)"); if (x.fv) tr.push("scaleY(-1)"); if (tr.length) st.push("transform:" + tr.join(" "));
                var sp2 = mot(sp, "spPr"), geo = A(duong(sp2, "prstGeom"), "prst");
                if (sp2) { var sf = mot(sp2, "solidFill"); if (sf) st.push("background:" + mau(sf, M)); else if (!mot(sp2, "noFill")) { var sty = duong(sp, "style", "fillRef"); if (sty && +A(sty, "idx") > 0 && tn === "sp" && !k) st.push("background:" + mau(sty, M)); } var gf = mot(sp2, "gradFill"); if (gf) { var gs = moi(gf, "gs").map(function (q) { return mau(q, M) + " " + Math.round(+A(q, "pos") / 1000) + "%"; }); st.push("background:linear-gradient(" + (90 + (+A(mot(gf, "lin"), "ang") || 0) / 60000) + "deg," + gs.join(",") + ")"); }
                    var ln = mot(sp2, "ln"); if (ln && !mot(ln, "noFill")) { var lc = mau(mot(ln, "solidFill"), M); if (lc) st.push((tn === "cxnSp" ? "border-top:" : "border:") + Math.max(1, Math.round((+A(ln, "w") || 9525) * EMU)) + "px solid " + lc); } else if (!ln && tn === "cxnSp") { var lr = duong(sp, "style", "lnRef"); if (lr) st.push("border-top:1px solid " + (mau(lr, M) || "#000")); } }
                if (geo === "ellipse") st.push("border-radius:50%"); else if (geo === "roundRect") st.push("border-radius:" + Math.round(Math.min(x.w, x.h) * EMU * .16) + "px");
                if (tn === "pic") { var b = moi(sp, "blip")[0], u = b && anh[rid(b, "embed")]; return "<div class='sxp-h' style='" + st.join(";") + "'>" + (u ? "<img alt='' src='" + u + "'>" : "<span class='sxp-thieu'>Hình</span>") + "</div>"; }
                if (tn === "graphicFrame") { var tb = moi(sp, "tbl")[0]; if (tb) return "<div class='sxp-h' style='" + st.join(";") + "'>" + bangP(tb) + "</div>"; return "<div class='sxp-h sxp-bd' style='" + st.join(";") + "'><span><i class='fas fa-chart-bar' aria-hidden='true'></i> Biểu đồ / SmartArt</span></div>"; }
                var tx = mot(sp, "txBody"); if (!tx) return "<div class='sxp-h' style='" + st.join(";") + "'></div>";
                return "<div class='sxp-h' style='" + st.join(";") + "'>" + chuP(tx, chuoiKieu(k), k, sp) + "</div>";
            }
            function chuP(tx, lst, k, sp) {
                var bp = mot(tx, "bodyPr"), bps = [bp]; if (k) [t.ly, t.ms].forEach(function (p) { var s = timPh(p, k); if (s) bps.push(duong(s, "txBody", "bodyPr")); });
                var lay = function (n) { for (var i2 = 0; i2 < bps.length; i2++) { var v = A(bps[i2], n); if (v != null) return v; } return null; };
                var anc = lay("anchor") || "t", ins = ["tIns", "rIns", "bIns", "lIns"].map(function (n, j) { var v = lay(n); return ((v != null ? +v : j % 2 ? 91440 : 45720) * EMU).toFixed(1) + "px"; });
                var na = duong(bp, "normAutofit"), tl = na && A(na, "fontScale") ? +A(na, "fontScale") / 1e5 : 1, gl = na && A(na, "lnSpcReduction") ? 1 - +A(na, "lnSpcReduction") / 1e5 : 1;
                var dsLst = [mot(tx, "lstStyle")].concat(lst), fr = sp && duong(sp, "style", "fontRef"), mc = fr ? mau(fr, M) : null;   /* màu chữ theo kiểu hình (vd chữ trắng trên hình tô màu) */
                function tim(lv, f) { for (var j = 0; j < dsLst.length; j++) { var q = lvlPr(dsLst[j], lv); if (q) { var v = f(q); if (v != null) return v; } } return null; }
                var h = con(tx, "p").map(function (p) {
                    var pp = mot(p, "pPr"), lv = +A(pp, "lvl") || 0, al = A(pp, "algn") || tim(lv, function (q) { return A(q, "algn"); }) || "l";
                    var marL = A(pp, "marL") != null ? +A(pp, "marL") : tim(lv, function (q) { return A(q, "marL") != null ? +A(q, "marL") : null; }) || 0, ind = A(pp, "indent") != null ? +A(pp, "indent") : tim(lv, function (q) { return A(q, "indent") != null ? +A(q, "indent") : null; }) || 0;
                    var buNone = mot(pp, "buNone"), buC = mot(pp, "buChar"), buA = mot(pp, "buAutoNum"); if (!buNone && !buC && !buA) { buNone = tim(lv, function (q) { return mot(q, "buNone") ? true : null; }); if (!buNone) buC = tim(lv, function (q) { return mot(q, "buChar"); }); }
                    var dr = function (n) { var r0 = null; dsLst.slice().reverse().forEach(function (L) { var q = lvlPr(L, lv), d0 = q && mot(q, "defRPr"); if (d0) r0 = $.extend(r0 || {}, docRP(d0)); }); var pd = mot(pp, "defRPr"); return $.extend(r0 || {}, pd ? docRP(pd) : {}, n ? docRP(n) : {}); };
                    function docRP(r) { var o2 = {}; if (A(r, "sz")) o2.sz = +A(r, "sz") / 100; if (A(r, "b") != null) o2.b = A(r, "b") === "1"; if (A(r, "i") != null) o2.i = A(r, "i") === "1"; if (A(r, "u") != null) o2.u = A(r, "u") !== "none"; var c = mau(mot(r, "solidFill"), M); if (c) o2.c = c; var lt = mot(r, "latin"); if (lt) o2.f = A(lt, "typeface"); if (A(r, "cap") === "all") o2.cap = 1; if (A(r, "baseline")) o2.bl = +A(r, "baseline"); return o2; }
                    function css(r) { var s = []; var sz = (r.sz || (k && /title/i.test(k.type) ? 44 : 18)) * tl; s.push("font-size:" + (sz * 96 / 72).toFixed(1) + "px"); if (r.b) s.push("font-weight:700"); if (r.i) s.push("font-style:italic"); if (r.u) s.push("text-decoration:underline"); s.push("color:" + (r.c || mc || "#" + (M.tx1 || "000000"))); var f = r.f === "+mj-lt" ? F.mj : r.f === "+mn-lt" || !r.f ? (k && /title/i.test(k.type) ? F.mj : F.mn) : r.f; s.push("font-family:'" + String(f).replace(/['"<>]/g, "") + "',Calibri,Arial,sans-serif"); if (r.cap) s.push("text-transform:uppercase"); if (r.bl) s.push("vertical-align:" + (r.bl > 0 ? "super" : "sub") + ";font-size:" + (sz * .7 * 96 / 72).toFixed(1) + "px"); return s.join(";"); }
                    var noi = "", r0 = dr(null), coChu = false;
                    con(p).forEach(function (n) { var tn = TEN(n); if (tn === "r" || tn === "fld") { var tt0 = (mot(n, "t") || {}).textContent || ""; if (tt0) coChu = true; noi += "<span style=\"" + css(dr(mot(n, "rPr"))) + "\">" + E(tt0) + "</span>"; } else if (tn === "br") noi += "<br>"; });
                    var bu = ""; if (coChu && !buNone && (buC || buA)) { var ch = buC ? A(buC, "char") || "•" : (lv + 1) + "."; if (ch.charCodeAt(0) >= 0xF000 || ch === "§" || ch === "Ø") ch = "•"; bu = "<span class='sxp-bu' style=\"" + css(r0) + "\">" + E(ch) + "</span>"; }
                    var ls = mot(pp, "lnSpc"), lh = ls && duong(ls, "spcPct") ? +A(duong(ls, "spcPct"), "val") / 1e5 : 1;
                    var sb = duong(pp, "spcBef", "spcPts"), sa = duong(pp, "spcAft", "spcPts");
                    return "<div class='sxp-p' style=\"text-align:" + ({ ctr: "center", r: "right", just: "justify", dist: "justify" }[al] || "left") + ";padding-left:" + (marL * EMU).toFixed(1) + "px;text-indent:" + (ind * EMU).toFixed(1) + "px;line-height:" + (lh * gl * 1.12).toFixed(2) + (sb ? ";margin-top:" + (+A(sb, "val") / 100 * 96 / 72).toFixed(1) + "px" : "") + (sa ? ";margin-bottom:" + (+A(sa, "val") / 100 * 96 / 72).toFixed(1) + "px" : "") + ";" + css(r0) + "\">" + bu + (noi || "&#8203;") + "</div>";
                }).join("");
                return "<div class='sxp-chu' style='padding:" + ins.join(" ") + ";justify-content:" + (anc === "ctr" ? "center" : anc === "b" ? "flex-end" : "flex-start") + (A(bp, "vert") === "vert" || A(bp, "vert") === "eaVert" ? ";writing-mode:vertical-rl" : "") + "'>" + h + "</div>";
            }
            function bangP(tb) {
                var cot = con(mot(tb, "tblGrid"), "gridCol").map(function (c) { return (+A(c, "w") * EMU).toFixed(1); });
                return "<table class='sxp-bang'><colgroup>" + cot.map(function (w) { return "<col style='width:" + w + "px'>"; }).join("") + "</colgroup>" + con(tb, "tr").map(function (tr) {
                    return "<tr style='height:" + (+A(tr, "h") * EMU).toFixed(1) + "px'>" + con(tr, "tc").map(function (tc) {
                        if (A(tc, "hMerge") === "1" || A(tc, "vMerge") === "1") return ""; var pr = mot(tc, "tcPr"), f = mau(mot(pr, "solidFill"), M);
                        return "<td" + (A(tc, "gridSpan") ? " colspan='" + A(tc, "gridSpan") + "'" : "") + (A(tc, "rowSpan") ? " rowspan='" + A(tc, "rowSpan") + "'" : "") + (f ? " style='background:" + f + "'" : "") + ">" + (mot(tc, "txBody") ? chuP(mot(tc, "txBody"), [txs && mot(txs, "otherStyle")], null, tc) : "") + "</td>";
                    }).join("") + "</tr>";
                }).join("") + "</table>";
            }
            var h = "";
            [[t.ms, t.ma], [t.ly, t.la]].forEach(function (pa) { if (pa[0] && pa[0].x && !(pa[0] === t.ly && A(mot(t.ly.x, "cSld") && t.ly.x, "showMasterSp") === "0")) h += con(duong(pa[0].x, "cSld", "spTree")).map(function (s) { return hinh(s, null, pa[1], true); }).join(""); });
            if (A(t.sl.x, "showMasterSp") === "0") h = "";
            h += con(duong(t.sl.x, "cSld", "spTree")).map(function (s) { return hinh(s, null, t.a, false); }).join("");
            return "<div class='sxp-trang' style='width:" + W + "px;height:" + H + "px;" + nen + "'>" + h + "</div>";
        }
        var html = ds.map(function (t, i) { try { return veMot(t, i); } catch (e) { return "<div class='sxp-trang' style='width:" + W + "px;height:" + H + "px;background:#fff'><div class='sxp-h sxp-bd' style='left:0;top:0;width:100%;height:100%'><span>Không dựng được trang chiếu này</span></div></div>"; } });
        var el = khung($el, "slide", o, "<button type='button' class='sx-nut' data-sx='chieu' title='Trình chiếu toàn màn hình (F5)'><i class='fas fa-play' aria-hidden='true'></i><span class='sx-nut-chu'>Trình chiếu</span></button>"), cur = 0, z = 0;
        el("than").html("<div class='sxp-bo'><div class='sxp-nho' data-sx='nho' role='listbox' aria-label='Các trang chiếu'>" + html.map(function (h, i) { return "<button type='button' class='sxp-thu' role='option' data-i='" + i + "' aria-label='Trang chiếu " + (i + 1) + "'><span class='sxp-so'>" + (i + 1) + "</span><span class='sxp-khung'><span class='sxp-tl'>" + h + "</span></span></button>"; }).join("") + "</div><div class='sxp-chinh' data-sx='chinh' tabindex='0' aria-label='Trang chiếu'><div class='sxp-dat' data-sx='dat'></div></div></div>");
        function coThu() { el("nho").find(".sxp-khung").each(function () { var w = this.clientWidth; $(this).css("height", Math.round(w * H / W)).find(".sxp-tl").css("transform", "scale(" + (w / W) + ")"); }); }
        function vua() { var c = el("chinh")[0], le = c.clientWidth < 576 ? 8 : 32; return Math.max(.1, Math.min((c.clientWidth - le) / W, (c.clientHeight - le) / H)); }   /* điện thoại: lề 4px thay 16px */
        function ve(i) { cur = Math.max(0, Math.min(html.length - 1, i)); var s = z || vua(); el("dat").css({ width: W * s, height: H * s }).html("<div class='sxp-tl' style='transform:scale(" + s + ")'>" + html[cur] + "</div>"); el("nho").find(".sxp-thu").attr("aria-selected", "false").removeClass("is-chon").eq(cur).addClass("is-chon").attr("aria-selected", "true"); var b = el("nho").find(".sxp-thu")[cur]; if (b && b.scrollIntoView) b.scrollIntoView({ block: "nearest", inline: "nearest" }); el("tt").html("Trang chiếu <b>" + (cur + 1) + "</b> / " + html.length); el("vua").text(Math.round(s * 100) + "%"); el("keo").val(Math.round(s * 100)); }
        ganZoom($el, el, function () { return z || vua(); }, function (v) { z = v; ve(cur); });
        function chieu() {
            var $c = $("<div class='sxp-chieu' tabindex='-1' role='dialog' aria-label='Trình chiếu'><div class='sxp-dat'></div><button type='button' class='sxp-thoat' title='Thoát trình chiếu (Esc)' aria-label='Thoát trình chiếu'><i class='fas fa-times' aria-hidden='true'></i></button></div>").appendTo("body"), j = cur;
            function v2() { var s = Math.min(innerWidth / W, innerHeight / H); $c.find(".sxp-dat").css({ width: W * s, height: H * s }).html("<div class='sxp-tl' style='transform:scale(" + s + ")'>" + html[j] + "</div>"); }
            function thoat() { $(document).off(".sxc"); $(window).off(".sxc"); if (document.fullscreenElement) document.exitFullscreen().catch(function () { }); $c.remove(); ve(j); el("chinh").trigger("focus"); }
            $c.on("click", function (e) { if ($(e.target).closest(".sxp-thoat").length) return thoat(); j < html.length - 1 ? (j++, v2()) : thoat(); });
            $(document).on("keydown.sxc", function (e) { e.stopImmediatePropagation(); if (e.key === "Escape") return thoat(); if (/^(ArrowRight|ArrowDown|PageDown| |Enter)$/.test(e.key)) { e.preventDefault(); if (j < html.length - 1) { j++; v2(); } else thoat(); } else if (/^(ArrowLeft|ArrowUp|PageUp|Backspace)$/.test(e.key)) { e.preventDefault(); if (j > 0) { j--; v2(); } } else if (e.key === "Home") { j = 0; v2(); } else if (e.key === "End") { j = html.length - 1; v2(); } });
            $(document).on("fullscreenchange.sxc", function () { if (!document.fullscreenElement && document.contains($c[0])) thoat(); });
            $(window).on("resize.sxc", v2); v2(); $c.trigger("focus"); if ($c[0].requestFullscreen) $c[0].requestFullscreen().catch(function () { });
        }
        $el.on("click.sx", ".sxp-thu", function () { ve(+this.getAttribute("data-i")); }).on("click.sx", "[data-sx='vua']", function () { z = 0; ve(cur); }).on("click.sx", "[data-sx='chieu']", chieu)
            .on("keydown.sx", "[data-sx='chinh'], .sxp-thu", function (e) { var d = /^(ArrowRight|ArrowDown|PageDown)$/.test(e.key) ? 1 : /^(ArrowLeft|ArrowUp|PageUp)$/.test(e.key) ? -1 : 0; if (e.key === "F5") { e.preventDefault(); chieu(); return; } if (!d) return; e.preventDefault(); e.stopPropagation(); ve(cur + d); });
        var hen; $(window).on("resize.sxs", function () { clearTimeout(hen); hen = setTimeout(function () { if (!document.contains($el[0])) return $(window).off("resize.sxs"); coThu(); ve(cur); }, 150); });
        var chuTrang = html.map(function (h) { return boDau($("<div>").html(h).text()); });
        ganTim($el, el, function (q) { var kq = []; chuTrang.forEach(function (t, i) { if (t.indexOf(q) >= 0) kq.push(i); }); return kq; }, function (kq, i) { ve(kq[i]); el("tt").html("Tìm thấy ở trang chiếu <b>" + (kq[i] + 1) + "</b> · " + (i + 1) + "/" + kq.length); });
        coThu(); ve(0);
    }


    /* ===================== TRÌNH PHÁT ÂM THANH / VIDEO (06/12/2026) =====================
       phat($el, url, { loai: "tieng"|"phim", ten, chiXem, sau: fn (hết bài → tệp kế), tienTrinh: {uoc, dat, xong} }) → phần tử media
       Video: sân khấu tối, thanh điều khiển riêng (phát/dừng, lùi/tới 10 giây, thanh thời gian, âm lượng, tốc độ, lặp, ảnh trong ảnh, toàn màn hình).
       Âm thanh: thẻ đĩa nhạc quay khi phát + cùng thanh điều khiển. Phím: Space/K phát-dừng, J/L ±10 giây, M tắt tiếng, F toàn màn hình. */
    function gio(t) { if (!isFinite(t) || t < 0) t = 0; t = Math.floor(t); var h = Math.floor(t / 3600), m = Math.floor(t % 3600 / 60), x = t % 60; return (h ? h + ":" + (m < 10 ? "0" : "") : "") + m + ":" + (x < 10 ? "0" : "") + x; }
    /* 12/12/2026 — báo rõ định dạng trình duyệt không phát được (ghi âm .amr điện thoại cũ, .wma/.wmv Windows, .avi/.flv…) */
    function khongPhat(ten, phim) {
        var d = (String(ten || "").match(/\.([a-z0-9]{2,5})$/i) || [])[1], D = d ? "." + d.toLowerCase() : "", goiY = {
            ".amr": "định dạng ghi âm cuộc gọi / điện thoại cũ", ".awb": "định dạng ghi âm điện thoại", ".wma": "định dạng âm thanh Windows", ".wmv": "định dạng video Windows", ".avi": "định dạng video cũ", ".flv": "định dạng video Flash", ".mkv": "định dạng video MKV (tuỳ mã hoá bên trong)", ".3gp": "định dạng video điện thoại cũ (tuỳ mã hoá bên trong)", ".mpg": "định dạng video MPEG cũ", ".mpeg": "định dạng video MPEG cũ" }[D];
        return "Trình duyệt không " + (phim ? "phát được video" : "phát được âm thanh") + (D ? " " + D : " này") + (goiY ? " (" + goiY + ")" : "") + " — hãy tải về, mở bằng VLC hoặc ứng dụng " + (phim ? "xem video" : "nghe nhạc") + " của máy.";
    }
    function phat($el, url, o) {
        o = o || {}; var phim = o.loai === "phim", tt = o.tienTrinh;
        $el.addClass("sxm" + (phim ? " sxm--phim" : " sxm--tieng")).html(
            (phim ? "<div class='sxm-san'><video playsinline preload='metadata'" + (o.chiXem ? " controlslist='nodownload' disablepictureinpicture" : "") + "></video><button type='button' class='sxm-giua' data-m='phat' aria-label='Phát'><i class='fas fa-play' aria-hidden='true'></i></button><div class='sxm-cho' hidden><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i></div><div class='sxm-phude' data-m='pdchu' aria-live='off' hidden></div></div>"
                : "<div class='sxm-the'><div class='sxm-dia' aria-hidden='true'><i class='fas fa-music'></i></div><div class='sxm-tt'><b title='" + E(o.ten) + "'>" + E(o.ten || "Âm thanh") + "</b><small data-m='mo'>Âm thanh</small></div><audio preload='metadata'></audio></div>") +
            "<div class='sxm-dk' role='group' aria-label='Điều khiển phát'>" +
            "<div class='sxm-thoi'><span data-m='nay'>0:00</span><input type='range' min='0' max='1000' value='0' step='1' data-m='tua' aria-label='Vị trí phát'><span data-m='tong'>0:00</span></div>" +
            "<div class='sxm-nut'><span class='sxm-trai'><button type='button' data-m='tieng' title='Tắt / bật tiếng (M)' aria-label='Tắt tiếng'><i class='fas fa-volume-up' aria-hidden='true'></i></button><input type='range' min='0' max='100' value='100' data-m='am' aria-label='Âm lượng' class='sxm-am'></span><span class='sxm-giua2'><button type='button' data-m='lui' title='Lùi 10 giây (J)' aria-label='Lùi 10 giây'><i class='fas fa-undo' aria-hidden='true'></i><em>10</em></button>" +
            "<button type='button' class='sxm-chinh' data-m='phat' title='Phát / Dừng (Space)' aria-label='Phát'><i class='fas fa-play' aria-hidden='true'></i></button>" +
            "<button type='button' data-m='toi' title='Tới 10 giây (L)' aria-label='Tới 10 giây'><i class='fas fa-redo' aria-hidden='true'></i><em>10</em></button></span>" +
            "<span class='sxm-phai'><select data-m='toc' title='Tốc độ phát' aria-label='Tốc độ phát'>" + [.5, .75, 1, 1.25, 1.5, 2].map(function (v) { return "<option value='" + v + "'" + (v === 1 ? " selected" : "") + ">" + String(v).replace(".", ",") + "×</option>"; }).join("") + "</select>" +
            "<button type='button' data-m='lap' title='Phát lặp lại' aria-label='Phát lặp lại' aria-pressed='false'><i class='fas fa-sync-alt' aria-hidden='true'></i></button>" +
            (phim && !o.chiXem && document.pictureInPictureEnabled ? "<button type='button' data-m='pip' title='Ảnh trong ảnh' aria-label='Ảnh trong ảnh'><i class='fas fa-clone' aria-hidden='true'></i></button>" : "") +
            (phim ? "<button type='button' data-m='full' title='Toàn màn hình (F)' aria-label='Toàn màn hình'><i class='fas fa-expand' aria-hidden='true'></i></button>" : "") + "</span></div></div>" +
            (root.Worker && root.Promise && (root.OfflineAudioContext || root.webkitOfflineAudioContext) ? "<div class='sxm-chu' data-m='chukhung'><div class='sxm-chu-dau'><button type='button' class='sxm-chu-nut' data-m='chu'><i class='fas fa-closed-captioning' aria-hidden='true'></i>Chuyển lời nói thành chữ</button>" +
                "<select data-m='mohinh' aria-label='Chế độ nhận dạng' title='Chính xác: tải mô hình ~250 MB lần đầu · Nhanh: ~80 MB'><option value='Xenova/whisper-small'>Chính xác</option><option value='Xenova/whisper-base'>Nhanh</option></select></div><div class='sxm-chu-than' data-m='chuthan' hidden></div></div>" : ""));
        var v = $el.find(phim ? "video" : "audio")[0], $q = function (k) { return $el.find("[data-m='" + k + "']"); }, keo = false;
        function veNut() { var d = v.paused; $el.toggleClass("is-phat", !d); $el.find("[data-m='phat'] i").attr("class", "fas fa-" + (d ? "play" : "pause")); $el.find("[data-m='phat']").attr("aria-label", d ? "Phát" : "Dừng"); }
        function veGio() { $q("nay").text(gio(v.currentTime)); $q("tong").text(gio(v.duration)); if (!keo && v.duration > 0) $q("tua").val(Math.round(v.currentTime / v.duration * 1000)); var b = 0; try { if (v.buffered.length && v.duration > 0) b = v.buffered.end(v.buffered.length - 1) / v.duration * 100; } catch (e) { } $q("tua")[0].style.setProperty("--sxm-dem", b + "%"); $q("tua")[0].style.setProperty("--sxm-da", (v.duration > 0 ? v.currentTime / v.duration * 100 : 0) + "%"); }
        function doi() { if (v.paused) { var p = v.play(); if (p && p.catch) p.catch(function () { }); } else v.pause(); }
        function tua(d) { if (isFinite(v.duration)) v.currentTime = Math.max(0, Math.min(v.duration, v.currentTime + d)); }
        function full() { var k = $el[0]; if (document.fullscreenElement) document.exitFullscreen().catch(function () { }); else if (k.requestFullscreen) k.requestFullscreen().catch(function () { }); else if (v.webkitEnterFullscreen) v.webkitEnterFullscreen(); }
        $(v).on("play pause ended", veNut).on("timeupdate progress durationchange loadedmetadata", veGio)
            .on("waiting", function () { $el.find(".sxm-cho").prop("hidden", false); }).on("playing canplay", function () { $el.find(".sxm-cho").prop("hidden", true); })
            .on("loadedmetadata", function () { if (!phim) $q("mo").text("Âm thanh · " + gio(v.duration)); })
            .on("ended", function () { if (!v.loop && o.sau) o.sau(); })
            .on("error", function () { $el.find(".sxm-cho").prop("hidden", true); $el.addClass("is-loi"); var bao = khongPhat(o.ten, phim); if (phim) { if (!$el.find(".sxm-loi").length) $el.find(".sxm-san").append("<p class='sxm-loi'>" + E(bao) + "</p>"); } else { $q("mo").text(bao).attr("title", bao); $el.find(".sxm-chu").remove(); } if (tt) tt.xong(); });
        if (tt) { tt.uoc(); $(v).on("progress", function () { try { if (v.duration > 0 && v.buffered.length) tt.dat(v.buffered.end(v.buffered.length - 1) / v.duration); } catch (e) { } }).one("loadeddata canplay error", function () { tt.xong(); }); }
        if (o.chiXem) $(v).on("contextmenu", function (e) { e.preventDefault(); });
        $el.on("click", "[data-m='phat']", doi).on("click", "video", doi).on("dblclick", "video", full)
            .on("click", "[data-m='lui']", function () { tua(-10); }).on("click", "[data-m='toi']", function () { tua(10); })
            .on("click", "[data-m='tieng']", function () { v.muted = !v.muted; })
            .on("input", "[data-m='am']", function () { v.volume = this.value / 100; v.muted = v.volume === 0; })
            .on("change", "[data-m='toc']", function () { v.playbackRate = +this.value; })
            .on("click", "[data-m='lap']", function () { v.loop = !v.loop; $(this).attr("aria-pressed", String(v.loop)).toggleClass("is-bat", v.loop); })
            .on("click", "[data-m='pip']", function () { if (document.pictureInPictureElement) document.exitPictureInPicture().catch(function () { }); else if (v.requestPictureInPicture) v.requestPictureInPicture().catch(function () { }); })
            .on("click", "[data-m='full']", full)
            .on("input", "[data-m='tua']", function () { keo = true; if (isFinite(v.duration)) { $q("nay").text(gio(this.value / 1000 * v.duration)); this.style.setProperty("--sxm-da", this.value / 10 + "%"); } })
            .on("change", "[data-m='tua']", function () { keo = false; if (isFinite(v.duration)) v.currentTime = this.value / 1000 * v.duration; })
            .on("keydown", function (e) {
                if ($(e.target).is("select, input[data-m='am'], input[type='search']")) return; var k = e.key;
                if (k === " " || /^k$/i.test(k)) { if ($(e.target).is("button")) return; e.preventDefault(); doi(); } else if (/^j$/i.test(k)) tua(-10); else if (/^l$/i.test(k)) tua(10); else if (/^m$/i.test(k)) v.muted = !v.muted; else if (/^f$/i.test(k) && phim) full(); else return; e.stopPropagation();
            });
        $(v).on("volumechange", function () { $el.find("[data-m='tieng'] i").attr("class", "fas fa-volume-" + (v.muted || !v.volume ? "mute" : v.volume < .5 ? "down" : "up")); $q("am").val(v.muted ? 0 : Math.round(v.volume * 100)); });
        ganChu($el, v, url, o);
        $el.attr("tabindex", "0"); v.src = url; veNut();
        if (o.tuPhat) { var p = v.play(); if (p && p.catch) p.catch(function () { }); }
        return v;
    }


    /* ===== CHUYỂN LỜI NÓI THÀNH CHỮ (06/12/2026) — Whisper chạy NGAY TRÊN TRÌNH DUYỆT (Transformers.js 3.8.1 từ /lib/transformers — 12/12 bỏ CDN; nạp khi bấm).
       Âm thanh KHÔNG gửi lên máy chủ. Mô hình tải lần đầu từ máy chủ phần mềm /lib/whisper (Chính xác ≈ 250 MB, Nhanh ≈ 80 MB) rồi trình duyệt giữ lại (Cache Storage).
       Giải mã âm thanh / video → 16 kHz một kênh → cắt đoạn ~28 giây tại chỗ lặng → nhận dạng tiếng Việt trong luồng nền (Web Worker) → câu có mốc giờ, bấm câu để nghe lại. */
    // 12/12/2026: Transformers.js 3.8.1 (bản đóng gói transformers.min.js) + lõi onnxruntime (.mjs/.wasm) chép về /lib/transformers — bỏ CDN jsdelivr.
    //   ?v= đổi khi thay bản.
    // 12/12/2026: MÔ HÌNH Whisper cũng tự phục vụ ở /lib/whisper/Xenova/<whisper-small|whisper-base>/ (q8, xem lib/whisper/README-SmartBee.md) —
    //   allowRemoteModels = false → không gọi huggingface.co; thiếu tệp trên máy chủ thì báo lỗi rõ thay vì tải ngoài.
    var TFJS_THU = root.location.origin + "/lib/transformers/", TFJS = TFJS_THU + "transformers.min.js?v=3.8.1", MOHINH_THU = root.location.origin + "/lib/whisper/";
    function luongChu() {
        if (root.__sbChuW) return root.__sbChuW;
        var ma = "import { pipeline, env } from '" + TFJS + "'; env.allowLocalModels = true; env.localModelPath = '" + MOHINH_THU + "'; env.allowRemoteModels = false; env.backends.onnx.wasm.wasmPaths = '" + TFJS_THU + "'; var P = {};" +
            "self.onmessage = async function (e) { var d = e.data; try {" +
            " if (!P[d.mohinh]) P[d.mohinh] = await pipeline('automatic-speech-recognition', d.mohinh, { dtype: 'q8', device: 'wasm', progress_callback: function (x) { if (x.status === 'progress') self.postMessage({ t: 'tai', file: x.file, loaded: x.loaded, total: x.total }); } });" +
            " for (var i = 0; i < d.doan.length; i++) { var r = await P[d.mohinh](d.doan[i].a, { language: d.ngonngu || 'vietnamese', task: 'transcribe', return_timestamps: true }); self.postMessage({ t: 'doan', i: i, n: d.doan.length, bd: d.doan[i].bd, r: { text: r.text, chunks: r.chunks || [] } }); }" +
            " self.postMessage({ t: 'xong' }); } catch (err) { self.postMessage({ t: 'loi', m: String(err && err.message || err) }); } };";
        var w = new Worker(URL.createObjectURL(new Blob([ma], { type: "text/javascript" })), { type: "module" });
        root.__sbChuW = w; return w;
    }
    /* 12/12/2026 — giới hạn chuyển lời nói thành chữ, đặt được bằng window.SB_CHU_GIOIHAN = { phut, mb } trước khi mở trình xem */
    function chuGioiHan() { return $.extend({ phut: 120, mb: 300 }, root.SB_CHU_GIOIHAN || {}); }
    function giaiAm(url, mb) {
        return fetch(url, { credentials: "same-origin" }).then(function (r) { if (!r.ok) throw new Error("Không tải được tệp"); var n = +r.headers.get("Content-Length") || 0; if (mb && n > mb * 1048576) throw new Error("tệp " + Math.round(n / 1048576) + " MB vượt giới hạn " + mb + " MB cho mỗi lần chuyển"); return r.arrayBuffer(); }).then(function (b) {
            var C = root.AudioContext || root.webkitAudioContext, c = new C();
            return new Promise(function (ok, ko) { c.decodeAudioData(b, ok, ko); }).then(function (ab) {
                try { c.close(); } catch (e) { }
                var O = root.OfflineAudioContext || root.webkitOfflineAudioContext, o = new O(1, Math.max(1, Math.ceil(ab.duration * 16000)), 16000), s = o.createBufferSource();
                s.buffer = ab; s.connect(o.destination); s.start(0); return o.startRendering();
            });
        }).then(function (r) { return r.getChannelData(0); });
    }
    function catDoan(a) {
        /* đoạn ≤ 28 giây; điểm cắt = khung 50 ms lặng nhất trong khoảng 22–28 giây để không cắt ngang chữ */
        var SR = 16000, ds = [], bd = 0;
        while (bd < a.length) {
            var het = Math.min(a.length, bd + 28 * SR);
            if (het < a.length) { var tot = het, nho = 1e9; for (var x = bd + 22 * SR; x + 800 <= het; x += 800) { var e = 0; for (var j = x; j < x + 800; j += 4) e += a[j] * a[j]; if (e < nho) { nho = e; tot = x + 400; } } het = tot; }
            ds.push({ a: a.slice(bd, het), bd: bd / SR }); bd = het;
        }
        return ds;
    }
    function ganChu($el, v, url, o) {
        var $t = $el.find("[data-m='chuthan']"), cau = [], dang = false;
        /* 12/12/2026 — tìm trong bản chữ: không dấu, không phân biệt hoa/thường, tô vàng chỗ khớp, Enter / ‹ › đi qua từng câu khớp */
        var timQ = "", timKq = [], timI = -1;
        function toTim(chu) {
            if (!timQ) return E(chu); var b = boDauTung(chu), r = "", tu = 0, x;
            while ((x = b.indexOf(timQ, tu)) >= 0) { r += E(chu.slice(tu, x)) + "<mark>" + E(chu.slice(x, x + timQ.length)) + "</mark>"; tu = x + timQ.length; }
            return r + E(chu.slice(tu));
        }
        function veCau() {
            timKq = []; cau.forEach(function (c, i) { if (timQ && boDauTung(c.chu).indexOf(timQ) >= 0) timKq.push(i); });
            $t.find(".sxm-ds").html(cau.map(function (c, i) { return "<button type='button' class='sxm-cau" + (timKq.indexOf(i) >= 0 ? " is-tim" : "") + "' data-c='" + i + "'><time>" + gio(c.bd) + "</time><span>" + toTim(c.chu) + "</span></button>"; }).join(""));
            $t.find(".sxm-chu-tim").prop("hidden", !cau.length); veTim();
        }
        function veTim() {
            $t.find("[data-m='timso']").text(timQ ? (timKq.length ? (timI >= 0 ? timI + 1 : 0) + "/" + timKq.length : "Không thấy") : "");
            $t.find(".sxm-cau").removeClass("is-timnay"); if (timI < 0 || !timKq.length) return;
            var el = $t.find(".sxm-cau").eq(timKq[timI]).addClass("is-timnay")[0], ds = $t.find(".sxm-ds")[0]; if (el && ds) ds.scrollTop = el.offsetTop - ds.clientHeight / 3;
        }
        function buocTim(d) { if (!timKq.length) return; timI = timI < 0 ? (d > 0 ? 0 : timKq.length - 1) : (timI + d + timKq.length) % timKq.length; veTim(); }
        function trangThai(h) { $t.find(".sxm-chu-tt").html(h); }
        function chay() {
            if (dang) return; dang = true; cau = []; var mh = $el.find("[data-m='mohinh']").val(), t0 = Date.now(), tai = {};
            $el.find("[data-m='chu']").prop("disabled", true); $el.find("[data-m='mohinh']").prop("disabled", true);
            $t.prop("hidden", false).html("<div class='sxm-chu-tt'></div><div class='sxm-chu-tim' hidden role='search'><i class='fas fa-search' aria-hidden='true'></i><input type='search' data-m='timchu' placeholder='Tìm trong bản chữ…' title='Tìm không dấu, Enter để sang kết quả kế' aria-label='Tìm trong bản chữ' autocomplete='off'><span data-m='timso' aria-live='polite'></span><button type='button' data-m='timtr' title='Kết quả trước (Shift+Enter)' aria-label='Kết quả trước'><i class='fas fa-chevron-up' aria-hidden='true'></i></button><button type='button' data-m='timsau' title='Kết quả sau (Enter)' aria-label='Kết quả sau'><i class='fas fa-chevron-down' aria-hidden='true'></i></button></div><div class='sxm-ds' role='list'></div><div class='sxm-chu-chan' hidden>" + (o.loai === "phim" ? "<button type='button' data-m='phude' aria-pressed='true' class='is-bat' title='Hiện chữ chạy trên video'><i class='fas fa-closed-captioning' aria-hidden='true'></i>Phụ đề</button>" : "") + (o.chiXem ? "" : "<button type='button' data-m='chep'><i class='fas fa-copy' aria-hidden='true'></i>Chép</button><button type='button' data-m='taichu' title='Tải bản chữ (.txt)'><i class='fas fa-file-alt' aria-hidden='true'></i>.txt</button><button type='button' data-m='docx' title='Tải bản chữ Word (.docx) — có mốc thời gian'><i class='fas fa-file-word' aria-hidden='true'></i>.docx</button><button type='button' data-m='srt' title='Tải phụ đề (.srt) — mở cùng video trong VLC, YouTube…'><i class='fas fa-file-video' aria-hidden='true'></i>.srt</button>") + "</div>");
            trangThai("<i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang đọc âm thanh…");
            var gh = chuGioiHan();   // 12/12: chặn tệp quá dài / quá nặng (giải mã cả tệp trong bộ nhớ trình duyệt — điện thoại dễ treo)
            if (isFinite(v.duration) && v.duration > gh.phut * 60) { dang = false; $el.find("[data-m='chu'], [data-m='mohinh']").prop("disabled", false); return trangThai("<span class='sxm-chu-loi'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Tệp dài " + gio(v.duration) + " — vượt giới hạn " + gh.phut + " phút cho mỗi lần chuyển thành văn bản. Hãy cắt ngắn tệp rồi thử lại.</span>"); }
            var xong = function (loi) { dang = false; $el.find("[data-m='chu'], [data-m='mohinh']").prop("disabled", false); if (cau.length) $el.find("[data-m='chu']").html("<i class='fas fa-redo' aria-hidden='true'></i>Nhận dạng lại"); $t.find(".sxm-chu-chan").prop("hidden", !!loi && !cau.length); };
            giaiAm(url, gh.mb).then(function (a) {
                var ds = catDoan(a), w = luongChu(), dai = a.length / 16000;
                trangThai("<i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang nạp bộ nhận dạng…" + (dai > 1800 ? " (tệp dài " + gio(dai) + " — có thể mất nhiều phút)" : ""));
                w.onmessage = function (e) {
                    var d = e.data;
                    if (d.t === "tai") { tai[d.file] = [d.loaded || 0, d.total || 0]; var L = 0, T = 0; Object.keys(tai).forEach(function (k) { L += tai[k][0]; T += tai[k][1]; }); trangThai("<i class='fas fa-cloud-download-alt' aria-hidden='true'></i> Tải mô hình lần đầu: <b>" + (T ? Math.round(L / T * 100) : 0) + "%</b> · " + Math.round(L / 1048576) + " / " + Math.round(T / 1048576) + " MB <small>(lần sau dùng ngay)</small><span class='sxm-thanh'><i style='width:" + (T ? L / T * 100 : 0) + "%'></i></span>"); }
                    else if (d.t === "doan") {
                        (d.r.chunks.length ? d.r.chunks : [{ timestamp: [0], text: d.r.text }]).forEach(function (c) { var chu = $.trim(c.text || ""); if (chu && !/^\[.*\]$|^\(.*\)$/.test(chu)) cau.push({ bd: d.bd + ((c.timestamp && c.timestamp[0]) || 0), kt: c.timestamp && c.timestamp[1] != null ? d.bd + c.timestamp[1] : null, chu: chu }); });
                        veCau(); var pt = (d.i + 1) / d.n; trangThai(d.i + 1 < d.n ? "<i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang nhận dạng: <b>" + Math.round(pt * 100) + "%</b> · đoạn " + (d.i + 1) + "/" + d.n + "<span class='sxm-thanh'><i style='width:" + pt * 100 + "%'></i></span>" : "");
                    }
                    else if (d.t === "xong") { trangThai(cau.length ? "<i class='fas fa-check-circle' aria-hidden='true'></i> Xong <b>" + cau.length + "</b> câu · " + Math.round((Date.now() - t0) / 1000) + " giây · bấm câu để nghe lại" : "Không nhận ra lời nói trong tệp này."); xong(); }
                    else if (d.t === "loi") { trangThai("<span class='sxm-chu-loi'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Không chạy được bộ nhận dạng: " + E(d.m) + "</span>"); xong(true); }
                };
                w.onerror = function (e) { trangThai("<span class='sxm-chu-loi'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Không nạp được bộ nhận dạng (cần Internet để tải lần đầu).</span>"); root.__sbChuW = null; xong(true); };
                w.postMessage({ mohinh: mh, ngonngu: "vietnamese", doan: ds });
            }).catch(function (e) { trangThai("<span class='sxm-chu-loi'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Không giải mã được âm thanh của tệp này" + (e && e.message ? " (" + E(e.message) + ")" : "") + ".</span>"); xong(true); });
        }
        function ketThuc(j) { var c = cau[j]; return c.kt != null ? c.kt : j + 1 < cau.length ? cau[j + 1].bd : c.bd + 6; }
        /* câu dài → cụm ~10 chữ, thời gian chia theo số chữ (phụ đề dễ đọc, không che hình) */
        function cum(j) { var c = cau[j], w = c.chu.split(/\s+/), n = Math.max(1, Math.ceil(w.length / 10)), sz = Math.ceil(w.length / n), a = c.bd, b = Math.max(ketThuc(j), c.bd + .5), r = [], dem = 0;
            for (var k = 0; k < n; k++) { var ph = w.slice(k * sz, (k + 1) * sz); if (!ph.length) break; var t1 = a + (b - a) * dem / w.length; dem += ph.length; r.push({ bd: t1, kt: a + (b - a) * dem / w.length, chu: ph.join(" ") }); } return r; }
        function srt() {
            var mg = function (t) { var ms = Math.max(0, Math.round(t * 1000)), h = Math.floor(ms / 3600000), m = Math.floor(ms % 3600000 / 60000), x = Math.floor(ms % 60000 / 1000), r = ms % 1000, p = function (n, k) { n = String(n); while (n.length < k) n = "0" + n; return n; }; return p(h, 2) + ":" + p(m, 2) + ":" + p(x, 2) + "," + p(r, 3); };
            var ds = []; cau.forEach(function (c, j) { ds = ds.concat(cum(j)); });
            return ds.map(function (c, j) { return (j + 1) + "\r\n" + mg(c.bd) + " --> " + mg(c.kt) + "\r\n" + c.chu; }).join("\r\n\r\n") + "\r\n";
        }
        function taiTep(noi, duoi) { var u = URL.createObjectURL(new Blob(["\ufeff" + noi], { type: "text/plain;charset=utf-8" })), a = document.createElement("a"); a.href = u; a.download = String(o.ten || "loi-noi").replace(/\.[^.]+$/, "") + duoi; document.body.appendChild(a); a.click(); a.remove(); setTimeout(function () { URL.revokeObjectURL(u); }, 4000); }
        function taiBlob(bl, duoi) { var u = URL.createObjectURL(bl), a = document.createElement("a"); a.href = u; a.download = String(o.ten || "loi-noi").replace(/\.[^.]+$/, "") + duoi; document.body.appendChild(a); a.click(); a.remove(); setTimeout(function () { URL.revokeObjectURL(u); }, 4000); }
        /* 12/12/2026 — bản chữ Word (.docx) tối thiểu dựng bằng JSZip 3 (sbJSZip): tiêu đề = tên tệp, mỗi câu một đoạn «[mm:ss] câu», mốc giờ in đậm màu xám */
        function docx() {
            if (!root.sbJSZip) return Promise.reject(new Error("zip"));
            var X = function (s) { return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/[\u0000-\u0008\u000b\u000c\u000e-\u001f]/g, ""); },
                r = function (t, dam, mau) { return "<w:r><w:rPr><w:rFonts w:ascii='Times New Roman' w:hAnsi='Times New Roman' w:cs='Times New Roman'/>" + (dam ? "<w:b/>" : "") + (mau ? "<w:color w:val='" + mau + "'/>" : "") + "<w:sz w:val='26'/></w:rPr><w:t xml:space='preserve'>" + X(t) + "</w:t></w:r>"; },
                than = "<w:p><w:pPr><w:spacing w:after='120'/></w:pPr>" + r(String(o.ten || "Bản chữ"), true).replace("w:val='26'", "w:val='32'") + "</w:p>" +
                    "<w:p><w:pPr><w:spacing w:after='240'/></w:pPr>" + r("Chuyển lời nói thành văn bản tự động · " + new Date().toLocaleString("vi-VN") + " · cần rà soát lại trước khi dùng chính thức", false, "64748B") + "</w:p>" +
                    cau.map(function (c) { return "<w:p><w:pPr><w:spacing w:after='80'/></w:pPr>" + r("[" + gio(c.bd) + "] ", true, "64748B") + r(c.chu) + "</w:p>"; }).join("");
            return root.sbJSZip().then(function (Z) {
                var z = new Z();
                z.file("[Content_Types].xml", "<?xml version='1.0' encoding='UTF-8' standalone='yes'?><Types xmlns='http://schemas.openxmlformats.org/package/2006/content-types'><Default Extension='rels' ContentType='application/vnd.openxmlformats-package.relationships+xml'/><Default Extension='xml' ContentType='application/xml'/><Override PartName='/word/document.xml' ContentType='application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml'/></Types>");
                z.file("_rels/.rels", "<?xml version='1.0' encoding='UTF-8' standalone='yes'?><Relationships xmlns='http://schemas.openxmlformats.org/package/2006/relationships'><Relationship Id='rId1' Type='http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument' Target='word/document.xml'/></Relationships>");
                z.file("word/document.xml", "<?xml version='1.0' encoding='UTF-8' standalone='yes'?><w:document xmlns:w='http://schemas.openxmlformats.org/wordprocessingml/2006/main'><w:body>" + than + "<w:sectPr><w:pgSz w:w='11906' w:h='16838'/><w:pgMar w:top='1134' w:right='1134' w:bottom='1134' w:left='1701' w:header='709' w:footer='709' w:gutter='0'/></w:sectPr></w:body></w:document>");
                return z.generateAsync({ type: "blob", mimeType: "application/vnd.openxmlformats-officedocument.wordprocessingml.document" });
            });
        }
        var phuDe = true;
        function vanBan() { return cau.map(function (c) { return "[" + gio(c.bd) + "] " + c.chu; }).join("\n"); }
        $el.on("click", "[data-m='chu'], [data-m='lai']", chay)
            .on("click", ".sxm-cau", function () { var c = cau[+this.getAttribute("data-c")]; if (!c) return; v.currentTime = c.bd; var p = v.play(); if (p && p.catch) p.catch(function () { }); })
            .on("click", "[data-m='chep']", function () { var t = vanBan(), b = this; (navigator.clipboard && root.isSecureContext ? navigator.clipboard.writeText(t) : Promise.reject()).catch(function () { var a = document.createElement("textarea"); a.value = t; document.body.appendChild(a); a.select(); document.execCommand("copy"); a.remove(); }).then(function () { $(b).html("<i class='fas fa-check' aria-hidden='true'></i>Đã chép"); setTimeout(function () { $(b).html("<i class='fas fa-copy' aria-hidden='true'></i>Chép"); }, 1500); }); })
            .on("click", "[data-m='taichu']", function () { taiTep(vanBan(), ".txt"); })
            .on("click", "[data-m='docx']", function () { var b = this; $(b).prop("disabled", true); docx().then(function (bl) { taiBlob(bl, ".docx"); }).catch(function () { taiTep(vanBan(), ".txt"); }).then(function () { $(b).prop("disabled", false); }); })
            .on("input", "[data-m='timchu']", function () { var t = this; clearTimeout(t._h); t._h = setTimeout(function () { timQ = boDau(t.value).trim(); timI = -1; veCau(); if (timKq.length) buocTim(1); }, 200); })
            .on("keydown", "[data-m='timchu']", function (e) { e.stopPropagation(); if (e.key === "Enter") { e.preventDefault(); buocTim(e.shiftKey ? -1 : 1); } else if (e.key === "Escape" && this.value) { e.preventDefault(); this.value = ""; timQ = ""; timI = -1; veCau(); } })
            .on("click", "[data-m='timtr']", function () { buocTim(-1); }).on("click", "[data-m='timsau']", function () { buocTim(1); })
            .on("click", "[data-m='srt']", function () { taiTep(srt(), ".srt"); })
            .on("click", "[data-m='phude']", function () { phuDe = !phuDe; $(this).attr("aria-pressed", String(phuDe)).toggleClass("is-bat", phuDe); if (!phuDe) $el.find("[data-m='pdchu']").prop("hidden", true); else $(v).trigger("timeupdate"); });
        $(v).on("timeupdate seeked", function () { if (!cau.length) return; var t = v.currentTime, j = -1; for (var i = 0; i < cau.length; i++) if (cau[i].bd <= t + .05) j = i;
            var $pd = $el.find("[data-m='pdchu']"); if ($pd.length) { var hien = phuDe && j >= 0 && t < ketThuc(j) + .3, chu = ""; if (hien) { var cs = cum(j); chu = cs[cs.length - 1].chu; for (var q = 0; q < cs.length; q++) if (t < cs[q].kt) { chu = cs[q].chu; break; } } $pd.prop("hidden", !hien); if (hien && $pd.text() !== chu) $pd.text(chu); } var $c = $t.find(".sxm-cau").removeClass("is-nay").eq(j); if (j >= 0) { $c.addClass("is-nay"); var ds = $t.find(".sxm-ds")[0], el = $c[0]; if (ds && el && (el.offsetTop < ds.scrollTop || el.offsetTop > ds.scrollTop + ds.clientHeight - 40)) ds.scrollTop = el.offsetTop - 20; } });
    }

    /* ===================== TRÌNH ĐỌC TỆP NÉN (06/12/2026) =====================
       nen($el, muc, o): muc = [{ duong, thu, ten, mr, co, nen?, ngay?, f (JSZip) }]; o = { ten, chiXem, loai(mr) → [l, nhãn, biểu tượng], dung(byte), moNen(m), tai(m) }.
       Hai khung: thư mục / danh sách (tìm, lối dẫn) + xem ngay tệp đang chọn; ‹ › hoặc phím mũi tên để ĐỌC LIÊN TỤC; âm thanh / video hết bài tự sang tệp kế.
       Điện thoại: một khung, chạm tệp → xem toàn khung, nút «Danh sách» để quay lại. */
    var VAN_THUAN = /^\.(txt|log|csv|json|xml|md|ini|cfg|conf|sql|html?|css|js|yml|yaml)$/i, TOI_DA = 200 * 1048576;
    function nen($el, muc, o) {
        if (root.sbNenGioiHan) TOI_DA = root.sbNenGioiHan().moiTep;   // 12/12: giới hạn cấu hình được (site.js sbNenGioiHan)
        /* 12/12/2026 — chủ dự án «mở ra và đọc hàng loạt trong file nén mà không cần tắt cửa sổ»:
           · mọi loại tệp xem NHÚNG ở khung phải (Word/Excel cũ, HEIC, thư… trước mở cửa sổ riêng) — ‹ › đọc tiếp ngay;
           · tệp nén lồng mở NGAY TRONG CÂY (thành thư mục, có ⤴ quay lại) — không chồng cửa sổ;
           · «Chọn nhiều»: tick tệp / thư mục / «Chọn hết» → «Đọc liên tục» các tệp đã chọn bằng ‹ › (qua mọi thư mục) hoặc «Tải .zip» một lần. */
        var el = khung($el, "nen", o, ""), thu = "", tim = "", chon = -1, ds = [], urlCu = null, hen, lan = 0, dz = o.dung || function (b) { return Math.round(b / 1024) + " KB"; };
        var chonNhieu = false, daChon = [], docChon = null, daMoNen = {}, capLong = root.sbNenGioiHan ? root.sbNenGioiHan().capLong : 3;
        var thuMuc = {};
        function ghiThu(t) { var p = String(t || "").split("/").filter(Boolean), d = ""; p.forEach(function (x) { var c = d; d += x + "/"; if (!(d in thuMuc)) thuMuc[d] = c; }); }
        muc.forEach(function (m) { ghiThu(m.thu); });
        function con_(d) { return Object.keys(thuMuc).filter(function (k) { return thuMuc[k] === d; }).sort(function (a, b) { return a.localeCompare(b, "vi", { numeric: true }); }); }
        if (!muc.some(function (m) { return m.thu === ""; }) && con_("").length === 1) thu = con_("")[0];   /* chỉ có một thư mục gốc → vào thẳng */
        function loai(m) { return VAN_THUAN.test(m.mr) ? ["txt", "Văn bản", "file-alt"] : o.loai(m.mr); }
        function anMuc(m) { return !!daMoNen[m.duong + "/"]; }   // tệp nén lồng đã mở → hiện thành thư mục
        function laChon(m) { return daChon.indexOf(m) >= 0; }
        function duoiThu(d) { return muc.filter(function (m) { return !anMuc(m) && m.thu.indexOf(d) === 0; }); }
        el("than").replaceWith("<div class='sxn' data-sx='than'><div class='sxn-trai'><div class='sxn-tim'><i class='fas fa-search' aria-hidden='true'></i><input type='search' data-n='tim' placeholder='Tìm tệp trong tệp nén…' aria-label='Tìm tệp trong tệp nén' autocomplete='off'>" +
            "<button type='button' class='sxn-nutchon' data-n='chon' aria-pressed='false' title='Chọn nhiều tệp để đọc liên tục hoặc tải một lần'><i class='fas fa-tasks' aria-hidden='true'></i><span>Chọn</span></button></div>" +
            "<nav class='sxn-loi' data-n='loi' aria-label='Thư mục'></nav><div class='sxn-ds' data-n='ds' role='listbox' tabindex='0' aria-label='Tệp trong tệp nén'></div>" +
            "<div class='sxn-chon' data-n='thanhchon' hidden><span class='sxn-dem' data-n='dem'></span><button type='button' data-n='chonhet'><i class='fas fa-check-double' aria-hidden='true'></i>Chọn hết</button>" +
            "<button type='button' class='is-chinh' data-n='docchon'><i class='fas fa-book-reader' aria-hidden='true'></i>Đọc liên tục</button>" +
            (o.taiNhieu ? "<button type='button' data-n='taichon'><i class='fas fa-file-archive' aria-hidden='true'></i>Tải .zip</button>" : "") +
            "<button type='button' data-n='bochon'><i class='fas fa-times' aria-hidden='true'></i>Bỏ chọn</button></div></div>" +
            "<div class='sxn-phai'><div class='sxn-dau'><button type='button' class='sxn-ve' data-n='ve' title='Về danh sách tệp' aria-label='Về danh sách tệp'><i class='fas fa-list-ul' aria-hidden='true'></i></button><div class='sxn-ten' data-n='ten'></div>" +
            "<button type='button' data-n='truoc' title='Tệp trước (←)' aria-label='Tệp trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button><span class='sxn-so' data-n='so'></span><button type='button' data-n='sau' title='Tệp sau (→)' aria-label='Tệp sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button>" +
            (o.chiXem ? "" : "<button type='button' data-n='tai' title='Tải riêng tệp này' aria-label='Tải riêng tệp này'><i class='fas fa-download' aria-hidden='true'></i></button>") + "</div><div class='sxn-xem' data-n='xem' tabindex='-1'></div></div></div>");
        var $q = function (k) { return $el.find("[data-n='" + k + "']"); };
        function veTT() {
            var hien = muc.filter(function (m) { return !anMuc(m); }), tongCo = hien.reduce(function (a, m) { return a + m.co; }, 0), tongNen = hien.reduce(function (a, m) { return a + (m.nen || 0); }, 0);
            el("tt").html("<b>" + hien.length.toLocaleString("vi-VN") + "</b> tệp · " + Object.keys(thuMuc).length + " thư mục · " + E(dz(tongCo)) + (tongNen && tongCo ? " · nén còn " + Math.max(1, Math.round(tongNen / tongCo * 100)) + "%" : "") + (o.chiXem ? " · chỉ xem" : ""));
        }
        veTT();
        function veChon() {
            $el.toggleClass("is-chon", chonNhieu); $q("chon").attr("aria-pressed", String(chonNhieu)).toggleClass("is-bat", chonNhieu);
            $q("thanhchon").prop("hidden", !chonNhieu && !daChon.length);
            $q("dem").html("Đã chọn <b>" + daChon.length + "</b>");
            $q("docchon").add($q("taichon")).add($q("bochon")).prop("disabled", !daChon.length);
            $q("chonhet").prop("hidden", !chonNhieu);
        }
        function hop(k, dc, ban) { return chonNhieu ? "<input type='checkbox' class='sxn-hop' " + k + (dc ? " checked" : "") + (ban ? " data-ban='1'" : "") + " aria-label='Chọn'>" : ""; }
        function veDs() {
            var q = boDau(tim).trim(), h = "";
            if (docChon) ds = docChon.slice();
            else if (q) ds = muc.filter(function (m) { return !anMuc(m) && boDau(m.duong).indexOf(q) >= 0; });
            else ds = muc.filter(function (m) { return m.thu === thu && !anMuc(m); });
            var cm = q || docChon ? [] : con_(thu);
            if (docChon) $q("loi").html("<span><i class='fas fa-book-reader' aria-hidden='true'></i> Đọc liên tục <b>" + ds.length + "</b> tệp đã chọn</span><button type='button' data-n='thoatdoc' title='Thôi đọc các tệp đã chọn'><i class='fas fa-times' aria-hidden='true'></i>Thôi</button>");
            else $q("loi").html(q ? "<span>Kết quả tìm: <b>" + ds.length + "</b> tệp</span>" : ["<button type='button' data-thu=''><i class='fas fa-home' aria-hidden='true'></i>" + E(o.ten) + "</button>"].concat(thu.split("/").filter(Boolean).map(function (x, i, a) { return "<i class='fas fa-chevron-right sxn-cach' aria-hidden='true'></i><button type='button' data-thu='" + E(a.slice(0, i + 1).join("/") + "/") + "'>" + E(x) + "</button>"; })).join(""));
            if (!q && !docChon && thu) h += "<div class='sxn-dong is-len' data-thu='" + E(thuMuc[thu]) + "' role='option'><i class='fas fa-level-up-alt' aria-hidden='true'></i><span><b>..</b><small>Thư mục cha</small></span></div>";
            cm.forEach(function (d) { var tep = duoiThu(d), dc = tep.length && tep.every(laChon); h += "<div class='sxn-dong is-thu' data-thu='" + E(d) + "' role='option'>" + hop("data-chonthu='" + E(d) + "'", dc) + "<i class='fas fa-" + (daMoNen[d] ? "file-archive" : "folder") + "' aria-hidden='true'></i><span><b>" + E(d.slice(thu.length, -1)) + "</b><small>" + tep.length + " tệp" + (daMoNen[d] ? " · tệp nén" : "") + "</small></span><i class='fas fa-chevron-right sxn-mui' aria-hidden='true'></i></div>"; });
            ds.forEach(function (m, i) { var l = loai(m); h += "<div class='sxn-dong" + (i === chon ? " is-chon" : "") + (laChon(m) ? " is-tick" : "") + "' data-i='" + i + "' role='option' aria-selected='" + (i === chon) + "' title='" + E(m.duong + (m.batThuong ? " — đường dẫn gốc bất thường («../» hoặc «/» đầu), đã đưa về trong gói" : "")) + "'>" + hop("data-chon='" + i + "'", laChon(m)) + "<i class='fas fa-" + l[2] + "' data-l='" + l[0] + "' aria-hidden='true'></i><span><b>" + (m.batThuong ? "<i class='fas fa-exclamation-triangle text-warning mr-1' aria-label='Đường dẫn bất thường'></i>" : "") + E(m.ten) + "</b><small>" + E(((q || docChon) && m.thu ? m.thu + " · " : "") + (dz(m.co) || "0 KB") + (m.ngay ? " · " + m.ngay.toLocaleDateString("vi-VN") : "")) + "</small></span></div>"; });
            $q("ds").html(h || "<p class='sxn-trong'>Không có tệp phù hợp.</p>");
            veChon();
        }
        function donUrl() { if (urlCu) { URL.revokeObjectURL(urlCu); urlCu = null; } }
        function donNhung($x) { $x.find(".xt").each(function () { var d = $(this).data("xtDong"); if (d) try { d(); } catch (e) { } }); }
        function ve(i, tuPhat) {
            if (!ds.length) return; chon = (i + ds.length) % ds.length; var m = ds[chon], l = loai(m), k = ++lan, $x = $q("xem");
            $q("ds").find(".sxn-dong[data-i]").removeClass("is-chon").attr("aria-selected", "false").filter("[data-i='" + chon + "']").addClass("is-chon").attr("aria-selected", "true").each(function () { if (this.scrollIntoView) this.scrollIntoView({ block: "nearest" }); });
            $q("ten").html("<i class='fas fa-" + l[2] + "' data-l='" + l[0] + "' aria-hidden='true'></i><span><b>" + E(m.ten) + "</b><small>" + E(l[1] + " · " + (dz(m.co) || "0 KB")) + "</small></span>");
            $q("so").text((chon + 1) + " / " + ds.length); $el.addClass("is-xem");
            $x.find("audio, video").each(function () { try { this.pause(); } catch (e) { } });
            donNhung($x);
            $x.off().empty().removeClass().addClass("sxn-xem").html("<p class='sxn-cho'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang giải nén…</p>");
            var the = function (t, nut) { $x.html("<div class='sxn-the'><i class='fas fa-" + l[2] + "' data-l='" + l[0] + "' aria-hidden='true'></i><b>" + E(m.ten) + "</b><small>" + E(t) + "</small>" + (nut || "") + "</div>"); };
            var nutTai = o.chiXem ? "" : "<button type='button' class='sxn-nut' data-n='tai'><i class='fas fa-download' aria-hidden='true'></i>Tải riêng tệp này</button>";
            if (m.co > TOI_DA) return the("Tệp quá lớn để giải nén trên trình duyệt (trên " + Math.round(TOI_DA / 1048576) + " MB).", nutTai);
            var office = loaiOf(m.mr);
            var docDuoc = /^\.zip$/i.test(m.mr) || (/^\.(rar|7z|tar|gz|tgz)$/i.test(m.mr) && !!root.WebAssembly);
            if (l[0] === "nen") return the(docDuoc ? ((m.cap || 0) + 1 > capLong ? "Tệp nén lồng quá " + capLong + " cấp — hãy tải về để mở." : "Tệp nén lồng bên trong — mở ngay trong danh sách này.") : "Định dạng nén này cần tải về để mở.", docDuoc && (m.cap || 0) + 1 <= capLong && (o.moNenTaiCho || o.moNen) ? "<button type='button' class='sxn-nut' data-n='monen'><i class='fas fa-folder-open' aria-hidden='true'></i>Mở tệp nén này</button>" : nutTai);
            if (!(l[0] === "anh" && !/^\.(heic|heif|tiff?)$/i.test(m.mr) || l[0] === "pdf" || l[0] === "txt" || l[0] === "tieng" || l[0] === "phim" || office) && o.moXem && o.xemDuoc && o.xemDuoc(m.mr)) {
                // 12/12: .doc/.xls/.ppt/.rtf/.odt, thư .eml/.msg, ảnh HEIC/TIFF… → trình xem tệp chung NHÚNG trong khung này (trước mở cửa sổ riêng phải tắt)
                $x.empty().addClass("is-nhung");
                return Promise.resolve(o.moXem(m, $x[0])).catch(function (e) { if (k === lan) the((e && e.message) || "Không giải nén được tệp này.", nutTai); });
            }
            if (!(l[0] === "anh" || l[0] === "pdf" || l[0] === "txt" || l[0] === "tieng" || l[0] === "phim" || office)) return the("Chưa xem trực tiếp được loại tệp này.", nutTai);
            m.f.async(office ? "arraybuffer" : l[0] === "txt" ? "uint8array" : "blob").then(function (b) {
                if (k !== lan) return; donUrl();
                if (office) { var $o = $("<div class='sxn-office'></div>"); $x.empty().append($o); return root.sbXemOffice.mo($o, b, { loai: office, ten: m.ten, chiXem: o.chiXem }).catch(function () { if (k !== lan) return; if (o.moXem) { $x.empty().addClass("is-nhung"); return Promise.resolve(o.moXem(m, $x[0])).catch(function () { if (k === lan) the("Không dựng được tệp này trên trình duyệt."); }); } the("Không dựng được tệp này trên trình duyệt."); }); }   // 12/12: lỗi dựng → máy chủ chuyển PDF, xem nhúng tại chỗ
                if (l[0] === "txt") { var t; try { t = new TextDecoder("utf-8", { fatal: true }).decode(b.subarray(0, 2 * 1048576)); } catch (e) { t = new TextDecoder("windows-1258").decode(b.subarray(0, 2 * 1048576)); } $x.addClass("is-chu").html("<pre></pre>").find("pre").text(t + (b.length > 2 * 1048576 ? "\n…(chỉ hiện 2 MB đầu)" : "")); return; }
                var mime = l[0] === "pdf" ? "application/pdf" : l[0] === "anh" && /\.svg$/i.test(m.mr) ? "image/svg+xml" : "", u = urlCu = URL.createObjectURL(mime ? new Blob([b], { type: mime }) : b);
                if (l[0] === "anh") $x.addClass("is-anh").html("<img alt='" + E(m.ten) + "' src='" + u + "'>");
                else if (l[0] === "pdf") {
                    var khungPdf = function () { if (k === lan) $x.html("<iframe title='" + E(m.ten) + "' src='" + u + "#view=FitH" + (o.chiXem ? "&toolbar=0" : "") + "'></iframe>"); };
                    if (!pdfTuVe() || !b.arrayBuffer) khungPdf();
                    else { var $pf = $("<div class='sxn-office'></div>"); $x.empty().append($pf); b.arrayBuffer().then(function (buf) { return pdf($pf, buf, { ten: m.ten, chiXem: o.chiXem }); }).then(function (g) { $pf.on("remove", function () { g.don(); }); }, khungPdf); }   // 06/12: điện thoại → pdf.js
                }
                else { var $m = $("<div></div>"); $x.empty().append($m); phat($m, u, { loai: l[0], ten: m.ten, chiXem: o.chiXem, tuPhat: tuPhat, sau: function () { var j = chon + 1; while (j < ds.length && !/^(tieng|phim)$/.test(loai(ds[j])[0])) j++; if (j < ds.length) ve(j, true); } }); }
            }).catch(function (e) { if (k === lan) the(e && /MB|zip bomb|giới hạn/.test(e.message) ? e.message : "Không giải nén được tệp này (tệp hỏng hoặc có mật khẩu).", e && /MB|giới hạn/.test(e.message) ? nutTai : ""); });   // 12/12: báo lý do giới hạn
        }
        function loaiOf(mr) { return /^\.(xlsx|xlsm)$/i.test(mr) ? "excel" : /^\.docx$/i.test(mr) ? "word" : /^\.pptx$/i.test(mr) ? "slide" : null; }
        function hoan(i) { clearTimeout(hen); chon = i; $q("ds").find(".sxn-dong[data-i]").removeClass("is-chon").filter("[data-i='" + i + "']").addClass("is-chon").each(function () { if (this.scrollIntoView) this.scrollIntoView({ block: "nearest" }); }); hen = setTimeout(function () { ve(i); }, 180); }
        function vaoThu(d) { thu = d; tim = ""; $q("tim").val(""); docChon = null; chon = -1; veDs(); if (ds.length && root.innerWidth >= 768) ve(0); }
        // 12/12: mở tệp nén lồng ngay trong cây — ghép danh sách tệp con vào «<tên tệp nén>/», giữ cấp lồng để giới hạn
        function moNenTaiCho(m) {
            var pre = m.duong + "/", cap = (m.cap || 0) + 1, $x = $q("xem"), k = ++lan;
            if (daMoNen[pre]) return vaoThu(pre);
            if (cap > capLong) return;
            if (!o.moNenTaiCho) return o.moNen && o.moNen(m);
            $x.html("<p class='sxn-cho'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang mở tệp nén lồng…</p>");
            o.moNenTaiCho(m, $x).then(function (con) {
                con.forEach(function (c) { c.duong = pre + c.duong; c.thu = pre + c.thu; c.cap = cap; muc.push(c); ghiThu(c.thu); });
                ghiThu(pre); daMoNen[pre] = true;
                muc.sort(function (a, b) { return a.duong.localeCompare(b.duong, "vi", { numeric: true }); });
                veTT(); vaoThu(pre);
                if (!con.length && k === lan) $x.html("<div class='sxn-the'><i class='fas fa-file-archive' aria-hidden='true'></i><b>" + E(m.ten) + "</b><small>Tệp nén rỗng.</small></div>");
            }, function (e) {
                if (k !== lan) return;
                $x.html("<div class='sxn-the'><i class='fas fa-file-archive' aria-hidden='true'></i><b>" + E(m.ten) + "</b><small>" + E("Không mở được tệp nén lồng" + (e && /password|encrypt|passphrase/i.test(String(e.message)) ? " (có mật khẩu)" : e && /MB|zip bomb|giới hạn/.test(e.message) ? " — " + e.message : "") + ".") + "</small>" + (o.chiXem ? "" : "<button type='button' class='sxn-nut' data-n='tai'><i class='fas fa-download' aria-hidden='true'></i>Tải riêng tệp này</button>") + "</div>");
            });
        }
        function boChonTep(ls, bat) { ls.forEach(function (m) { var j = daChon.indexOf(m); if (bat && j < 0) daChon.push(m); else if (!bat && j >= 0) daChon.splice(j, 1); }); }
        $el.on("click.sx", ".sxn-hop", function (e) {   // 12/12: tick chọn — không mở tệp / thư mục
            e.stopPropagation();
            var t = this.getAttribute("data-chon"), d = this.getAttribute("data-chonthu");
            if (t !== null && ds[+t]) boChonTep([ds[+t]], this.checked); else if (d !== null) boChonTep(duoiThu(d), this.checked);
            var c = $q("ds").scrollTop(); veDs(); $q("ds").scrollTop(c);
        })
            .on("click.sx", "[data-thu]", function () { vaoThu(this.getAttribute("data-thu")); })
            .on("click.sx", ".sxn-dong[data-i]", function () { ve(+this.getAttribute("data-i")); })
            .on("input.sx", "[data-n='tim']", function () { var t = this.value; clearTimeout(hen); hen = setTimeout(function () { tim = t; docChon = null; chon = -1; veDs(); }, 150); })
            .on("click.sx", "[data-n='truoc']", function () { ve(chon - 1); }).on("click.sx", "[data-n='sau']", function () { ve(chon + 1); })
            .on("click.sx", "[data-n='ve']", function () { $el.removeClass("is-xem"); $q("xem").find("audio, video").each(function () { try { this.pause(); } catch (e) { } }); })
            .on("click.sx", "[data-n='tai']", function () { if (chon >= 0 && o.tai) o.tai(ds[chon]); })
            .on("click.sx", "[data-n='monen']", function () { if (chon >= 0) moNenTaiCho(ds[chon]); })
            .on("click.sx", "[data-n='moxem']", function () { if (chon >= 0 && o.moXem) o.moXem(ds[chon]); })
            .on("click.sx", "[data-n='chon']", function () { chonNhieu = !chonNhieu; if (chonNhieu) docChon = null; veDs(); })
            .on("click.sx", "[data-n='chonhet']", function () { var ls = tim ? ds : duoiThu(thu), bat = !(ls.length && ls.every(laChon)); boChonTep(ls, bat); veDs(); })
            .on("click.sx", "[data-n='bochon']", function () { daChon = []; if (docChon) docChon = null; veDs(); })
            .on("click.sx", "[data-n='docchon']", function () {   // đọc liên tục các tệp đã chọn (mọi thư mục) bằng ‹ ›
                if (!daChon.length) return;
                docChon = daChon.slice().sort(function (a, b) { return a.duong.localeCompare(b.duong, "vi", { numeric: true }); });
                chonNhieu = false; tim = ""; $q("tim").val(""); chon = -1; veDs(); ve(0);
            })
            .on("click.sx", "[data-n='thoatdoc']", function () { docChon = null; chon = -1; veDs(); })
            .on("click.sx", "[data-n='taichon']", function () {
                if (!daChon.length || !o.taiNhieu) return; var b = this, $b = $(b).prop("disabled", true).addClass("is-dang");
                Promise.resolve(o.taiNhieu(daChon.slice().sort(function (a, c) { return a.duong.localeCompare(c.duong, "vi", { numeric: true }); }), String(o.ten || "tep").replace(/\.[^.]+$/, "") + "-da-chon"))
                    .catch(function (e) { (root.showErrorNotify || alert)((e && e.message) || "Không tải được các tệp đã chọn."); })
                    .then(function () { $b.prop("disabled", false).removeClass("is-dang"); });
            })
            .on("keydown.sx", "[data-n='ds']", function (e) {
                var d = e.key === "ArrowDown" ? 1 : e.key === "ArrowUp" ? -1 : 0;
                if (d) { e.preventDefault(); e.stopPropagation(); if (ds.length) hoan(Math.max(0, Math.min(ds.length - 1, chon + d))); return; }
                if (e.key === " " && chonNhieu && chon >= 0 && ds[chon]) { e.preventDefault(); boChonTep([ds[chon]], !laChon(ds[chon])); veDs(); return; }   // Space = tick khi đang chọn nhiều
                if (e.key === "Enter" && chon >= 0) { e.preventDefault(); ve(chon); } else if (e.key === "Backspace" && thu && !tim && !docChon) { e.preventDefault(); thu = thuMuc[thu]; chon = -1; veDs(); }
            })
            .on("keydown.sx", ".sxn-phai", function (e) {
                if ($(e.target).is("input, select, textarea") || $(e.target).closest(".sx-than, .sxe-luoi, .sxp-chinh, .sxw-ml, .xt-xlsx").length) return;
                if (e.key === "ArrowRight" || e.key === "PageDown") { e.preventDefault(); e.stopPropagation(); ve(chon + 1); } else if (e.key === "ArrowLeft" || e.key === "PageUp") { e.preventDefault(); e.stopPropagation(); ve(chon - 1); }
            })
            .on("remove", function () { donUrl(); donNhung($q("xem")); });
        veDs(); if (ds.length && root.innerWidth >= 768) ve(0); else $q("xem").html("<div class='sxn-the'><i class='fas fa-hand-pointer' aria-hidden='true'></i><b>Chọn một tệp để xem</b><small>Dùng ‹ › hoặc phím mũi tên để đọc liên tục · «Chọn» để đọc / tải nhiều tệp</small></div>");
        return Promise.resolve(true);
    }

    root.sbXemOffice = {
        phat: phat,
        trangDau: trangDau,
        nen: nen,
        mo: function ($el, buf, o) {
            o = o || {}; var f = o.loai === "excel" ? excel : o.loai === "word" ? word : o.loai === "slide" ? slide : o.loai === "pdf" ? pdf : null;
            if (!f) return Promise.reject(new Error("Loại tệp chưa hỗ trợ"));
            return f($el, buf, o).then(function (g) { $el.on("remove", function () { g.don(); }); $el.data("sxGoi", g); return true; });
        },
        loai: function (moRong) { var m = String(moRong || "").toLowerCase(); return /^\.(xlsx|xlsm)$/.test(m) ? "excel" : m === ".docx" ? "word" : m === ".pptx" ? "slide" : null; }
    };
})(window, jQuery);
