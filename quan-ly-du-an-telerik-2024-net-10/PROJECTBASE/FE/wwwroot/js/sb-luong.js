/* ===== SmartBee – Cửa sổ phân hệ LƯƠNG (resize/phóng to, menu cây + breadcrumb, nạp module qua iframe nhúng)
   Dùng lại class .ktw-* (sb-ketoan.css) để đồng bộ giao diện cửa sổ; host riêng #lwHost, không đụng Kế toán.
   Menu trái trình bày theo QUY TRÌNH kế toán tiền lương: ① đầu vào → ② tính/trích nộp → ③ tổng hợp/phát hành → ④ danh mục·cấu hình. ===== */
(function (w, d) {
    "use strict";
    var MODULES = [
        // ⓪ [02/12] SỔ LƯƠNG — bảng tính lương tháng kiểu Excel (mọi sheet, sửa/lịch sử/phục hồi, trình/duyệt, chứng từ, xuất Excel theo mẫu) — đồng bộ với phân hệ Kế toán
        { nhom: "⓪ Sổ lương · Bảng tính tháng", url: "/Luong/SoLuong", icon: "fa-book-open", ten: "Sổ lương (tất cả sheet)", children: [
            { url: "/Luong/SoLuong?sheet=ns3341&duyet=1", icon: "fa-check-double", ten: "Trình · duyệt lương tháng" },
            { url: "/Luong/SoLuong?ct=1", icon: "fa-folder-open", ten: "Chứng từ lương theo tháng" },
            { url: "/Luong/SoLuong?sheet=ns3341", icon: "fa-users", ten: "Lương chính thức (NS 3341)" },
            { url: "/Luong/SoLuong?sheet=ctv", icon: "fa-user-tie", ten: "Lương CTV" },
            { url: "/Luong/SoLuong?sheet=bhxh", icon: "fa-shield-alt", ten: "Trích nộp bảo hiểm" },
            { url: "/Luong/SoLuong?sheet=themgio", icon: "fa-business-time", ten: "Phụ cấp thêm giờ" },
            { url: "/Luong/SoLuong?sheet=thoivu", icon: "fa-people-carry", ten: "Thời vụ" },
            { url: "/Luong/SoLuong?sheet=phong", icon: "fa-sitemap", ten: "Chi phí theo phòng" },
            { url: "/Luong/SoLuong?sheet=tongcp", icon: "fa-calculator", ten: "Tổng hợp chi phí" },
            { url: "/Luong/SoLuong?sheet=giocong", icon: "fa-clock", ten: "Thống kê giờ công" },
            { url: "/Luong/SoLuong?sheet=ot", icon: "fa-stopwatch", ten: "Thống kê làm thêm giờ" },
            { url: "/Luong/SoLuong?sheet=phieu", icon: "fa-receipt", ten: "Phiếu lương" },
            { url: "/Luong/SoLuong?sheet=thang", icon: "fa-layer-group", ten: "Thang bảng lương" },
            { url: "/Luong/SoLuong?sheet=quatrinh", icon: "fa-history", ten: "Quá trình thâm niên" },
            { url: "/Luong/SoLuong?sheet=min", icon: "fa-money-bill-wave", ten: "Mức lương cơ sở" },
            { url: "/Luong/SoLuong?sheet=biendong", icon: "fa-exchange-alt", ten: "Biến động nhân sự" },
            { url: "/Luong/SoLuong?sheet=tlbh", icon: "fa-percent", ten: "Tỷ lệ trích nộp BH" },
            { url: "/Luong/SoLuong?sheet=nhansu", icon: "fa-id-card", ten: "Nhân sự" },
            { url: "/Luong/SoLuong?sheet=nhatky", icon: "fa-clipboard-list", ten: "Nhật ký thay đổi" } ] },
        // ① Chấm công · dữ liệu đầu vào
        { nhom: "① Chấm công · Dữ liệu đầu vào", url: "/Luong/PGioCong", icon: "fa-clock", ten: "Tổng hợp giờ công" },
        { nhom: "① Chấm công · Dữ liệu đầu vào", url: "/Luong/PThemGio", icon: "fa-business-time", ten: "Bảng kê làm thêm giờ" },
        { nhom: "① Chấm công · Dữ liệu đầu vào", url: "/Luong/PTamUng", icon: "fa-hand-holding-usd", ten: "Tạm ứng lương" },
        { nhom: "① Chấm công · Dữ liệu đầu vào", url: "/Luong/ChamCongThang", icon: "fa-calendar-check", ten: "Chấm công tháng (vào / ra từng ngày)" },   // 06/12/2026
        { nhom: "① Chấm công · Dữ liệu đầu vào", url: "/Luong/ChiLuongThang", icon: "fa-money-check-alt", ten: "Chi lương tháng" },
        // ② Tính lương · trích nộp
        { nhom: "② Tính lương · Trích nộp", url: "/BangLuong/Index", icon: "fa-file-invoice-dollar", ten: "Bảng thanh toán tiền lương" },
        { nhom: "② Tính lương · Trích nộp", url: "/Luong/LuongKhoan", icon: "fa-hand-holding-usd", ten: "Thanh toán lương khoán" },
        { nhom: "② Tính lương · Trích nộp", url: "/Luong/PBaoHiem", icon: "fa-shield-alt", ten: "Bảng kê trích nộp theo lương" },
        // ③ Tổng hợp · phát hành
        { nhom: "③ Tổng hợp · Phát hành", url: "/Luong/TongThuNhap", icon: "fa-chart-bar", ten: "Tổng thu nhập (chấm công – thu nhập)" },   // 06/12/2026
        { nhom: "③ Tổng hợp · Phát hành", url: "/BangLuongTongHop/Index", icon: "fa-table", ten: "Tổng hợp thanh toán lương" },
        { nhom: "③ Tổng hợp · Phát hành", url: "/Luong/BangLuongChinhLy", icon: "fa-file-pen", ten: "Bảng lương điều chỉnh" },
        { nhom: "③ Tổng hợp · Phát hành", url: "/PhieuInLuong/Index", icon: "fa-receipt", ten: "Phiếu lương" },
        // [02/12/2026] «Người duyệt lương» đã chuyển thành tab (chỉ ceo) trong Thông tin nhân sự — gỡ khỏi menu
        // ④ Thang bảng lương · phụ cấp · cấu hình (danh mục)
        { nhom: "④ Thang bảng lương · Phụ cấp · Cấu hình", url: "/Luong/ThangLuongCaNhan", icon: "fa-layer-group", ten: "Thang bảng lương cá nhân" },   // 04/12: thay Ngạch / Bậc / Hệ số lương cũ
        { nhom: "④ Thang bảng lương · Phụ cấp · Cấu hình", url: "/Luong/MucLuongCoSo", icon: "fa-money-bill-wave", ten: "Mức lương cơ sở" },
        { nhom: "④ Thang bảng lương · Phụ cấp · Cấu hình", url: "/Luong/QuaTrinhLuong", icon: "fa-history", ten: "Quá trình lương" },
        { nhom: "④ Thang bảng lương · Phụ cấp · Cấu hình", url: "/Luong/PLuongCoBan", icon: "fa-coins", ten: "Cấu hình lương nhân sự" },
        { nhom: "④ Thang bảng lương · Phụ cấp · Cấu hình", url: "/PayrollAllowance/Index", icon: "fa-plus-circle", ten: "Danh mục phụ cấp" },
        { nhom: "④ Thang bảng lương · Phụ cấp · Cấu hình", url: "/Luong/PPCChiaMuc", icon: "fa-layer-group", ten: "Phụ cấp theo mức" },
        { nhom: "④ Thang bảng lương · Phụ cấp · Cấu hình", url: "/KeToan/SoLuong?sheet=chl", icon: "fa-sliders-h", ten: "Cấu hình lương tháng (BH · OT · LTTV)" },
        { nhom: "④ Thang bảng lương · Phụ cấp · Cấu hình", url: "/NguoiKy/Index", icon: "fa-file-signature", ten: "Người ký biểu mẫu" }
    ];
    // Danh sách phẳng để điều hướng: mỗi mục (module + tab con) có 1 chỉ số data-i
    var NAV = [];
    (function buildNav() {
        MODULES.forEach(function (m) {
            m._i = NAV.length;
            NAV.push({ url: m.url, icon: m.icon, ten: m.ten, nhom: m.nhom });
            if (m.children && m.children.length) {
                m._kids = [];
                m.children.forEach(function (c) {
                    m._kids.push(NAV.length);
                    NAV.push({ url: c.url, icon: c.icon, ten: c.ten, nhom: m.nhom, parent: m.ten, parentIcon: m.icon });
                });
            }
        });
    })();
    var win = null, built = false, cur = -1;
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]; }); }
    function embed(url) { return url + (url.indexOf("?") >= 0 ? "&" : "?") + "sbembed=1&sbph=luong"; }
    function itemHtml(idx, icon, ten, extraCls, extraHtml) {
        return "<button type='button' class='ktw-item" + (extraCls ? " " + extraCls : "") + "' data-i='" + idx + "'>" +
            "<i class='fas " + (icon || 'fa-dot-circle') + "'></i><span>" + esc(ten) + "</span>" + (extraHtml || "") + "</button>";
    }
    function menuHtml() {
        var out = "", nhom = null, open = false;
        MODULES.forEach(function (m) {
            if (m.nhom !== nhom) {
                if (open) out += "</div></div>";
                nhom = m.nhom;
                out += "<div class='ktw-node open'><button type='button' class='ktw-grp'><span>" + esc(nhom) + "</span><i class='fas fa-chevron-down ktw-caret'></i></button><div class='ktw-children'>";
                open = true;
            }
            if (m.children && m.children.length) {
                out += "<div class='ktw-subnode open'>";
                out += itemHtml(m._i, m.icon, m.ten, "ktw-haskids", "<i class='fas fa-chevron-down ktw-subcaret' title='Thu gọn / mở các tab'></i>");
                out += "<div class='ktw-subchildren'>";
                m.children.forEach(function (c, k) { out += itemHtml(m._kids[k], c.icon, c.ten, "ktw-subitem"); });
                out += "</div></div>";
            } else {
                out += itemHtml(m._i, m.icon, m.ten);
            }
        });
        if (open) out += "</div></div>";
        return "<div class='ktw-tree'>" + out + "</div>";
    }
    function shellHtml() {
        return "<div class='ktw'>" +
            "<aside class='ktw-menu'>" +
            "<div class='ktw-menu-head'><i class='fas fa-coins'></i><span>Quản lý lương</span><button type='button' class='ktw-collapse' title='Thu gọn menu'><i class='fas fa-angle-double-left'></i></button></div>" +
            "<nav class='ktw-nav'>" + menuHtml() + "</nav>" +
            "</aside>" +
            "<div class='ktw-main'>" +
            "<div class='ktw-bar'>" +
            "<button type='button' class='ktw-expand' title='Mở menu'><i class='fas fa-bars'></i></button>" +
            "<button type='button' class='ktw-home' title='Về tổng quan Lương'><i class='fas fa-th-large'></i></button>" +
            "<nav class='ktw-crumb'></nav>" +
            "<button type='button' class='ktw-print' title='In báo cáo/màn hình hiện tại'><i class='fas fa-print'></i></button>" +
            "<button type='button' class='ktw-xls' title='Xuất Excel bảng hiện tại'><i class='fas fa-file-excel'></i></button>" +
            "</div>" +
            "<div class='ktw-body'><div class='ktw-load'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div><iframe class='ktw-frame' title='Nội dung Lương'></iframe></div>" +
            "</div>" +
            "</div>";
    }
    function setCrumb(i) {
        var c = win.element.find(".ktw-crumb");
        if (i < 0) { c.html("<span class='ktw-cur'><i class='fas fa-coins'></i> Lương · Tổng quan</span>"); return; }
        var m = NAV[i];
        var html = "<a class='ktw-c0' data-hub='1'><i class='fas fa-coins'></i> Lương</a><i class='fas fa-angle-right ktw-sep'></i>";
        if (m.parent) html += "<span class='ktw-cmid'><i class='fas " + m.parentIcon + "'></i> " + esc(m.parent) + "</span><i class='fas fa-angle-right ktw-sep'></i>";
        html += "<span class='ktw-cur'><i class='fas " + m.icon + "'></i> " + esc(m.ten) + "</span>";
        c.html(html);
    }
    function go(i) {
        if (!win) return;
        var frame = win.element.find(".ktw-frame")[0];
        var load = win.element.find(".ktw-load");
        if (!frame) return;
        load.show();
        frame.onload = function () { load.hide(); };
        var url = (i < 0) ? "/Luong" : (NAV[i] && NAV[i].url);
        if (!url) return;
        frame.src = embed(url);
        cur = i;
        win.element.find(".ktw-item").removeClass("on");
        if (i >= 0) win.element.find(".ktw-item[data-i='" + i + "']").addClass("on");
        setCrumb(i);
    }
    function build() {
        if (built) return; built = true;
        var host = $("<div id='lwHost'></div>").html(shellHtml());
        $("body").append(host);
        win = host.kendoWindow({
            title: "Quản lý lương",
            width: Math.min(1180, $(window).width() - 48),
            height: Math.min(720, $(window).height() - 90),
            resizable: true, draggable: true, modal: false,
            actions: ["Minimize", "Maximize", "Close"]
        }).data("kendoWindow");
        win.wrapper.find(".k-window-content").addClass("ktw-content");
        var el = win.element;
        // Caret tab con: chỉ thu/mở, không điều hướng
        el.on("click", ".ktw-subcaret", function (e) { e.stopPropagation(); $(this).closest(".ktw-subnode").toggleClass("open"); });
        el.on("click", ".ktw-item", function () { go(+$(this).attr("data-i")); if (window.innerWidth < 768) el.find(".ktw").addClass("ktw-mini"); });
        el.on("click", ".ktw-grp", function () { $(this).closest(".ktw-node").toggleClass("open"); });
        el.on("click", ".ktw-collapse", function () { el.find(".ktw").addClass("ktw-mini"); });
        el.on("click", ".ktw-expand", function () { el.find(".ktw").removeClass("ktw-mini"); });
        el.on("click", ".ktw-home, .ktw-c0, [data-hub]", function () { go(-1); });
        el.on("click", ".ktw-xls", function () {
            try {
                var doc = el.find(".ktw-frame")[0].contentDocument;
                var tbl = doc && (doc.querySelector(".k-grid-content table") || doc.querySelector(".k-grid table") || doc.querySelector("table.kt-report") || doc.querySelector("table.table") || doc.querySelector("table"));
                if (!tbl) { alert("Không tìm thấy bảng để xuất ở màn hình này."); return; }
                var ten = (NAV[cur] && NAV[cur].ten) || "BaoCao";
                var head = "<html xmlns:o='urn:schemas-microsoft-com:office:office' xmlns:x='urn:schemas-microsoft-com:office:excel'><head><meta charset='utf-8'><style>table{border-collapse:collapse}td,th{border:1px solid #ccc;padding:4px 8px;mso-number-format:'\\@'}</style></head><body>";
                var htmlOut = head + "<h3>" + ten + "</h3>" + tbl.outerHTML + "</body></html>";
                var blob = new Blob(["\ufeff" + htmlOut], { type: "application/vnd.ms-excel;charset=utf-8" });
                var a = d.createElement("a"); a.href = URL.createObjectURL(blob);
                a.download = "Luong_" + ten.replace(/[^\w]+/g, "_") + "_" + new Date().toISOString().slice(0, 10) + ".xls";
                d.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 1500);
            } catch (e) { alert("Không xuất được Excel: " + e.message); }
        });
    }
    function canhGiua() {
        if (!win) return;
        var ww = win.wrapper, wW = ww.outerWidth() || 1000, wH = ww.outerHeight() || 680;
        var vw = $(window).width(), vh = $(window).height();
        var st = $(window).scrollTop() || 0, sl = $(window).scrollLeft() || 0;
        win.setOptions({ position: { top: Math.max(8, st + Math.round((vh - wH) / 2)), left: Math.max(8, sl + Math.round((vw - wW) / 2)) } });
    }
    w.openLuong = function () {
        build();
        win.open();
        // 03/12/2026 NGUYÊN TẮC: cửa sổ phân hệ mở mặc định FULL màn hình (mọi thiết bị); căn giữa trước để nút «thu nhỏ lại» về đúng giữa
        canhGiua(); try { win.maximize(); } catch (e) { } if (window.innerWidth < 768) win.element.find(".ktw").addClass("ktw-mini");
        if (cur === -1) go(-1);
    };
    // Cho trang hub (nhúng trong iframe) gọi mở module trong cửa sổ cha
    w.sbLuongOpenUrl = function (url) {
        var i = -1; NAV.forEach(function (m, k) { if (m.url === url) i = k; });
        if (i >= 0) { if (!win) w.openLuong(); go(i); }
        else { if (!win) w.openLuong(); }
    };
    $(window).on("resize", function () { if (win && win.wrapper && win.wrapper.is(":visible") && !win.wrapper.hasClass("k-window-maximized")) canhGiua(); });
    // Chặn tile "Phân hệ Lương" trên tổ ong / link tới /Luong -> mở cửa sổ thay vì điều hướng
    d.addEventListener("click", function (ev) {
        var a = ev.target.closest && ev.target.closest("#sbToOng a[data-o='Quản lý lương'], #sbToOng a[data-o='Phân hệ Lương'], #sbToOng a[data-o='Bảng lương'], a[data-luong-window], a[href='/Luong'], a[href='/Luong/'], a[href='/Luong/Index']");
        if (!a) return;
        if (a.closest("#lwHost") || a.target === "_blank") return;
        ev.preventDefault(); ev.stopPropagation();
        w.openLuong();
    }, true);
})(window, document);
