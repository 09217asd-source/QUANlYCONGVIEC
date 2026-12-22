/* =====================================================================
   sb-mau-ds.js (04/12/2026) — DÙNG CHUNG cho màn danh sách theo mẫu QuanLyTamUng (lọc tại trình duyệt):
   thẻ số liệu 1 dòng · hàng lọc nhanh · cột trái / phải ẩn mặc định (nhớ localStorage) · biểu đồ chia tab · bảng lấp đầy.
   Đang dùng: Sổ thu chi (tc), Quản lý hợp đồng (hd), Đề xuất mua hàng (mh), Nhà cung cấp (ncc).
   CSS đi kèm: ~/css/sb-mau-ds.css (lớp sbm-*). Chỉ nạp ở các màn trên → không ảnh hưởng màn khác.
   ===================================================================== */
(function (w, $) {
    "use strict";
    if (w.SBMau) return;
    var M = {};

    /* ---------- chữ / số / ngày ---------- */
    M.esc = function (s) { return (s == null ? "" : String(s)).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    M.khongDau = function (s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); };
    M.co = function (v) { return v != null && String(v).trim() !== ""; };
    M.tien = function (n) { return (Number(n) || 0).toLocaleString("vi-VN"); };
    M.tienGon = function (n) { n = Number(n) || 0; var a = Math.abs(n); return a >= 1e9 ? (n / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ" : a >= 1e6 ? (n / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr" : M.tien(n); };
    // Ngày: nhận Date, "/Date(ms)/" hoặc chuỗi ISO (lấy phần ngày)
    M.ngay = function (s) { if (!s) return null; if (s instanceof Date) return s; var m = /\/Date\((-?\d+)/.exec(s); var d = m ? new Date(+m[1]) : new Date(String(s).substring(0, 10) + "T00:00:00"); return isNaN(d) ? null : d; };
    M.dmy = function (s) { var d = M.ngay(s); return d ? ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear() : ""; };
    M.iso = function (d) { d = M.ngay(d); return d ? d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2) : ""; };
    // Kỳ một chạm: tatca | all | thang | thangtruoc | quy | nam | namtruoc → [từ, đến] (null = không giới hạn)
    M.khoangKy = function (k) {
        var n = new Date(), y = n.getFullYear(), m = n.getMonth(), q = Math.floor(m / 3);
        if (k === "tatca" || k === "all" || !k) return [null, null];
        if (k === "thang") return [new Date(y, m, 1), new Date(y, m + 1, 0)];
        if (k === "thangtruoc") return [new Date(y, m - 1, 1), new Date(y, m, 0)];
        if (k === "quy") return [new Date(y, q * 3, 1), new Date(y, q * 3 + 3, 0)];
        if (k === "namtruoc") return [new Date(y - 1, 0, 1), new Date(y - 1, 11, 31)];
        return [new Date(y, 0, 1), new Date(y, 11, 31)];
    };

    /* ---------- nút bật / tắt: màu theo theme, đặt inline (thắng CSS nút sáng của theme) ---------- */
    M.nutBat = function (el, bat) {
        if (!el) return; var st = el.style;
        if (bat) { st.setProperty("background", "var(--primary-color-soft-2, #e8eefb)", "important"); st.setProperty("color", "var(--primary-color)", "important"); st.setProperty("border-color", "var(--primary-color)", "important"); st.setProperty("font-weight", "600"); st.setProperty("z-index", "2"); }
        else["background", "color", "border-color", "font-weight", "z-index"].forEach(function (k) { st.removeProperty(k); });
        el.setAttribute("aria-pressed", bat ? "true" : "false");
    };
    M.nho = function (k, v) { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch (e) { } return null; };

    /* ---------- cột trái / phải ẩn mặc định, nút ở 2 đầu hàng lọc ----------
       o = { ls, tree, side, nutTree, nutSide, grid, coLoc(): bool (cột trái đang lọc → nút sáng), moTree(), moSide() }
       Trả về { treeAn, sideAn, toggleTree(), toggleSide(), capNhat() } — treeAn/sideAn đọc trực tiếp. */
    M.cotBen = function (o) {
        var c = { treeAn: true /* 04/12/2026: cây luôn đóng khi mở trang */, sideAn: M.nho(o.ls + "side.an") !== "0" };
        c.nutTree = function () { M.nutBat($(o.nutTree)[0], !c.treeAn || !!(o.coLoc && o.coLoc())); };
        c.capNhat = function () {
            $(o.tree).toggleClass("d-none", c.treeAn); $(o.side).toggleClass("d-none", c.sideAn);
            c.nutTree(); M.nutBat($(o.nutSide)[0], !c.sideAn);
            if (!c.treeAn && o.moTree) o.moTree(); if (!c.sideAn && o.moSide) o.moSide();
            setTimeout(function () { $(w).trigger("resize"); var g = $(o.grid).data("kendoGrid"); if (g) g.resize(true); }, 80);
        };
        c.toggleTree = function () { c.treeAn = !c.treeAn; M.nho(o.ls + "tree.an", c.treeAn ? "1" : "0"); c.capNhat(); };
        c.toggleSide = function () { c.sideAn = !c.sideAn; M.nho(o.ls + "side.an", c.sideAn ? "1" : "0"); c.capNhat(); };
        return c;
    };

    /* ---------- tab biểu đồ: nút [data-{p}-ctab-nut], khung [data-{p}-ctab]; vẽ lại kích thước biểu đồ sau khi đổi ---------- */
    M.chonCTab = function (p, ls, bieuDo, k) {
        $("[data-" + p + "-ctab]").each(function () { $(this).toggleClass("d-none", this.getAttribute("data-" + p + "-ctab") !== k); });
        $("[data-" + p + "-ctab-nut]").each(function () { var on = this.getAttribute("data-" + p + "-ctab-nut") === k; this.setAttribute("aria-selected", on ? "true" : "false"); M.nutBat(this, on); });
        M.nho(ls + "ctab", k);
        setTimeout(function () { $(bieuDo).each(function () { var ch = $(this).data("kendoChart"); if (ch) ch.resize(); }); }, 30);
    };

    /* ---------- lưới: số thứ tự theo trang (dataBound) ---------- */
    M.sttLuoi = function (lop) {
        return function () { var ds = this.dataSource, d = ((ds.page() || 1) - 1) * (ds.pageSize() || 0); this.tbody.find("." + lop).each(function (i) { this.textContent = d + i + 1; }); };
    };
    // Tìm nhiều từ, không dấu: mọi từ đều có trong chuỗi ghép
    M.khopTim = function (tim, truong) {
        if (!tim) return true; var s = M.khongDau(truong.join(" "));
        return !M.khongDau(tim).split(/\s+/).some(function (x) { return x && s.indexOf(x) < 0; });
    };

    w.SBMau = M;
})(window, window.jQuery);
