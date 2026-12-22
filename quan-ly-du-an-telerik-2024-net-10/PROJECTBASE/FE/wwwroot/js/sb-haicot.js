/* sb-haicot.js (08/12/2026) — BỐ CỤC HAI CỘT CO GIÃN dùng chung cho module «Chấm công – Sản lượng».
 *
 * Mục đích: màn có thanh lọc (.sbcl-loc, chứa dropdown Dự án) + bảng dữ liệu (.k-grid) nằm trong cùng
 * một .card → gói lại thành HAI cột cạnh nhau: CỘT TRÁI «Dự án» (thanh lọc) | CỘT PHẢI «Dữ liệu chi tiết»
 * (bảng), có thanh kéo ở giữa để co giãn. Nhớ độ rộng theo từng màn (localStorage).
 *
 * KHÔNG ĐỤC PHÁ: chỉ DI CHUYỂN node sẵn có (an toàn với Kendo Grid đã khởi tạo), không tạo lại widget.
 * Kích hoạt opt-in: chỉ xử lý phần tử nằm trong [data-haicot]. Không thấy đúng cấu trúc → không làm gì.
 * Điện thoại (≤767.98px): tự xếp dọc, ẩn thanh kéo.
 */
(function (w, d) {
    "use strict";
    if (w.SBHaiCot) return;

    var MIN = 180;      // px tối thiểu cột trái
    var RONG_MD = 300;  // px mặc định cột trái

    function css() {
        if (d.getElementById("shc-css")) return;
        var s = d.createElement("style");
        s.id = "shc-css";
        s.textContent = [
            ".shc{display:flex;align-items:stretch;width:100%;min-height:0}",
            ".shc-l{flex:0 0 auto;width:300px;min-width:" + MIN + "px;max-width:62%;display:flex;flex-direction:column;min-height:0}",
            ".shc-r{flex:1 1 0;min-width:0;display:flex;flex-direction:column;min-height:0}",
            ".shc-hd{flex:0 0 auto;display:flex;align-items:center;gap:7px;font-size:12px;font-weight:700;letter-spacing:.2px;text-transform:uppercase;color:var(--font-color,#333);opacity:.72;padding:7px 11px 6px;border-bottom:1px solid var(--border-color,#e6e6e6)}",
            ".shc-hd i{opacity:.8}",
            ".shc-bd{flex:1 1 auto;min-height:0;display:flex;flex-direction:column}",
            ".shc-l .shc-bd{overflow:auto}",
            ".shc-r .shc-bd{overflow:hidden}",
            /* thanh kéo giữa hai cột */
            ".shc-gt{flex:0 0 10px;align-self:stretch;cursor:col-resize;position:relative;touch-action:none;user-select:none}",
            ".shc-gt::before{content:'';position:absolute;left:50%;top:0;bottom:0;width:1px;transform:translateX(-50%);background:var(--border-color,#e0e0e0);transition:width .1s,background .1s}",
            ".shc-gt::after{content:'';position:absolute;left:50%;top:50%;width:4px;height:34px;transform:translate(-50%,-50%);border-radius:3px;background:var(--border-color,#d4d4d4);opacity:0;transition:opacity .12s}",
            ".shc-gt:hover::before,.shc-gt.shc-keo::before{width:3px;background:var(--primary-color,#1769aa)}",
            ".shc-gt:hover::after,.shc-gt.shc-keo::after{opacity:.9;background:var(--primary-color,#1769aa)}",
            /* cột trái: thanh lọc xếp dọc dù màn rộng (media cũ theo viewport không bắt được pane hẹp) */
            ".shc-l .sbcl-loc{padding:10px !important}",
            /* mỗi bộ lọc 1 dòng, nhưng ô NGÀY + các nút nhỏ (trước/sau/tìm) CÙNG MỘT HÀNG cho gọn */
            ".shc-l .sbcl-loc .form-row{flex-flow:row wrap !important;align-items:flex-end !important;gap:8px !important}",
            ".shc-l .sbcl-loc .form-row>.form-group{flex:1 1 100% !important;width:auto !important;max-width:none !important;min-width:0 !important;margin:0 !important}",
            ".shc-l .sbcl-loc .form-row>.form-group>label{position:static !important;width:auto !important;height:auto !important;clip:auto !important;overflow:visible !important;display:block;font-size:12px;font-weight:600;margin:0 0 3px;color:var(--font-color,#333);opacity:.85}",
            ".shc-l .sbcl-loc .form-row>.form-group.sbcl-ngay{flex:1 1 120px !important;min-width:110px}",
            ".shc-l .sbcl-loc .form-row>.form-group.sbcl-nut{flex:0 0 auto !important;align-self:flex-end}",
            ".shc-l .sbcl-loc .form-row>.form-group.sbcl-nut .btn{width:auto !important;min-width:44px}",
            /* 08/12/2026 (chủ dự án): bỏ nút «Chấm công dự án» (.b12-mo) + «Chấm công nhanh · QR» (.cn-mo) trong các bước (chỉ trang data-haicot nạp CSS này) */
            ".b12-mo,.cn-mo{display:none !important}",
            /* 08/12/2026: BỐ TRÍ ĐỀU thanh công cụ các bước — nút trắng chữ màu, cao/cách đều (chỉ trang data-haicot) */
            ".sbcl .k-grid-toolbar{row-gap:8px}",
            ".sbcl .k-grid-toolbar .d-flex{gap:8px;align-items:center}",
            ".sbcl .k-grid-toolbar .btn{height:41px;min-height:41px;display:inline-flex;align-items:center;justify-content:center;gap:6px;white-space:nowrap;border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff) !important;border:1px solid var(--border-color,#e2e7ee) !important;color:var(--primary-color,#1769aa) !important;box-shadow:none !important}",
            ".sbcl .k-grid-toolbar .btn:hover{background:var(--bg-color,#f3f6fa) !important;border-color:var(--primary-color,#1769aa) !important;color:var(--primary-color,#1769aa) !important}",
            /* khung tổng cao đầy: để layout-2 canDay tính bảng phải */
            "[data-haicot] .shc{flex:1 1 auto}",
            "@media (max-width:767.98px){",
            "  .shc{flex-direction:column}",
            "  .shc-l{width:auto !important;max-width:none !important;flex:0 0 auto}",
            "  .shc-l .sbcl-loc .form-row{flex-direction:row !important;flex-wrap:wrap !important}",
            "  .shc-l .sbcl-loc .form-row>.form-group>label{position:absolute !important;width:1px !important;height:1px !important;overflow:hidden !important;clip:rect(0 0 0 0) !important}",
            "  .shc-gt{display:none !important}",
            "  .shc-hd{display:none !important}",
            "}"
        ].join("");
        d.head.appendChild(s);
    }

    function gridResize(root) {
        try {
            var $ = w.jQuery, kendo = w.kendo;
            if (!$ || !kendo) return;
            $(root).find(".k-grid").each(function () {
                var g = $(this).data("kendoGrid");
                if (g && typeof g.resize === "function") g.resize(true);
            });
        } catch (e) { }
    }

    function keo(gt, lpane, shc, key) {
        var dang = false, x0 = 0, w0 = 0;
        function xuong(e) {
            dang = true; x0 = (e.touches ? e.touches[0].clientX : e.clientX);
            w0 = lpane.offsetWidth; gt.classList.add("shc-keo");
            try { if (e.pointerId != null && gt.setPointerCapture) gt.setPointerCapture(e.pointerId); } catch (_) { }
            d.body.style.userSelect = "none"; d.body.style.cursor = "col-resize";
            e.preventDefault();
        }
        function di(e) {
            if (!dang) return;
            var cx = (e.touches ? e.touches[0].clientX : e.clientX);
            var max = Math.max(MIN, Math.round(shc.clientWidth * 0.62));
            var nw = Math.min(max, Math.max(MIN, w0 + (cx - x0)));
            lpane.style.width = nw + "px";
            e.preventDefault();
        }
        function len() {
            if (!dang) return;
            dang = false; gt.classList.remove("shc-keo");
            d.body.style.userSelect = ""; d.body.style.cursor = "";
            try { w.localStorage.setItem(key, String(lpane.offsetWidth)); } catch (_) { }
            gridResize(shc);
        }
        if (w.PointerEvent) {
            gt.addEventListener("pointerdown", xuong);
            gt.addEventListener("pointermove", di);
            gt.addEventListener("pointerup", len);
            gt.addEventListener("pointercancel", len);
        } else {
            gt.addEventListener("mousedown", xuong);
            d.addEventListener("mousemove", di);
            d.addEventListener("mouseup", len);
            gt.addEventListener("touchstart", xuong, { passive: false });
            gt.addEventListener("touchmove", di, { passive: false });
            gt.addEventListener("touchend", len);
        }
        // nút gạt tổ hợp phím (trái/phải) khi focus
        gt.tabIndex = 0; gt.setAttribute("role", "separator"); gt.setAttribute("aria-label", "Kéo đổi độ rộng cột");
        gt.addEventListener("keydown", function (e) {
            var b = e.key === "ArrowLeft" ? -24 : e.key === "ArrowRight" ? 24 : 0;
            if (!b) return;
            var max = Math.max(MIN, Math.round(shc.clientWidth * 0.62));
            lpane.style.width = Math.min(max, Math.max(MIN, lpane.offsetWidth + b)) + "px";
            try { w.localStorage.setItem(key, String(lpane.offsetWidth)); } catch (_) { }
            gridResize(shc); e.preventDefault();
        });
    }

    // Gói .sbcl-loc + phần còn lại trong .card thành hai cột
    function ap(section) {
        if (!section || section.__shc) return false;
        var loc = section.querySelector(".sbcl-loc");
        if (!loc) return false;
        var card = loc.closest(".card") || loc.parentNode;
        if (!card) return false;
        // phần phải = mọi node anh em sau .sbcl-loc trong card (thường .table-responsive chứa grid)
        var phai = [], n = loc.nextSibling;
        while (n) { phai.push(n); n = n.nextSibling; }
        var coGrid = phai.some(function (e) { return e.nodeType === 1 && (e.classList && (e.classList.contains("table-responsive") || e.querySelector)); });
        if (!phai.length || !coGrid) return false;
        // phải có grid thật đã dựng mới gói (chờ Kendo xong)
        var hasGrid = card.querySelector(".k-grid");
        if (!hasGrid) return false;

        section.__shc = true;
        css();

        var tieuDeL = (section.getAttribute("data-haicot-trai") || "Dự án");
        var tieuDeR = (section.getAttribute("data-haicot-phai") || "Dữ liệu chi tiết");

        var shc = d.createElement("div"); shc.className = "shc";
        var L = d.createElement("div"); L.className = "shc-l";
        var R = d.createElement("div"); R.className = "shc-r";
        var gt = d.createElement("div"); gt.className = "shc-gt";
        var Lhd = d.createElement("div"); Lhd.className = "shc-hd"; Lhd.innerHTML = "<i class='fas fa-filter'></i>" + esc(tieuDeL);
        var Rhd = d.createElement("div"); Rhd.className = "shc-hd"; Rhd.innerHTML = "<i class='fas fa-table'></i>" + esc(tieuDeR);
        var Lbd = d.createElement("div"); Lbd.className = "shc-bd";
        var Rbd = d.createElement("div"); Rbd.className = "shc-bd";

        // đặt khung vào card đúng chỗ .sbcl-loc
        card.insertBefore(shc, loc);
        Lbd.appendChild(loc);                 // chuyển thanh lọc sang cột trái
        phai.forEach(function (e) { Rbd.appendChild(e); }); // chuyển phần còn lại sang cột phải
        L.appendChild(Lhd); L.appendChild(Lbd);
        R.appendChild(Rhd); R.appendChild(Rbd);
        shc.appendChild(L); shc.appendChild(gt); shc.appendChild(R);

        // khôi phục độ rộng đã nhớ
        var key = "shc:" + (w.location ? w.location.pathname : "x");
        var luu = 0; try { luu = parseInt(w.localStorage.getItem(key), 10) || 0; } catch (_) { }
        if (luu >= MIN) L.style.width = luu + "px"; else L.style.width = RONG_MD + "px";

        keo(gt, L, shc, key);
        gridResize(shc);
        // để layout-2 canDay tính lại chiều cao bảng ở vị trí mới (bảng giờ nằm dưới tiêu đề cột)
        try { w.dispatchEvent(new Event("resize")); } catch (_) { }
        setTimeout(function () { gridResize(shc); try { w.dispatchEvent(new Event("resize")); } catch (_) { } }, 220);
        return true;
    }

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); }

    function quet() {
        var ds = d.querySelectorAll("[data-haicot]");
        var xong = true;
        for (var i = 0; i < ds.length; i++) { if (!ds[i].__shc) { if (!ap(ds[i])) xong = false; } }
        return xong;
    }

    // chờ Kendo dựng grid: thử lại vài lần
    function khoiDong() {
        if (!d.querySelector("[data-haicot]")) return; // không có → thôi
        css();
        var lan = 0;
        (function thu() {
            if (quet()) return;
            if (++lan > 40) return; // ~8s
            setTimeout(thu, 200);
        })();
    }

    w.SBHaiCot = { ap: ap, quet: quet };

    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", khoiDong);
    else khoiDong();
    w.addEventListener("load", khoiDong);
})(window, document);
