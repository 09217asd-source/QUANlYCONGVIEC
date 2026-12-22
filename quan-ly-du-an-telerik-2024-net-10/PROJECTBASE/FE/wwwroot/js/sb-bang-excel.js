/* sb-bang-excel.js (03/12/2026) — NGUYÊN TẮC: bảng liên quan TÀI CHÍNH trình bày giống Excel (nạp trong _Layout, tự áp)
   CHỈ bảng TÀI CHÍNH: table.dcp-bang (Đối chiếu chi phí), table.sbpl-t (P&L), table[data-sbx] + lưới Kendo trên màn tài chính (phiếu thu/chi, đề nghị TT,
   tạm ứng, chi phí dự án, kế toán, hoá đơn). Chức năng khác (lương, nhân sự…) KHÔNG áp. Điều hành / Tài chính dự án dùng bảng sửa kiểu Excel riêng có sẵn.
   - Lưới ô mảnh, hàng chữ cột A B C… + tiêu đề cột đứng yên khi cuộn; số căn phải, cùng độ rộng chữ số; số âm màu đỏ.
   - Chọn ô: bấm / kéo / Shift+bấm chọn vùng; phím mũi tên di chuyển (Shift + mũi tên mở rộng vùng).
   - Thanh trạng thái dưới bảng: Đếm · Tổng · Trung bình · Nhỏ nhất · Lớn nhất của vùng chọn (như thanh trạng thái Excel).
   - Ctrl/⌘ + C: sao chép vùng chọn dạng cột-tab (dán thẳng vào Excel); nút «Sao chép bảng», «Xuất Excel».
   - Không đổi cấu trúc cột của bảng gốc (không chèn ô) → CSS/JS của từng màn vẫn đúng; bảng vẽ lại thì tự áp lại.
   - Không chặn liên kết / nút / ô nhập trong bảng. Màu theo theme-*; icon không nền. */
