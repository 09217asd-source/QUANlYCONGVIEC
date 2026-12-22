/* ===== SmartBee – Cửa sổ phân hệ Kế toán (resize/phóng to, menu + breadcrumb, nạp module qua iframe nhúng) ===== */
(function (w, d) {
    "use strict";
    var MODULES = [
        { nhom: "Tổng quan", url: "/KeToan/TongQuanTaiChinh", icon: "fa-chart-line", ten: "Tổng quan tài chính" },
        { nhom: "Nghiệp vụ", url: "/KeToan/ButToan", icon: "fa-file-alt", ten: "Chứng từ · Nhật ký chung" },
        { nhom: "Nghiệp vụ", url: "/KeToan/QuyTienMat", icon: "fa-wallet", ten: "Thu tiền · Quỹ, ngân hàng" },
        { nhom: "Nghiệp vụ", url: "/KeToan/ThuChi", icon: "fa-exchange-alt", ten: "Sổ thu chi (thu + chi)" },
        { nhom: "Nghiệp vụ", url: "/KeToan/DeXuatMuaHang", icon: "fa-shopping-cart", ten: "Đề xuất mua hàng" },
        { nhom: "Nghiệp vụ", url: "/KeToan/MuaHang", icon: "fa-file-invoice-dollar", ten: "Chi tiền · Phải trả người bán" },
        { nhom: "Nghiệp vụ", url: "/KeToan/DeNghiThanhToan", icon: "fa-money-check-alt", ten: "Đề nghị thanh toán" },
        { nhom: "Nghiệp vụ", url: "/KeToan/TamUng", icon: "fa-hand-holding-usd", ten: "Tạm ứng · Thanh toán tạm ứng" },
        { nhom: "Nghiệp vụ", url: "/KeToan/TaiSan", icon: "fa-boxes", ten: "Tài sản cố định · CCDC" },
        { nhom: "Nghiệp vụ", url: "/KeToan/TaiSanKhauHao", icon: "fa-business-time", ten: "Khấu hao · Phân bổ" },
        // Lương: tách từng tab của /Luong/QuanLyLuong (xem _PayrollTabs.cshtml) thành menu con riêng thuộc nhóm "Lương".
        // Mọi mục nằm trong KeToanController (view riêng Views/KeToan/PhanHe, dữ liệu dùng chung) → phân quyền theo phân hệ Kế toán.
        { nhom: "Lương", url: "/KeToan/SoLuong", icon: "fa-book-open", ten: "Sổ lương (tất cả sheet)", children: [
            { url: "/KeToan/SoLuong?sheet=ns3341&duyet=1", icon: "fa-check-double", ten: "Trình · duyệt lương tháng" },
            { url: "/KeToan/SoLuong?ct=1", icon: "fa-folder-open", ten: "Chứng từ lương theo tháng" },
            { url: "/KeToan/SoLuong?sheet=ns3341", icon: "fa-users", ten: "Lương chính thức (NS 3341)" },
            { url: "/KeToan/SoLuong?sheet=ctv", icon: "fa-user-tie", ten: "Lương CTV" },
            { url: "/KeToan/SoLuong?sheet=bhxh", icon: "fa-shield-alt", ten: "Trích nộp bảo hiểm" },
            { url: "/KeToan/SoLuong?sheet=themgio", icon: "fa-business-time", ten: "Phụ cấp thêm giờ" },
            { url: "/KeToan/SoLuong?sheet=thoivu", icon: "fa-people-carry", ten: "Thời vụ" },
            { url: "/KeToan/SoLuong?sheet=phong", icon: "fa-sitemap", ten: "Chi phí theo phòng" },
            { url: "/KeToan/SoLuong?sheet=tongcp", icon: "fa-calculator", ten: "Tổng hợp chi phí" },
            { url: "/KeToan/SoLuong?sheet=giocong", icon: "fa-clock", ten: "Thống kê giờ công" },
            { url: "/KeToan/SoLuong?sheet=ot", icon: "fa-stopwatch", ten: "Thống kê làm thêm giờ" },
            { url: "/KeToan/SoLuong?sheet=phieu", icon: "fa-receipt", ten: "Phiếu lương" },
            { url: "/KeToan/SoLuong?sheet=thang", icon: "fa-layer-group", ten: "Thang bảng lương" },
            { url: "/KeToan/SoLuong?sheet=quatrinh", icon: "fa-history", ten: "Quá trình thâm niên" },
            { url: "/KeToan/SoLuong?sheet=min", icon: "fa-money-bill-wave", ten: "Mức lương cơ sở" },
            { url: "/KeToan/SoLuong?sheet=biendong", icon: "fa-exchange-alt", ten: "Biến động nhân sự" },
            { url: "/KeToan/SoLuong?sheet=tlbh", icon: "fa-percent", ten: "Tỷ lệ trích nộp BH" },
            { url: "/KeToan/SoLuong?sheet=nhansu", icon: "fa-id-card", ten: "Nhân sự" },
            { url: "/KeToan/SoLuong?sheet=nhatky", icon: "fa-clipboard-list", ten: "Nhật ký thay đổi" } ] },
        // [02/12/2026] «Người duyệt lương» đã chuyển thành tab (chỉ ceo) trong Thông tin nhân sự — gỡ khỏi menu
        { nhom: "Lương", url: "/KeToan/BangLuong", icon: "fa-table", ten: "Bảng thanh toán lương" },
        { nhom: "Lương", url: "/KeToan/PhieuLuong", icon: "fa-receipt", ten: "Phiếu lương" },
        { nhom: "Lương", url: "/KeToan/TienLuong?tab=/Luong/LuongCoBan", icon: "fa-coins", ten: "Hệ số · Lương cơ bản" },
        { nhom: "Lương", url: "/KeToan/TienLuong?tab=/Luong/PCChiaMuc", icon: "fa-layer-group", ten: "Phụ cấp" },
        { nhom: "Lương", url: "/KeToan/TienLuong?tab=/Luong/TangCaThang", icon: "fa-business-time", ten: "Làm thêm giờ" },
        { nhom: "Lương", url: "/KeToan/TienLuong?tab=/Luong/GioCong", icon: "fa-clock", ten: "Bảng chấm công" },
        { nhom: "Lương", url: "/KeToan/TienLuong?tab=/Luong/BaoHiem", icon: "fa-shield-alt", ten: "Bảo hiểm · KPCĐ" },
        { nhom: "Lương", url: "/KeToan/TienLuong?tab=/Luong/TamUng", icon: "fa-hand-holding-usd", ten: "Tạm ứng (lương)" },
        { nhom: "Lương", url: "/KeToan/TienLuong?tab=/LuongKhoan/Index", icon: "fa-user-clock", ten: "Lương khoán · CTV" },
        { nhom: "Lương", url: "/KeToan/ThueTNCN", icon: "fa-file-invoice-dollar", ten: "Thuế TNCN" },
        { nhom: "Lương", url: "/KeToan/KhenThuong", icon: "fa-award", ten: "Khen thưởng · Kỷ luật" },
        // Hóa đơn điện tử (NĐ123/TT78) nằm hẳn trong phân hệ Kế toán: màn đầy đủ lập/sửa/xóa + bảng kê thuế
        { nhom: "Hóa đơn · Thuế", url: "/KeToan/HoaDonDienTu?tab=ra", icon: "fa-file-export", ten: "Hóa đơn đầu ra" },
        { nhom: "Hóa đơn · Thuế", url: "/KeToan/HoaDonDienTu?tab=vao", icon: "fa-file-import", ten: "Hóa đơn đầu vào" },
        { nhom: "Hóa đơn · Thuế", url: "/KeToan/HoaDonDienTu?tab=thue", icon: "fa-percent", ten: "Bảng kê thuế GTGT" },
        { nhom: "Hóa đơn · Thuế", url: "/KeToan/HoaDon", icon: "fa-list", ten: "Danh sách hóa đơn (tra cứu)" },
        { nhom: "Hóa đơn · Thuế", url: "/KeToan/DoiSoatNganHang", icon: "fa-university", ten: "Đối soát sao kê ngân hàng → phiếu thu" },
        { nhom: "Sổ sách · Báo cáo", url: "/KeToan/BaoCaoTaiChinh", icon: "fa-book", ten: "Báo cáo tài chính" },
        { nhom: "Sổ sách · Báo cáo", url: "/KeToan/QuanTri", icon: "fa-users-cog", ten: "Quản trị: doanh thu – chi phí theo khách hàng" },
        { nhom: "Danh mục", url: "/KeToan/NhomDoanhThu", icon: "fa-tags", ten: "Nhóm doanh thu · thuế GTGT gợi ý" },
        { nhom: "Danh mục", url: "/KeToan/HeThongTaiKhoan", icon: "fa-sitemap", ten: "Hệ thống tài khoản" }
    ];
    // [02/12] mục có children (Sổ lương → từng sheet) trải phẳng ngay dưới mục cha, thụt «›» — menu Kế toán không có cây con
    (function () { var f = []; MODULES.forEach(function (m) { f.push(m); (m.children || []).forEach(function (c) { f.push({ nhom: m.nhom, url: c.url, icon: c.icon, ten: "› " + c.ten }); }); }); MODULES.length = 0; Array.prototype.push.apply(MODULES, f); })();
    var win = null, built = false, cur = -1;
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]; }); }
    function embed(url) { return url + (url.indexOf("?") >= 0 ? "&" : "?") + "sbembed=1&sbph=ketoan"; }
    function menuHtml() {
        var out = "", nhom = null, open = false;
        MODULES.forEach(function (m, i) {
            if (m.nhom !== nhom) {
                if (open) out += "</div></div>";
                nhom = m.nhom;
                out += "<div class='ktw-node open'><button type='button' class='ktw-grp'><span>" + esc(nhom) + "</span><i class='fas fa-chevron-down ktw-caret'></i></button><div class='ktw-children'>";
                open = true;
            }
            out += "<button type='button' class='ktw-item' data-i='" + i + "'><i class='fas " + (m.icon || 'fa-dot-circle') + "'></i><span>" + esc(m.ten) + "</span></button>";
        });
        if (open) out += "</div></div>";
        return "<div class='ktw-tree'>" + out + "</div>";
    }
    function shellHtml() {
        return "<div class='ktw'>" +
            "<aside class='ktw-menu'>" +
            "<div class='ktw-menu-head'><i class='fas fa-calculator'></i><span>Phân hệ Kế toán</span><button type='button' class='ktw-collapse' title='Thu gọn menu'><i class='fas fa-angle-double-left'></i></button></div>" +
            "<nav class='ktw-nav'>" + menuHtml() + "</nav>" +
            "</aside>" +
            "<div class='ktw-main'>" +
            "<div class='ktw-bar'>" +
            "<button type='button' class='ktw-expand' title='Mở menu'><i class='fas fa-bars'></i></button>" +
            "<button type='button' class='ktw-home' title='Về tổng quan Kế toán'><i class='fas fa-th-large'></i></button>" +
            "<nav class='ktw-crumb'></nav>" +
            "<button type='button' class='ktw-print' title='In báo cáo/màn hình hiện tại'><i class='fas fa-print'></i></button>" +
            "<button type='button' class='ktw-xls' title='Xuất Excel bảng hiện tại'><i class='fas fa-file-excel'></i></button>" +
            "</div>" +
            "<div class='ktw-body'><div class='ktw-load'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div><iframe class='ktw-frame' title='Nội dung Kế toán'></iframe></div>" +
            "</div>" +
            "</div>";
    }
    function setCrumb(i) {
        var c = win.element.find(".ktw-crumb");
        if (i < 0) { c.html("<span class='ktw-cur'><i class='fas fa-calculator'></i> Kế toán · Tổng quan</span>"); return; }
        var m = MODULES[i];
        c.html("<a class='ktw-c0' data-hub='1'><i class='fas fa-calculator'></i> Kế toán</a>" +
            "<i class='fas fa-angle-right ktw-sep'></i>" +
            "<span class='ktw-cur'><i class='fas " + m.icon + "'></i> " + esc(m.ten) + "</span>");
    }
    function go(i) {
        if (!win) return;
        var frame = win.element.find(".ktw-frame")[0];
        var load = win.element.find(".ktw-load");
        if (!frame) return;
        load.show();
        frame.onload = function () { load.hide(); };
        var url = (i < 0) ? "/KeToan" : (MODULES[i] && MODULES[i].url);
        if (!url) return;
        frame.src = embed(url);
        cur = i;
        win.element.find(".ktw-item").removeClass("on");
        if (i >= 0) win.element.find(".ktw-item[data-i='" + i + "']").addClass("on");
        setCrumb(i);
    }
    function build() {
        if (built) return; built = true;
        var host = $("<div id='ktwHost'></div>").html(shellHtml());
        $("body").append(host);
        win = host.kendoWindow({
            title: "Phân hệ Kế toán",
            width: Math.min(1180, $(window).width() - 48),
            height: Math.min(720, $(window).height() - 90),
            resizable: true, draggable: true, modal: false,
            actions: ["Minimize", "Maximize", "Close"]
        }).data("kendoWindow");
        win.wrapper.find(".k-window-content").addClass("ktw-content");
        var el = win.element;
        el.on("click", ".ktw-item", function () { go(+$(this).attr("data-i")); if (window.innerWidth < 768) el.find(".ktw").addClass("ktw-mini"); });
        el.on("click", ".ktw-grp", function () { $(this).closest(".ktw-node").toggleClass("open"); });
        el.on("click", ".ktw-collapse", function () { el.find(".ktw").addClass("ktw-mini"); });
        el.on("click", ".ktw-expand", function () { el.find(".ktw").removeClass("ktw-mini"); });
        el.on("click", ".ktw-home, .ktw-c0, [data-hub]", function () { go(-1); });
        // In nội dung màn hiện tại: in THẲNG tài liệu trong iframe (cùng origin, không sandbox) thay vì in cả cửa sổ cha.
        el.on("click", ".ktw-print", function () {
            try {
                var f = el.find(".ktw-frame")[0];
                if (f && f.contentWindow) { f.contentWindow.focus(); f.contentWindow.print(); }
                else window.print();
            } catch (e) { try { window.print(); } catch (e2) { alert("Không in được màn hình này: " + e.message); } }
        });
        el.on("click", ".ktw-xls", function () {
            try {
                var doc = el.find(".ktw-frame")[0].contentDocument;
                var tbl = doc && (doc.querySelector(".k-grid-content table") || doc.querySelector(".k-grid table") || doc.querySelector("table.kt-report") || doc.querySelector(".kt-bc-panel:not([hidden]) table") || doc.querySelector("table.table") || doc.querySelector("table"));
                if (!tbl) { alert("Không tìm thấy bảng để xuất ở màn hình này."); return; }
                var ten = (MODULES[cur] && MODULES[cur].ten) || "BaoCao";
                var head = "<html xmlns:o='urn:schemas-microsoft-com:office:office' xmlns:x='urn:schemas-microsoft-com:office:excel'><head><meta charset='utf-8'><style>table{border-collapse:collapse}td,th{border:1px solid #ccc;padding:4px 8px;mso-number-format:'\\@'}</style></head><body>";
                var htmlOut = head + "<h3>" + ten + "</h3>" + tbl.outerHTML + "</body></html>";
                var blob = new Blob(["\ufeff" + htmlOut], { type: "application/vnd.ms-excel;charset=utf-8" });
                var a = d.createElement("a"); a.href = URL.createObjectURL(blob);
                a.download = "KeToan_" + ten.replace(/[^\w]+/g, "_") + "_" + new Date().toISOString().slice(0, 10) + ".xls";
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
    // url (tùy chọn): mở thẳng một chức năng trong cửa sổ, vd openKeToan("/KeToan/HoaDonDienTu?tab=thue")
    w.openKeToan = function (url) {
        build();
        win.open();
        // 03/12/2026 NGUYÊN TẮC: cửa sổ phân hệ mở mặc định FULL màn hình (mọi thiết bị); căn giữa trước để nút «thu nhỏ lại» về đúng giữa
        canhGiua(); try { win.maximize(); } catch (e) { } if (window.innerWidth < 768) win.element.find(".ktw").addClass("ktw-mini");
        var i = -1;
        if (url) { var u = String(url).toLowerCase(); MODULES.forEach(function (m, k) { if (i < 0 && m.url.toLowerCase() === u) i = k; }); }
        if (url && i < 0) { var f = win.element.find(".ktw-frame")[0]; if (f) { f.src = embed(url); setCrumb(-1); return; } }
        if (i >= 0) go(i); else if (cur === -1) go(-1);
    };
    // Căn giữa lại khi đổi kích thước màn hình (nếu cửa sổ đang mở, chưa phóng to)
    $(window).on("resize", function () { if (win && win.wrapper && win.wrapper.is(":visible") && !win.wrapper.hasClass("k-window-maximized")) canhGiua(); });
    // Chặn tile "Kế toán" trên tổ ong trang chủ -> mở cửa sổ thay vì điều hướng
    d.addEventListener("click", function (ev) {
        var a = ev.target.closest && ev.target.closest("#sbToOng a[data-o='Kế toán'], a[data-ketoan-window], a[href='/KeToan'], a[href='/KeToan/'], a[href='/KeToan/Index'], a[href='/keToan'], a[href='/ketoan'], a[href^='/HoaDonDienTu'], a[href^='/hoadondientu']");
        if (!a) return;
        // Liên kết cũ tới Hóa đơn điện tử -> mở trong cửa sổ Kế toán
        var hd = /^\/hoadondientu/i.test(a.getAttribute("href") || "");
        // Bỏ qua nếu đang ở TRONG cửa sổ (iframe nhúng xử lý riêng) hoặc link mở tab mới
        if (a.closest("#ktwHost") || a.target === "_blank") return;
        if (w.parent !== w) return;   // trong iframe: để điều hướng bình thường
        ev.preventDefault(); ev.stopPropagation();
        w.openKeToan(hd ? "/KeToan/HoaDonDienTu?tab=ra" : undefined);
    }, true);
})(window, document);

/* ===== SmartBee – Cửa sổ phân hệ QUẢN LÝ DỰ ÁN (giống Kế toán/Lương): menu theo vòng đời dự án + nạp màn sẵn có qua iframe nhúng ===== */
(function (w, d) {
    "use strict";
    // Màn của controller khác (Cây dự án, Kế hoạch, Hồ sơ, Theo dõi, Tiến độ, Thống kê, Chi phí…) = view riêng trong QuanLyDuAnController
    // (Views/DuAn/QuanLyDuAn/PhanHe, thanh tiêu đề mảnh + chú thích nghiệp vụ, dữ liệu dùng chung màn gốc) — giống phân hệ Kế toán.
    var MODULES = [
        { nhom: "Tổng quan", url: "/QuanLyDuAn/PhanHe", icon: "fa-th-large", ten: "Tổng quan dự án" },
        { nhom: "① Khởi tạo · Kế hoạch", url: "/QuanLyDuAn/CoHoi", icon: "fa-handshake", ten: "Cơ hội kinh doanh (CRM)" },
        { nhom: "① Khởi tạo · Kế hoạch", url: "/QuanLyDuAn/Index", icon: "fa-list-ul", ten: "Danh sách dự án" },
        { nhom: "① Khởi tạo · Kế hoạch", url: "/QuanLyDuAn/Index#cua-toi", icon: "fa-user-check", ten: "Dự án của tôi" },
        { nhom: "① Khởi tạo · Kế hoạch", url: "/QuanLyDuAn/CayDuAn", icon: "fa-sitemap", ten: "Cây dự án" },
        { nhom: "① Khởi tạo · Kế hoạch", url: "/QuanLyDuAn/KeHoach", icon: "fa-calendar-alt", ten: "Kế hoạch" },
        { nhom: "① Khởi tạo · Kế hoạch", url: "/QuanLyDuAn/PhanCong", icon: "fa-user-plus", ten: "Phân công dự án" },
        { nhom: "① Khởi tạo · Kế hoạch", url: "/QuanLyDuAn/KeHoachChiPhi", icon: "fa-file-invoice-dollar", ten: "Kế hoạch chi phí" },
        { nhom: "② Đấu thầu · Hợp đồng", url: "/QuanLyDuAn/PhanHeKhoi?w=dauthau", icon: "fa-gavel", ten: "Đấu thầu & hợp đồng" },
        { nhom: "② Đấu thầu · Hợp đồng", url: "/QuanLyDuAn/QuanLyGoiThau", icon: "fa-gavel", ten: "Quản lý gói thầu" },   // 04/12
        { nhom: "② Đấu thầu · Hợp đồng", url: "/QuanLyDuAn/QuanLyHopDong", icon: "fa-file-contract", ten: "Quản lý hợp đồng" },
        { nhom: "② Đấu thầu · Hợp đồng", url: "/QuanLyDuAn/Index#phuong-an", icon: "fa-file-signature", ten: "Phương án hợp đồng" },
        { nhom: "② Đấu thầu · Hợp đồng", url: "/QuanLyDuAn/HoSoDuAn", icon: "fa-folder-open", ten: "Hồ sơ dự án" },
        { nhom: "② Đấu thầu · Hợp đồng", url: "/QuanLyDuAn/HoSoQuyetToan", icon: "fa-file-signature", ten: "Hồ sơ quyết toán (phiếu giao nhận)" },
        { nhom: "② Đấu thầu · Hợp đồng", url: "/QuanLyDuAn/HoSoKyThuat", icon: "fa-drafting-compass", ten: "Hồ sơ kỹ thuật" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/TheoDoi", icon: "fa-route", ten: "Theo dõi dự án" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyCongViec/Index", icon: "fa-tasks", ten: "Công việc" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyCongViec/DuyetGioCong", icon: "fa-user-clock", ten: "Duyệt giờ công (timesheet)" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyCongViec/DinhMucNhapLieu", icon: "fa-stopwatch", ten: "Định mức giờ nhập liệu (tự ghi giờ)" },
        { nhom: "③ Triển khai · Theo dõi", url: "/ThongTinNhanSu/DiemDanhGia", icon: "fa-medal", ten: "Điểm đánh giá & tích luỹ" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/NguonLuc", icon: "fa-th", ten: "Điều phối nguồn lực (heatmap)" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/HoTro", icon: "fa-headset", ten: "Hỗ trợ khách hàng (SLA)" },
        { nhom: "③ Triển khai · Theo dõi", url: "/Home/HuongDan?nhom=K%E1%BB%B9%20thu%E1%BA%ADt", icon: "fa-microchip", ten: "Wiki kỹ thuật" },
        { nhom: "③ Triển khai · Theo dõi", url: "/Home/HuongDan?nhom=Quy%20tr%C3%ACnh%20n%E1%BB%99i%20b%E1%BB%99", icon: "fa-sitemap", ten: "Quy trình nội bộ" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/TienDo", icon: "fa-stream", ten: "Tiến độ dự án" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/Index#gantt", icon: "fa-stream", ten: "Sơ đồ Gantt dự án" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/Index#tu-duy", icon: "fa-brain", ten: "Sơ đồ tư duy dự án" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/Index#tep", icon: "fa-paperclip", ten: "Tệp dự án" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/ThongKe", icon: "fa-chart-bar", ten: "Thống kê dự án" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/Index#so-theo-doi", icon: "fa-book", ten: "Sổ theo dõi" },
        { nhom: "③ Triển khai · Theo dõi", url: "/QuanLyDuAn/Index#ban-do", icon: "fa-map-marked-alt", ten: "Bản đồ chủ đầu tư" },
        { nhom: "④ Tài chính · Hiệu quả", url: "/QuanLyDuAn/PhanHeKhoi?w=pl", icon: "fa-balance-scale", ten: "P&L dự án" },
        { nhom: "④ Tài chính · Hiệu quả", url: "/QuanLyDuAn/ThueBao", icon: "fa-sync-alt", ten: "Thuê bao & MRR/ARR" },
        { nhom: "④ Tài chính · Hiệu quả", url: "/QuanLyDuAn/ChiPhi", icon: "fa-coins", ten: "Chi phí dự án" },
        { nhom: "④ Tài chính · Hiệu quả", url: "/QuanLyDuAn/ChiPhiThucTe", icon: "fa-receipt", ten: "Ghi nhận chi phí thực tế" },
        { nhom: "④ Tài chính · Hiệu quả", url: "/QuanLyDuAn/DashboardTaiChinh", icon: "fa-chart-line", ten: "Tài chính dự án" },   // 07/12/2026 gom dashboard: tab của Tổng quan dự án
        { nhom: "④ Tài chính · Hiệu quả", url: "/QuanLyDuAn/PhanHeKhoi?w=diemhq", icon: "fa-star-half-alt", ten: "Điểm hiệu quả & quỹ thưởng" }
    ];
    // URL màn gốc → mục menu (view riêng trong QuanLyDuAnController)
    var BI_DANH = { "/cayduan/index": "/QuanLyDuAn/CayDuAn", "/kehoach/index": "/QuanLyDuAn/KeHoach", "/phancongduan/index": "/QuanLyDuAn/PhanCong",
        "/kehoachchiphi/index": "/QuanLyDuAn/KeHoachChiPhi", "/hosoduan/index": "/QuanLyDuAn/HoSoDuAn", "/hosoduan/quyettoan": "/QuanLyDuAn/HoSoQuyetToan", "/hosokythuat/index": "/QuanLyDuAn/HoSoKyThuat",
        "/theodoiduan/index": "/QuanLyDuAn/TheoDoi", "/tiendoduan/index": "/QuanLyDuAn/TienDo", "/thongkeduan/index": "/QuanLyDuAn/ThongKe",
        "/chiphiduan/index": "/QuanLyDuAn/ChiPhi", "/ghinhanchiphithucteduan/index": "/QuanLyDuAn/ChiPhiThucTe" };
    // Tìm mục menu theo url (bỏ origin, sbembed/sbph; không phân biệt hoa thường; /X = /X/Index). -1 nếu không có.
    function timMuc(url) {
        if (!url) return -1;
        var u = String(url).replace(/^https?:\/\/[^\/]+/i, ""), h = "", k = u.indexOf("#");
        if (k >= 0) { h = u.slice(k); u = u.slice(0, k); }
        u = u.replace(/([?&])(sbembed|sbph)=[^&]*/gi, "$1").replace(/[?&]+$/, "").replace(/\?&+/, "?").toLowerCase();
        if (/^\/[a-z0-9_]+$/.test(u)) u += "/index";
        if (BI_DANH[u]) u = BI_DANH[u].toLowerCase();
        u += h.toLowerCase();
        for (var i = 0; i < MODULES.length; i++) if (MODULES[i].url.toLowerCase() === u) return i;
        return -1;
    }
    var win = null, built = false, cur = -2;
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]; }); }
    // giữ phần #hash ở cuối (màn Danh sách dự án mở thẳng tab theo hash)
    function embed(url) { var p = url.split("#"); return p[0] + (p[0].indexOf("?") >= 0 ? "&" : "?") + "sbembed=1&sbph=duan" + (p[1] ? "#" + p[1] : ""); }
    function menuHtml() {
        var out = "", nhom = null;
        MODULES.forEach(function (m, i) {
            if (m.nhom !== nhom) {
                if (nhom !== null) out += "</div></div>";
                nhom = m.nhom;
                out += "<div class='ktw-node open'><button type='button' class='ktw-grp'><span>" + esc(nhom) + "</span><i class='fas fa-chevron-down ktw-caret'></i></button><div class='ktw-children'>";
            }
            out += "<button type='button' class='ktw-item' data-i='" + i + "'><i class='fas " + m.icon + "'></i><span>" + esc(m.ten) + "</span></button>";
        });
        if (nhom !== null) out += "</div></div>";
        return "<div class='ktw-tree'>" + out + "</div>";
    }
    function shellHtml() {
        return "<div class='ktw'>" +
            "<aside class='ktw-menu'><div class='ktw-menu-head'><i class='fas fa-project-diagram'></i><span>Quản lý dự án</span><button type='button' class='ktw-collapse' title='Thu gọn menu'><i class='fas fa-angle-double-left'></i></button></div>" +
            "<nav class='ktw-nav'>" + menuHtml() + "</nav></aside>" +
            "<div class='ktw-main'><div class='ktw-bar'>" +
            "<button type='button' class='ktw-expand' title='Mở menu'><i class='fas fa-bars'></i></button>" +
            "<button type='button' class='ktw-home' title='Về tổng quan dự án'><i class='fas fa-th-large'></i></button>" +
            "<nav class='ktw-crumb'></nav>" +
            "<button type='button' class='ktw-newtab' title='Mở màn hiện tại ở trang riêng'><i class='fas fa-external-link-alt'></i></button>" +
            "</div><div class='ktw-body'><div class='ktw-load'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div><iframe class='ktw-frame' title='Nội dung Quản lý dự án'></iframe></div></div>" +
            "</div>";
    }
    function setCrumb(i) {
        var c = win.element.find(".ktw-crumb");
        if (i <= 0) { c.html("<span class='ktw-cur'><i class='fas fa-project-diagram'></i> Quản lý dự án · Tổng quan</span>"); return; }
        var m = MODULES[i];
        c.html("<a class='ktw-c0' data-hub='1'><i class='fas fa-project-diagram'></i> Quản lý dự án</a><i class='fas fa-angle-right ktw-sep'></i><span class='ktw-cur'><i class='fas " + m.icon + "'></i> " + esc(m.ten) + "</span>");
    }
    function moUrl(url, i) {
        var frame = win.element.find(".ktw-frame")[0], load = win.element.find(".ktw-load");
        if (!frame) return;
        load.show(); frame.onload = function () { load.hide(); };
        frame.src = embed(url);
        cur = i; win._url = url;
        win.element.find(".ktw-item").removeClass("on");
        if (i >= 0) win.element.find(".ktw-item[data-i='" + i + "']").addClass("on");
        setCrumb(i);
    }
    function go(i) { if (win && MODULES[i]) moUrl(MODULES[i].url, i); }
    function build() {
        if (built) return; built = true;
        var host = $("<div id='daw360Host'></div>").html(shellHtml());
        $("body").append(host);
        win = host.kendoWindow({
            title: "Phân hệ Quản lý dự án",
            width: Math.min(1240, $(window).width() - 48), height: Math.min(760, $(window).height() - 90),
            resizable: true, draggable: true, modal: false, actions: ["Minimize", "Maximize", "Close"]
        }).data("kendoWindow");
        win.wrapper.find(".k-window-content").addClass("ktw-content");
        var el = win.element;
        el.on("click", ".ktw-item", function () { go(+$(this).attr("data-i")); if (window.innerWidth < 768) el.find(".ktw").addClass("ktw-mini"); });
        el.on("click", ".ktw-grp", function () { $(this).closest(".ktw-node").toggleClass("open"); });
        el.on("click", ".ktw-collapse", function () { el.find(".ktw").addClass("ktw-mini"); });
        el.on("click", ".ktw-expand", function () { el.find(".ktw").removeClass("ktw-mini"); });
        el.on("click", ".ktw-home, .ktw-c0, [data-hub]", function () { go(0); });
        el.on("click", ".ktw-newtab", function () { if (win._url) w.open(win._url, "_blank"); });
    }
    function canhGiua() {
        var ww = win.wrapper, wW = ww.outerWidth() || 1100, wH = ww.outerHeight() || 700, vw = $(window).width(), vh = $(window).height();
        win.setOptions({ position: { top: Math.max(8, ($(window).scrollTop() || 0) + Math.round((vh - wH) / 2)), left: Math.max(8, ($(window).scrollLeft() || 0) + Math.round((vw - wW) / 2)) } });
    }
    // url (tùy chọn): mở thẳng một chức năng, vd openDuAn("/QuanLyDuAn/PhanHeKhoi?w=pl")
    w.openDuAn = function (url) {
        build(); win.open();
        // 03/12/2026 NGUYÊN TẮC: cửa sổ phân hệ mở mặc định FULL màn hình (mọi thiết bị); căn giữa trước để nút «thu nhỏ lại» về đúng giữa
        canhGiua(); try { win.maximize(); } catch (e) { } if (window.innerWidth < 768) win.element.find(".ktw").addClass("ktw-mini");
        var i = timMuc(url);
        if (url && i < 0) moUrl(url, -1); else if (i >= 0) go(i); else if (cur === -2) go(0);
    };
    w.sbDuAnOpenUrl = function (url) { w.openDuAn(url); };
    // Link bên trong màn nhúng (vd Kế hoạch chi phí → Ghi nhận chi phí thực tế) mở đúng mục menu của cửa sổ, kể cả khi trỏ URL màn gốc.
    // Trả true nếu đã mở trong cửa sổ; false để trang tự điều hướng như thường.
    w.sbDuAnMoNeuCo = function (url) { var i = timMuc(url); if (i < 0 || !win) return false; go(i); return true; };   // trang tổng quan (trong iframe) gọi để mở chức năng trên cửa sổ cha
    $(window).on("resize", function () { if (win && win.wrapper && win.wrapper.is(":visible") && !win.wrapper.hasClass("k-window-maximized")) canhGiua(); });
    // Ô tổ ong "Dự án" (và "Đấu thầu" cũ) trên trang chủ + liên kết có data-duan-window -> mở cửa sổ phân hệ
    d.addEventListener("click", function (ev) {
        var a = ev.target.closest && ev.target.closest("#sbToOng a[data-o='Dự án'], #sbToOng a[data-o='Đấu thầu'], a[data-duan-window], a[href='/QuanLyDuAn/PhanHe']");
        if (!a || a.target === "_blank" || a.closest("#daw360Host")) return;
        if (w.parent !== w) return;   // trong iframe: điều hướng bình thường
        ev.preventDefault(); ev.stopPropagation();
        w.openDuAn(a.getAttribute("data-o") === "Đấu thầu" ? "/QuanLyDuAn/PhanHeKhoi?w=dauthau" : undefined);
    }, true);
})(window, document);

