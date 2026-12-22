/* =====================================================================
   GHIM CỘT TRÁI "KHÔNG GIAN LÀM VIỆC" Ở ĐẦU MÀN HÌNH KHI CUỘN
   - Cột #wmSidebarCol (col-*) giữ nguyên chỗ trong .row, chỉ card #wmSidebar được ghim
   - Hoạt động cả khi trang cuộn bằng window hoặc bằng khung nội dung (AdminLTE)
   ===================================================================== */
(function () {
    "use strict";
    var root = document.getElementById("wmRefinedView");
    var col = document.getElementById("wmSidebarCol");
    var card = document.getElementById("wmSidebar");
    var layout = document.getElementById("wmMainLayout");
    if (!root || !col || !card || !layout) return;

    var pinned = false, ticking = false;
    var props = ["position", "top", "left", "width"];

    function gap() {
        var v = parseFloat(getComputedStyle(root).getPropertyValue("--sticky-top"));
        return isFinite(v) ? v : 16;
    }

    function scrollParent(el) {
        for (var p = el.parentElement; p && p !== document.body && p !== document.documentElement; p = p.parentElement) {
            var oy = getComputedStyle(p).overflowY;
            if ((oy === "auto" || oy === "scroll" || oy === "overlay") && p.scrollHeight > p.clientHeight + 1) return p;
        }
        return null;
    }

    function unpin() {
        if (!pinned) return;
        props.forEach(function (k) { card.style.removeProperty(k); });
        pinned = false;
    }

    /* =====================================================================
       CHIỀU CAO: cột trái (cây) và lưới công việc luôn cao bằng nhau
       - Chiều cao chung H = từ mép ghim trên cùng tới đáy màn hình, chừa 31px (ổn định, không đổi khi cuộn).
       - Lưới tối thiểu 443px → H tối thiểu = 443 + tiêu đề thẻ Công việc.
       - Card Công việc (tiêu đề + lưới) cao đúng H = card cây; cây tự cuộn bên trong.
       - Màn hình nhỏ (< lg): hai cột xếp dọc → bỏ chiều cao cố định, lưới chỉ giữ tối thiểu 443px.
       ===================================================================== */
    var GRID_MIN = 443, lastH = 0, lastGridH = 0;
    function taskHeader() { return document.querySelector("#wmTasksSection > .card-header"); }
    function sharedHeight() {
        /* 03/12/2026: như QuanLyTamUng — bố cục lấp đầy (layout-2.js đang bật): chiều cao = từ VỊ TRÍ THẬT của thẻ Công việc
           tới đáy vùng nhìn của khung cuộn (không cuộn trang), tối thiểu 220px; trước đây tính từ đỉnh màn hình + tối thiểu 413px → trang tràn. */
        var fitSc = document.documentElement.hasAttribute("data-fit-content") && document.querySelector("[data-fit-scroll]");
        var tasks = document.getElementById("wmTasksSection");
        if (fitSc && tasks) {
            var pb = parseFloat(getComputedStyle(fitSc).paddingBottom) || 0;
            var day = fitSc.getBoundingClientRect().bottom - pb, dinh = tasks.getBoundingClientRect().top + fitSc.scrollTop;
            var mb = parseFloat(getComputedStyle(tasks).marginBottom) || 0;
            // cộng đệm / viền / lề DƯỚI của các khung bọc ngoài (vd #wmRefinedView chừa ~92px cho nút «+» nổi)
            for (var n = tasks.parentElement; n && n !== fitSc; n = n.parentElement) {
                var cs = getComputedStyle(n);
                mb += (parseFloat(cs.paddingBottom) || 0) + (parseFloat(cs.borderBottomWidth) || 0) + (parseFloat(cs.marginBottom) || 0);
            }
            return Math.max(220, Math.round(day - dinh - mb - 4));
        }
        var sp = scrollParent(layout);
        var topEdge = (sp ? Math.max(sp.getBoundingClientRect().top, 0) : 0) + gap();
        var head = taskHeader(), headH = head ? head.offsetHeight : 0;
        return Math.max(GRID_MIN + headH + 2, Math.round(window.innerHeight - topEdge - 31));
    }
    function sizeGrid(gridH) {
        var el = document.getElementById("gridData");
        var grid = window.jQuery && jQuery(el).data("kendoGrid");
        /* So với chiều cao thật: script khác đổi chiều cao lưới thì đặt lại cho bằng cột trái. */
        if (!el || (gridH === lastGridH && (!gridH || el.style.height === gridH + "px"))) return;
        lastGridH = gridH;
        if (gridH) { el.style.setProperty("height", gridH + "px"); el.style.setProperty("--wm-bang-cao", gridH + "px"); el.style.removeProperty("min-height"); }
        else { el.style.removeProperty("height"); el.style.removeProperty("--wm-bang-cao"); el.style.setProperty("min-height", GRID_MIN + "px"); }
        if (grid) grid.resize(true);
    }
    function fitHeight() {
        if (window.matchMedia("(max-width: 991.98px)").matches) {
            card.style.removeProperty("height"); card.style.removeProperty("max-height");
            lastH = 0; sizeGrid(0);
            return;
        }
        var H = sharedHeight();
        /* 04/12/2026: lưới công việc tối thiểu 443px CẢ KHI lấp đầy màn hình (trước 160px → màn Phân việc có phần lọc dày bị ngắn còn ~1 dòng).
           Phần đầu dày quá thì trang cuộn, lưới vẫn giữ 443px; cột trái cao theo cho bằng nhau. */
        var sec0 = document.getElementById("wmTasksSection"), g0 = document.getElementById("gridData");
        var thua0 = sec0 && g0 && g0.offsetHeight ? sec0.offsetHeight - g0.offsetHeight : 0;
        if (thua0 > 0) H = Math.max(H, GRID_MIN + thua0);
        if (H !== lastH) {
            lastH = H;
            card.style.setProperty("height", H + "px");
            card.style.setProperty("max-height", H + "px");
            if (window.wmGanttCao) setTimeout(window.wmGanttCao, 0);
        }
        var head = taskHeader(), headH = head ? head.offsetHeight : 0;
        /* 01/12/2026: đo PHẦN THỪA thật của card Công việc (tiêu đề + thanh tiến độ + đệm + viền…) thay cho "tiêu đề + 2px"
           → card Công việc (bảng dữ liệu) luôn cao ĐÚNG bằng cột trái, không lệch ~90px như trước. */
        var sec = document.getElementById("wmTasksSection"), g = document.getElementById("gridData");
        var thua = sec && g && g.offsetHeight ? sec.offsetHeight - g.offsetHeight : headH + 2;
        var toiThieu = GRID_MIN;   // 04/12/2026: luôn ≥ 443px (03/12 từng hạ còn 160px khi lấp đầy → danh sách bị ngắn)
        sizeGrid(Math.max(toiThieu, H - thua));
        if (sec && g && Math.abs(sec.offsetHeight - card.offsetHeight) > 1 && sec.offsetHeight - g.offsetHeight !== thua) { lastGridH = 0; sizeGrid(Math.max(toiThieu, H - (sec.offsetHeight - g.offsetHeight))); }
    }
    window.wmTaskBodyHeight = function () { var head = taskHeader(); return window.matchMedia("(max-width: 991.98px)").matches ? 0 : Math.max(GRID_MIN, (card.offsetHeight || sharedHeight()) - (head ? head.offsetHeight : 0) - 2); };
    window.wmSyncLayoutHeight = function () { lastH = 0; lastGridH = 0; fitHeight(); };

    function update() {
        ticking = false;
        if (window.matchMedia("(max-width: 991.98px)").matches || !col.getClientRects().length) { unpin(); fitHeight(); return; }
        var sp = scrollParent(layout);
        var top = (sp ? Math.max(sp.getBoundingClientRect().top, 0) : 0) + gap();
        var rect = col.getBoundingClientRect();
        if (rect.top >= top) { unpin(); fitHeight(); return; }
        var cs = getComputedStyle(col);
        var padL = parseFloat(cs.paddingLeft) || 0, padR = parseFloat(cs.paddingRight) || 0;
        var t = Math.min(top, layout.getBoundingClientRect().bottom - card.offsetHeight - 16);
        card.style.setProperty("position", "fixed", "important");
        card.style.setProperty("top", t + "px", "important");
        card.style.setProperty("left", (rect.left + padL) + "px", "important");
        card.style.setProperty("width", (rect.width - padL - padR) + "px", "important");
        fitHeight();
        pinned = true;
    }

    function schedule() { if (!ticking) { ticking = true; requestAnimationFrame(update); } }
    function refresh() { unpin(); schedule(); }

    /* tiêu đề card Công việc xuống dòng / thanh tiến độ hiện-ẩn / cột trái đổi cỡ → đo lại để hai cột luôn bằng nhau */
    if (window.ResizeObserver) { var henDo; var ro = new ResizeObserver(function () { clearTimeout(henDo); henDo = setTimeout(function () { lastGridH = 0; fitHeight(); }, 80); });
        [taskHeader(), card, document.getElementById("wmGridProgress")].forEach(function (e) { if (e) ro.observe(e); }); }
    document.addEventListener("scroll", schedule, { passive: true, capture: true });
    window.addEventListener("resize", refresh);
    if (window.MutationObserver) new MutationObserver(function () { setTimeout(refresh, 60); }).observe(root, { attributes: true, attributeFilter: ["data-sidebar", "class"] });
    schedule();
})();