(function () {
    "use strict";
    if (window.sbBangExcel) return;
    // CHỈ bảng TÀI CHÍNH (người dùng 03/12: chức năng khác giữ nguyên). Điều hành (.dhx) và Tài chính dự án (.tcdb) đã có bảng sửa kiểu Excel riêng → không áp.
    var CHON = "table.dcp-bang, table.sbpl-t, table[data-sbx]";
    // màn tài chính có lưới Kendo (phiếu thu/chi, đề nghị TT, tạm ứng, chi phí dự án, kế toán, hoá đơn…) → áp cho bảng dữ liệu của lưới
    var MAN_TC = /^\/(QuanLyChi|QuanLyThu|QuanLyDeNghiThanhToan|QuanLyTamUng|QuanLyThanhToanTamUng|ChiPhiDuAn|KeHoachChiPhi|GhiNhanChiPhiThucTeDuAn|KeToan|HoaDonDienTu|ThongKeTaiChinh)(\/|$)/i;
    if (MAN_TC.test(location.pathname)) CHON += ", .k-grid .k-grid-content > table";
    var LAMSO = /^\s*[-−(]?\s*[\d.,]+\s*%?\)?\s*(đ|₫|VND)?\s*$/i;

    function css() {
        if (document.getElementById("sbxCss")) return;
        var s = document.createElement("style"); s.id = "sbxCss";
        s.textContent =
            ".sbx-khung{position:relative;display:flex;flex-direction:column;min-width:0}" +
            ".sbx-cuon{overflow:auto;max-width:100%}" +
            "table.sbx{border-collapse:separate!important;border-spacing:0!important;font-variant-numeric:tabular-nums;outline:0}" +
            "table.sbx:not(.sbx-k) th,table.sbx:not(.sbx-k) td{border:0!important;border-right:1px solid var(--border-color,#e2e7ee)!important;border-bottom:1px solid var(--border-color,#e2e7ee)!important;user-select:none}" +
            ".sbx-kendo .k-grid-content td,.sbx-kendo .k-grid-header th{border-left:1px solid var(--border-color,#e2e7ee)!important;border-bottom:1px solid var(--border-color,#e2e7ee)!important}.sbx-kendo .k-grid-content td{user-select:none}.sbx-kendo+.sbx-tt{border-top:1px solid var(--border-color,#e2e7ee)}" +
            "table.sbx:not(.sbx-k) tr>:first-child{border-left:1px solid var(--border-color,#e2e7ee)!important}" +
            "table.sbx:not(.sbx-k) thead th{position:sticky;top:22px;z-index:2;background:var(--bg-color,#f3f6fa)!important;font-weight:600;color:var(--text-title-color,#35445c)}" +
            "table.sbx thead tr.sbx-chu th{top:0;height:22px;padding:0 4px!important;font-size:10.5px;font-weight:500;text-align:center!important;color:var(--font-color,#8a94a3);background:color-mix(in srgb,var(--bg-color,#f3f6fa) 70%,var(--border-color,#e2e7ee))!important;border-top:1px solid var(--border-color,#e2e7ee)!important}" +
            "table.sbx td.sbx-so{text-align:right;white-space:nowrap}table.sbx td.sbx-am{color:var(--color-danger,#d9534f)}" +
            "table.sbx td.sbx-chon{background:color-mix(in srgb,var(--primary-color,#3166b3) 12%,transparent)!important}" +
            "table.sbx td.sbx-o{box-shadow:inset 0 0 0 2px var(--primary-color,#3166b3)}" +
            "table.sbx thead th.sbx-cot{color:var(--primary-color,#3166b3)}" +
            /* 03/12/2026: thanh Sao chép/Xuất Excel dính liền đáy bảng — bỏ khoảng 26px chuẩn giữa bảng và thanh (khoảng trống thừa) */
            "html body :is(.content-wrapper,.modal-body,.k-window-content) :is(.k-grid.sbx-kendo,.sbx-cuon):not(.sb-x):not(.sb-y){margin-bottom:0!important}" +
            ".sbx-tt{display:flex;gap:14px;align-items:center;justify-content:flex-end;min-height:28px;padding:2px 8px;font-size:12px;color:var(--font-color,#6b7686);border:1px solid var(--border-color,#e2e7ee);border-top:0;background:var(--bg-color,#f7f9fd);flex-wrap:nowrap;overflow-x:auto;white-space:nowrap}" +
            ".sbx-tt b{color:var(--text-title-color,#35445c);font-weight:600}.sbx-tt .sbx-nut{margin-right:auto;display:flex;gap:4px}" +
            ".sbx-tt button{height:26px;border:0;background:none;color:var(--primary-color,#3166b3);font-size:12px;cursor:pointer;padding:0 6px;border-radius:6px;display:inline-flex;gap:5px;align-items:center}.sbx-tt button:hover{background:var(--color-white,#fff)}" +
            ".sbx-cotlenh{position:absolute;z-index:3;overflow:hidden;pointer-events:none;background:linear-gradient(to right,transparent,var(--color-white,#fff) 6px);border-left:1px solid var(--border-color,#e2e7ee)}" +
            ".sbx-cotlenh-dau{display:none}.sbx-cotlenh-dong{position:absolute;left:0;right:0;display:flex;align-items:center;justify-content:center;gap:2px;pointer-events:auto;background:var(--color-white,#fff);border-bottom:1px solid var(--border-color,#e2e7ee)}" +
            ".sbx-cotlenh-dong button{width:28px;height:28px;border:0;background:none;border-radius:6px;color:var(--primary-color,#3166b3);cursor:pointer;display:inline-flex;align-items:center;justify-content:center}" +
            ".sbx-cotlenh-dong button:hover{background:var(--bg-color,#f3f6fa)}" +
            ".sbx-menu{position:fixed;z-index:1060;min-width:200px;max-width:320px;padding:4px;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;box-shadow:0 10px 28px rgba(20,30,50,.18)}" +
            ".sbx-menu button{display:flex;width:100%;gap:10px;align-items:center;min-height:36px;padding:0 10px;border:0;background:none;border-radius:6px;font-size:13px;color:var(--text-color,#4c5768);text-align:left;cursor:pointer}" +
            ".sbx-menu button:hover{background:var(--bg-color,#f3f6fa)}.sbx-menu i{width:16px;text-align:center;color:var(--primary-color,#3166b3)}.sbx-menu hr{margin:4px 0;border-color:var(--border-color,#e2e7ee)}" +
            "table.sbx td .sbx-nhap{width:100%;min-width:60px;height:28px;border:2px solid var(--primary-color,#3166b3);border-radius:2px;padding:0 4px;font:inherit;outline:0}" +
            "table.sbx td.sbx-dang{opacity:.6}table.sbx td.sbx-luu{background:color-mix(in srgb,var(--color-success,#28a745) 14%,transparent)!important}.sbx-loi{color:var(--color-danger,#d9534f)}" +
            "@media print{.sbx-tt,table.sbx thead tr.sbx-chu,.sbx-cotlenh{display:none}}";
        document.head.appendChild(s);
    }
    function chuCot(i) { var s = ""; i++; while (i > 0) { var m = (i - 1) % 26; s = String.fromCharCode(65 + m) + s; i = Math.floor((i - 1) / 26); } return s; }
    function giaTri(td) {
        var t = (td.innerText || "").replace(/\s+/g, " ").trim();   // TOÀN BỘ chữ trong ô (ô có huy hiệu / nhiều dòng không bị hiểu nhầm là số)
        if (!LAMSO.test(t)) return null;
        var am = /^[-−(]/.test(t), so = t.replace(/[^\d,.]/g, "");
        // định dạng Việt Nam: 1.234.567,89 — dấu chấm phân nghìn, dấu phẩy thập phân
        if (/,\d{1,2}$/.test(so)) so = so.replace(/\./g, "").replace(",", "."); else so = so.replace(/[.,]/g, "");
        var n = parseFloat(so); if (isNaN(n)) return null;
        return am ? -n : n;
    }
    // ma trận ô theo vị trí lưới (có colspan / rowspan)
    function luoi(tb) {
        var m = [], rows = tb.tBodies.length ? [].concat.apply([], [].map.call(tb.tBodies, function (b) { return [].slice.call(b.rows); })) : [];
        rows.forEach(function (tr, r) {
            m[r] = m[r] || []; var c = 0;
            [].forEach.call(tr.cells, function (td) {
                while (m[r][c]) c++;
                var cs = td.colSpan || 1, rs = td.rowSpan || 1;
                for (var i = 0; i < rs; i++) { m[r + i] = m[r + i] || []; for (var j = 0; j < cs; j++) m[r + i][c + j] = td; }
                td.__sbx = { r: r, c: c }; c += cs;
            });
        });
        return m;
    }
    function apDung(tb) {
        if (!tb.tBodies.length) return;
        if (tb.closest(".sb-attach, [data-no-sbx]")) return;   // 06/12/2026: khối tệp đính kèm (danh sách thẻ tệp) / bảng tự loại trừ — không phải bảng tài chính
        var dau = tb.tBodies[0].rows[0], ky = tb.tBodies[0].rows.length + "|" + (dau ? dau.textContent.slice(0, 60) : "");
        if (tb.__sbxDa) { if (tb.__sbxKy !== ky) { tb.__sbxKy = ky; if (tb.__sbxLamMoi) tb.__sbxLamMoi(); } return; }
        tb.__sbxKy = ky;   // lưới vẽ lại dòng (Kendo đọc trang mới) → nhận lại ô số, bỏ vùng chọn cũ
        var lk = tb.closest(".k-grid-content") ? tb.closest(".k-grid") : null;   // lưới Kendo: tiêu đề là bảng riêng → không thêm hàng chữ cột
        tb.__sbxDa = true; css(); tb.classList.add("sbx"); if (lk) { tb.classList.add("sbx-k"); lk.classList.add("sbx-kendo"); } if (!tb.hasAttribute("tabindex")) tb.tabIndex = 0;
        // số căn phải / âm đỏ
        var soHoa = function () { [].forEach.call(tb.tBodies, function (b) { [].forEach.call(b.rows, function (tr) { [].forEach.call(tr.cells, function (td) { if (td.__sbxSo) return; td.__sbxSo = 1; var v = giaTri(td); if (v != null) { td.classList.add("sbx-so"); if (v < 0) td.classList.add("sbx-am"); } }); }); }); };
        if (lk) soHoa = function () { };   // lưới Kendo: GIỮ NGUYÊN hiển thị ô của màn (không căn / tô số) — chỉ thêm chọn ô, thanh tổng, cột lệnh
        soHoa();
        // hàng chữ cột A B C… (thêm vào thead, KHÔNG chèn cột)
        // 04/12/2026: tiêu đề gộp ô (rowspan) → hàng tiêu đề cuối thiếu cột → lấy số lớn hơn giữa hàng tiêu đề cuối và dòng dữ liệu đầu
        var dem = function (tr) { var n = 0; if (tr) [].forEach.call(tr.cells, function (c) { n += c.colSpan || 1; }); return n; };
        var soCot = Math.max(tb.tHead && tb.tHead.rows.length ? dem(tb.tHead.rows[tb.tHead.rows.length - 1]) : 0, tb.tBodies[0] ? dem(tb.tBodies[0].rows[0]) : 0);
        var hc = { cells: [] };
        if (!lk) {
            if (!tb.tHead) tb.createTHead();
            hc = tb.tHead.insertRow(0); hc.className = "sbx-chu";
            for (var i = 0; i < soCot; i++) { var th = document.createElement("th"); th.textContent = chuCot(i); hc.appendChild(th); }
        }
        // khung cuộn + thanh trạng thái
        var cuon = tb.parentElement, tt = document.createElement("div"); tt.className = "sbx-tt";
        // cha còn phần tử khác (tiêu đề, ghi chú…) → bọc riêng bảng để thanh trạng thái nằm ngay dưới bảng
        if (lk) cuon = lk;   // Kendo: thanh trạng thái ngay dưới cả lưới (sau phân trang)
        else if (cuon && cuon.children.length > 1) { var bo = document.createElement("div"); bo.className = "sbx-cuon"; cuon.insertBefore(bo, tb); bo.appendChild(tb); cuon = bo; }
        tt.innerHTML = "<span class='sbx-nut'><button type='button' data-x='chep' title='Sao chép cả bảng (dán vào Excel)'><i class='far fa-copy'></i>Sao chép bảng</button><button type='button' data-x='xls' title='Tải về tệp Excel'><i class='fas fa-file-excel'></i>Xuất Excel</button></span><span class='sbx-kq'>Bấm / kéo để chọn ô · Ctrl+C sao chép</span>";
        if (cuon && cuon.nextSibling && cuon.nextSibling.classList && cuon.nextSibling.classList.contains("sbx-tt")) cuon.parentNode.removeChild(cuon.nextSibling);
        cuon.parentNode.insertBefore(tt, cuon.nextSibling);
        var m = null, goc = null, cuoi = null, keo = false;
        function batDau() { m = luoi(tb); }
        tb.__sbxLamMoi = function () { soHoa(); m = null; goc = cuoi = null; ve(); tt.querySelector(".sbx-kq").innerHTML = "Bấm / kéo để chọn ô · Ctrl+C sao chép"; };
        function o(r, c) { return m[r] && m[r][c]; }
        function ve() {
            [].forEach.call(tb.querySelectorAll(".sbx-chon,.sbx-o"), function (x) { x.classList.remove("sbx-chon", "sbx-o"); });
            [].forEach.call(tb.querySelectorAll("th.sbx-cot"), function (x) { x.classList.remove("sbx-cot"); });
            if (!goc) return;
            var r1 = Math.min(goc.r, cuoi.r), r2 = Math.max(goc.r, cuoi.r), c1 = Math.min(goc.c, cuoi.c), c2 = Math.max(goc.c, cuoi.c), da = [], so = [];
            for (var r = r1; r <= r2; r++) for (var c = c1; c <= c2; c++) { var td = o(r, c); if (td && da.indexOf(td) < 0) { da.push(td); td.classList.add("sbx-chon"); var v = giaTri(td); if (v != null) so.push(v); } }
            var a = o(cuoi.r, cuoi.c); if (a) a.classList.add("sbx-o");
            for (var k = c1; k <= c2; k++) { var h = hc.cells[k]; if (h) h.classList.add("sbx-cot"); }
            var f = function (n) { return (Math.round(n * 100) / 100).toLocaleString("vi-VN"); };
            tt.querySelector(".sbx-kq").innerHTML = (da.length > 1 || so.length ? "Đếm: <b>" + da.length + "</b>" : "Ô " + chuCot(cuoi.c) + (cuoi.r + 1)) +
                (so.length ? " · Tổng: <b>" + f(so.reduce(function (s, x) { return s + x; }, 0)) + "</b>" + (so.length > 1 ? " · TB: <b>" + f(so.reduce(function (s, x) { return s + x; }, 0) / so.length) + "</b> · Nhỏ nhất: <b>" + f(Math.min.apply(null, so)) + "</b> · Lớn nhất: <b>" + f(Math.max.apply(null, so)) + "</b>" : "") : "");
        }
        function vung() {
            if (!goc) return [];
            var r1 = Math.min(goc.r, cuoi.r), r2 = Math.max(goc.r, cuoi.r), c1 = Math.min(goc.c, cuoi.c), c2 = Math.max(goc.c, cuoi.c), d = [];
            for (var r = r1; r <= r2; r++) { var h = []; for (var c = c1; c <= c2; c++) { var td = o(r, c); h.push(td && td.__sbx.r === r && td.__sbx.c === c ? (td.innerText || "").replace(/\s+/g, " ").trim() : ""); } d.push(h.join("\t")); }
            return d;
        }
        function chep(txt) { try { navigator.clipboard.writeText(txt); } catch (e) { var t = document.createElement("textarea"); t.value = txt; document.body.appendChild(t); t.select(); document.execCommand("copy"); t.remove(); } }
        function tatCa() {
            return [].map.call(tb.rows, function (tr) { if (tr.classList.contains("sbx-chu")) return null; return [].map.call(tr.cells, function (td) { return (td.innerText || "").replace(/\s+/g, " ").trim(); }).join("\t"); }).filter(function (x) { return x != null; }).join("\n");
        }
        function laTuongTac(e) { return e.target.closest && e.target.closest("a,button,input,select,textarea,label,[contenteditable]"); }
        tb.addEventListener("mousedown", function (e) {
            var td = e.target.closest && e.target.closest("td"); if (!td || !tb.contains(td) || laTuongTac(e) || e.button !== 0) return;
            if (!m || !td.__sbx) batDau();
            if (e.shiftKey && goc) cuoi = td.__sbx; else { goc = td.__sbx; cuoi = td.__sbx; }
            keo = true; ve(); tb.focus({ preventScroll: true });
        });
        tb.addEventListener("mouseover", function (e) { if (!keo) return; var td = e.target.closest && e.target.closest("td"); if (td && td.__sbx) { cuoi = td.__sbx; ve(); } });
        document.addEventListener("mouseup", function () { keo = false; });
        tb.addEventListener("keydown", function (e) {
            if (e.target.closest && e.target.closest("input,textarea,select,[contenteditable]")) return;   // đang sửa trong ô → để ô nhập tự xử lý phím
            if (!goc) return;
            if ((e.key === "Enter" || e.key === "F2") && o(cuoi.r, cuoi.c)) { e.preventDefault(); suaDong(o(cuoi.r, cuoi.c)); return; }
            if ((e.ctrlKey || e.metaKey) && (e.key === "c" || e.key === "C")) { e.preventDefault(); chep(vung().join("\n")); tt.querySelector(".sbx-kq").insertAdjacentHTML("beforeend", " · <b>đã sao chép</b>"); return; }
            var d = { ArrowUp: [-1, 0], ArrowDown: [1, 0], ArrowLeft: [0, -1], ArrowRight: [0, 1] }[e.key]; if (!d) { if (e.key === "Escape") { goc = cuoi = null; ve(); } return; }
            e.preventDefault();
            var r = cuoi.r + d[0], c = cuoi.c + d[1]; if (!o(r, c)) return;
            var td = o(r, c); var p = td.__sbx; if (d[1] && p.c === cuoi.c) { c += d[1]; if (!o(r, c)) return; p = o(r, c).__sbx; }
            if (e.shiftKey) cuoi = { r: r, c: c }; else { goc = { r: r, c: c }; cuoi = goc; }
            ve(); var a = o(cuoi.r, cuoi.c); if (a) a.scrollIntoView({ block: "nearest", inline: "nearest" });
        });
        // ---------- THAO TÁC TRÊN DÒNG (03/12/2026) ----------
        // Lệnh của dòng = các nút / liên kết có sẵn trong dòng (Sửa, Xoá, Duyệt, Xem…) → hiện thành thanh nút nổi ở cuối dòng + menu chuột phải;
        // bấm đúp / Enter / F2: ô khai báo data-sbx-sua → sửa ngay tại ô (lưu qua data-sbx-api của bảng hoặc tb.sbxLuu); ngược lại bấm lệnh «Sửa» của dòng.
        function lenhDong(tr) {
            var ds = [];
            [].forEach.call(tr.querySelectorAll("button, a[href], a[onclick], .k-button, [role=button]"), function (x) {
                if (x.closest(".sbx-lenh,.sbx-cotlenh") || x.disabled || x.offsetParent === null && !x.closest(".k-grid")) return;
                var href = x.getAttribute("href") || ""; if (x.tagName === "A" && (!href || href === "#" || /^javascript:void/.test(href)) && !x.getAttribute("onclick") && !x.className) return;
                var ten = (x.getAttribute("title") || x.getAttribute("aria-label") || x.textContent || "").replace(/\s+/g, " ").trim();
                if (x.classList.contains("sb-ten") || (x.tagName === "A" && ten.length > 40)) ten = "Mở màn nhập gốc";   // liên kết nội dung dài → tên lệnh gọn
                var ic = x.querySelector("i[class*='fa-'], .k-icon"); if (!ten && !ic) return;
                ds.push({ el: x, ten: ten || "Mở", ic: ic ? ic.className : "fas fa-external-link-alt" });
            });
            if (!ds.length && lk && window.jQuery) {
                var g = jQuery(lk).data("kendoGrid"), it = g && g.dataItem(tr), id = it && (it.Id || it.id);
                if (id) {
                    if (typeof window.xemThongTinNew === "function") ds.push({ ten: "Xem", ic: "far fa-eye", run: function () { window.xemThongTinNew(id); } });
                    if (typeof window.suaThongTinNew === "function") ds.push({ ten: "Sửa", ic: "fas fa-pen", run: function () { window.suaThongTinNew(id); } });
                }
            }
            return ds;
        }
        function chay(l) { if (l.el) l.el.click(); else if (l.run) l.run(); }
        function laSua(l) { return /sửa|cập nhật|chỉnh|edit/i.test(l.ten) || /fa-(edit|pen|pencil)/.test(l.ic); }
        // CỘT NÚT LỆNH LUÔN HIỆN Ở MÉP PHẢI khung bảng (vẽ đè, đi theo từng dòng khi cuộn) — KHÔNG chèn cột vào bảng nên lưới giữ nguyên
        var vung = lk ? lk.querySelector(".k-grid-content") : cuonBang(), cha = vung && vung.parentElement, cot = null, coLenh = false;
        function cuonBang() { var x = tb.parentElement; while (x && x !== document.body) { var o2 = getComputedStyle(x).overflowY + getComputedStyle(x).overflowX; if (/auto|scroll/.test(o2)) return x; x = x.parentElement; } return tb.parentElement; }
        function veCot() {
            if (!vung || !cha) return;
            var dong = [].filter.call(tb.tBodies[0].rows, function (tr) { return tr.offsetParent !== null; });
            // [04/12/2026] Lưới đang ở dạng THẺ (điện thoại: [data-cards] / .is-the → dòng dữ liệu không còn là table-row): thẻ đã có nút riêng →
            // không vẽ cột lệnh nổi và bỏ lề phải đã chừa (trước đây cột đè lên thẻ, che / cắt chữ)
            var laThe = [].some.call(dong, function (tr) { return tr.hasAttribute("data-uid") && getComputedStyle(tr).display !== "table-row"; });
            if (laThe) { if (cot) { cot.remove(); cot = null; } chuaLe(0); return; }
            // [04/12/2026] Lưới ĐÃ CÓ cột «Thao tác» ghim phải (site.js gắn .sb-col-act): nút lệnh nằm trong cột đó →
            // không vẽ thêm cột lệnh nổi (trước đây vẽ đè lên cột Thao tác: che mép nút, tràn xuống thanh phân trang)
            if (tb.querySelector("td.sb-col-act") || (lk && lk.querySelector("th.sb-col-act"))) { if (cot) { cot.remove(); cot = null; } chuaLe(0); return; }
            var cacLenh = dong.map(function (tr) { return lenhDong(tr); });
            coLenh = cacLenh.some(function (d) { return d.length; });
            if (!coLenh) { if (cot) { cot.remove(); cot = null; chuaLe(0); } return; }
            if (!cot) { cot = document.createElement("div"); cot.className = "sbx-cotlenh"; cot.setAttribute("aria-label", "Thao tác trên dòng"); if (getComputedStyle(cha).position === "static") cha.style.position = "relative"; cha.appendChild(cot); }
            var toiDa = Math.min(4, Math.max.apply(null, cacLenh.map(function (d) { return d.length; }))), rong = toiDa * 30 + 10;
            chuaLe(rong);
            cot.style.top = vung.offsetTop + "px"; cot.style.height = vung.clientHeight + "px"; cot.style.width = rong + "px";
            cot.style.left = (vung.offsetLeft + vung.clientWidth - rong) + "px";
            var goc0 = vung.getBoundingClientRect().top;
            cot.innerHTML = "<div class='sbx-cotlenh-dau' title='Thao tác'><i class='fas fa-ellipsis-h'></i></div>" + dong.map(function (tr, i) {
                var d = cacLenh[i]; if (!d.length) return "";
                var r = tr.getBoundingClientRect();
                return "<div class='sbx-cotlenh-dong' data-dong='" + i + "' style='top:" + Math.round(r.top - goc0) + "px;height:" + Math.round(r.height) + "px'>" +
                    d.slice(0, 4).map(function (l, k) { return "<button type='button' data-k='" + k + "' title='" + l.ten.replace(/'/g, "&#39;") + "'><i class='" + l.ic + "'></i></button>"; }).join("") + "</div>";
            }).join("");
            cot.__dong = dong; cot.__lenh = cacLenh;
        }
        // chừa lề phải bằng bề rộng cột lệnh để cuộn hết cột cuối (đệm của khung cuộn không tạo thêm chỗ cuộn); Kendo: cả bảng tiêu đề + bảng tổng để thẳng cột
        function chuaLe(px) {
            var ds = [tb]; if (lk) [].forEach.call(lk.querySelectorAll(".k-grid-header table, .k-grid-footer table"), function (x) { ds.push(x); });
            ds.forEach(function (x) { x.style.marginRight = px ? px + "px" : ""; });
        }
        function dichCot() {   // cuộn: chỉ dời vị trí các ô lệnh, không vẽ lại
            if (!cot || !cot.__dong) return;
            var goc0 = vung.getBoundingClientRect().top;
            [].forEach.call(cot.querySelectorAll(".sbx-cotlenh-dong"), function (o3) { var tr = cot.__dong[+o3.getAttribute("data-dong")]; if (tr) o3.style.top = Math.round(tr.getBoundingClientRect().top - goc0) + "px"; });
        }
        if (vung) {
            vung.addEventListener("scroll", dichCot);
            window.addEventListener("resize", function () { veCot(); });
            setTimeout(veCot, 50); setTimeout(veCot, 600);   // lần 2: sau khi site.js gắn .sb-col-act (cột Thao tác ghim) thì gỡ cột lệnh nổi
        }
        document.addEventListener("click", function (e) {
            if (!cot || !cot.contains(e.target)) return;
            var b = e.target.closest("button[data-k]"); if (!b) return;
            var i = +b.closest(".sbx-cotlenh-dong").getAttribute("data-dong");
            chay(cot.__lenh[i][+b.getAttribute("data-k")]);
        });
        var cuLamMoi = tb.__sbxLamMoi;
        tb.__sbxLamMoi = function () { if (cuLamMoi) cuLamMoi(); setTimeout(veCot, 30); };

        function suaDong(td) {
            if (td.hasAttribute("data-sbx-sua")) { suaO(td); return; }
            var ds = lenhDong(td.closest("tr")), l = ds.filter(laSua)[0] || ds[0];
            if (l) chay(l);
        }
        function suaO(td) {
            if (td.querySelector("input.sbx-nhap")) return;
            var cu = (td.innerText || "").trim(), so = td.classList.contains("sbx-so");
            td.__sbxCu = td.innerHTML;
            td.innerHTML = "<input class='sbx-nhap' value='" + cu.replace(/'/g, "&#39;") + "'" + (so ? " inputmode='decimal' style='text-align:right'" : "") + ">";
            var i = td.querySelector("input"); i.focus(); i.select();
            var xong = false;
            function ket(luu) {
                if (xong) return; xong = true;
                if (!luu || i.value.trim() === cu) { td.innerHTML = td.__sbxCu; return; }
                var tr = td.closest("tr"), v = i.value.trim(), goi = tb.sbxLuu ? tb.sbxLuu(tr, td.getAttribute("data-sbx-sua"), v, td) :
                    (tb.getAttribute("data-sbx-api") ? fetch(tb.getAttribute("data-sbx-api"), { method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" },
                        body: JSON.stringify({ Id: tr.getAttribute("data-sbx-id"), Cot: td.getAttribute("data-sbx-sua"), GiaTri: v }) }).then(function (r) { return r.json(); }).then(function (r) { if (!(r && (r.IsSuccess || r.Success))) throw new Error((r && r.Message) || "Không lưu được."); }) : null);
                if (!goi) { td.innerHTML = td.__sbxCu; return; }
                td.textContent = v; td.classList.add("sbx-dang");
                Promise.resolve(goi).then(function () { td.classList.remove("sbx-dang"); td.classList.add("sbx-luu"); setTimeout(function () { td.classList.remove("sbx-luu"); }, 1500); tt.querySelector(".sbx-kq").innerHTML = "<b>Đã lưu</b> ô " + chuCot(td.__sbx ? td.__sbx.c : 0); },
                    function (er) { td.classList.remove("sbx-dang"); td.innerHTML = td.__sbxCu; tt.querySelector(".sbx-kq").innerHTML = "<span class='sbx-loi'>" + (er && er.message || er || "Không lưu được.") + "</span>"; });
            }
            i.addEventListener("keydown", function (e) { if (e.key === "Enter") { e.preventDefault(); ket(true); tb.focus(); } else if (e.key === "Escape") { e.preventDefault(); ket(false); tb.focus(); } });
            i.addEventListener("blur", function () { ket(true); });
        }
        if (lk && typeof window.suaThongTinNew === "function") {
            tb.addEventListener("click", function (e) { if (!laTuongTac(e) && !e.target.closest(".k-checkbox,.k-hierarchy-cell")) e.stopPropagation(); }, true);
        }
        tb.addEventListener("dblclick", function (e) {
            var td = e.target.closest && e.target.closest("tbody td"); if (!td || laTuongTac(e)) return;
            // chỉ nhận khi có cách sửa rõ ràng (ô sửa được / lệnh «Sửa» của dòng); không thì để màn tự xử lý bấm đúp như cũ
            if (!td.hasAttribute("data-sbx-sua") && !lenhDong(td.closest("tr")).some(laSua)) return;
            e.preventDefault(); e.stopPropagation(); suaDong(td);
        }, true);

        var menu = null;
        function dongMenu() { if (menu) { menu.remove(); menu = null; } }
        tb.addEventListener("contextmenu", function (e) {
            var td = e.target.closest && e.target.closest("tbody td"); if (!td || e.target.closest("input,textarea")) return;
            e.preventDefault(); dongMenu();
            var tr = td.closest("tr"), ds = lenhDong(tr);
            menu = document.createElement("div"); menu.className = "sbx-menu"; menu.setAttribute("role", "menu");
            menu.innerHTML = ds.map(function (l, i) { return "<button type='button' data-i='" + i + "'><i class='" + l.ic + "'></i>" + l.ten.replace(/</g, "&lt;") + "</button>"; }).join("") +
                (td.hasAttribute("data-sbx-sua") ? "<button type='button' data-x='sua'><i class='fas fa-pen'></i>Sửa ô này</button>" : "") +
                (ds.length ? "<hr>" : "") + "<button type='button' data-x='o'><i class='far fa-copy'></i>Sao chép ô</button><button type='button' data-x='dong'><i class='fas fa-copy'></i>Sao chép dòng</button>";
            document.body.appendChild(menu);
            menu.style.left = Math.min(e.clientX, window.innerWidth - menu.offsetWidth - 8) + "px"; menu.style.top = Math.min(e.clientY, window.innerHeight - menu.offsetHeight - 8) + "px";
            menu.addEventListener("click", function (ev) {
                var b = ev.target.closest("button"); if (!b) return;
                var x = b.getAttribute("data-x");
                if (b.hasAttribute("data-i")) chay(ds[+b.getAttribute("data-i")]);
                else if (x === "sua") suaO(td);
                else if (x === "o") chep((td.innerText || "").trim());
                else if (x === "dong") chep([].map.call(tr.cells, function (c) { return (c.innerText || "").replace(/\s+/g, " ").trim(); }).join("\t"));
                dongMenu();
            });
        });
        document.addEventListener("mousedown", function (e) { if (menu && !menu.contains(e.target)) dongMenu(); });
        document.addEventListener("keydown", function (e) { if (e.key === "Escape") dongMenu(); });

        tt.addEventListener("click", function (e) {
            var b = e.target.closest("button[data-x]"); if (!b) return;
            if (b.getAttribute("data-x") === "chep") { chep(tatCa()); tt.querySelector(".sbx-kq").innerHTML = "<b>Đã sao chép cả bảng</b> — dán vào Excel"; return; }
            var ten = ((document.querySelector(".header-title") || {}).textContent || "BangTaiChinh").trim().split("\n")[0].replace(/[^\wÀ-ỹ]+/g, "_").slice(0, 40);
            var ban = tb.cloneNode(true); var chu = ban.querySelector("tr.sbx-chu"); if (chu) chu.remove();
            if (lk) { var dau = lk.querySelector(".k-grid-header thead"); if (dau) { var th0 = dau.cloneNode(true); ban.insertBefore(th0, ban.firstChild); } [].forEach.call(ban.querySelectorAll("colgroup"), function (x) { x.remove(); }); }
            [].forEach.call(ban.querySelectorAll("a"), function (a) { a.replaceWith(document.createTextNode(a.textContent)); });
            var html = "<html xmlns:o='urn:schemas-microsoft-com:office:office' xmlns:x='urn:schemas-microsoft-com:office:excel'><head><meta charset='utf-8'><style>td,th{border:1px solid #bbb;padding:3px 6px;mso-number-format:\\@}td.sbx-so{mso-number-format:'\\#\\,\\#\\#0';text-align:right}th{background:#eef2f7}</style></head><body>" + ban.outerHTML + "</body></html>";
            var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob(["﻿" + html], { type: "application/vnd.ms-excel;charset=utf-8" }));
            a.download = ten + "_" + new Date().toISOString().slice(0, 10) + ".xls"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 1500);
        });
    }
    function quet(goc) { [].forEach.call((goc || document).querySelectorAll ? (goc || document).querySelectorAll(CHON) : [], apDung); if (goc && goc.matches && goc.matches(CHON)) apDung(goc); }
    var hen = null;
    function batDauTheoDoi() {
        quet(document);
        new MutationObserver(function (ds) {
            var co = false; ds.forEach(function (d) { if (d.addedNodes && d.addedNodes.length) co = true; });
            if (co) { clearTimeout(hen); hen = setTimeout(function () { quet(document); }, 120); }
        }).observe(document.body, { childList: true, subtree: true });
    }
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", batDauTheoDoi); else batDauTheoDoi();
    window.sbBangExcel = { apDung: apDung, quet: quet };
})();