/* ===== Màn Kế toán NHÚNG (trong cửa sổ phân hệ): ẩn các nút/link mở sang trang/module KHÁC hoặc tab mới
   cho gọn thao tác (yêu cầu 30/11). Giữ các route thuộc mảng kế toán/lương/hoá đơn để không vỡ điều hướng nội bộ
   (vd tab Tiền lương dùng /Payroll). Reversible: gắn data-sb-anlinkout + display:none. ===== */
(function (w, d) {
    try {
        var q = new URLSearchParams(w.location.search);
        if (q.get("sbembed") !== "1" || (q.get("sbph") || "") !== "ketoan") return;
        var GIU = /^\/(KeToan|HoaDonDienTu|Payroll|Luong|LuongKhoan|KhenThuongKyLuat|QuanLyThu|QuanLyChi|QuanLyTamUng|BangLuong|PhieuInLuong|DashBoardTaiChinh|DeXuatMuaHang)(\/|\?|#|$)/i;
        function an() {
            d.querySelectorAll("a[href]:not([data-sb-anlinkout])").forEach(function (a) {
                var href = a.getAttribute("href") || "";
                if (!href || href.charAt(0) === "#" || /^(javascript:|mailto:|tel:)/i.test(href)) return;
                var ngoai = a.target === "_blank";
                if (!ngoai && /^\/[A-Za-z]/.test(href)) ngoai = !GIU.test(href);
                if (!ngoai && /^https?:\/\//i.test(href)) ngoai = href.indexOf("//" + w.location.host) < 0;
                if (ngoai) { a.setAttribute("data-sb-anlinkout", "1"); a.style.display = "none"; }
            });
        }
        function chay() { an(); setTimeout(an, 600); setTimeout(an, 1800); }
        if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", chay); else chay();
    } catch (e) { }
})(window, document);
