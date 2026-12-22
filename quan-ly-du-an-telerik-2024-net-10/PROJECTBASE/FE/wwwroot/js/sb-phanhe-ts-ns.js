/* ===== SmartBee – Factory cửa sổ phân hệ (dùng chung CSS ktw-*, mỗi phân hệ 1 host riêng).
   Dựng theo đúng mẫu đã chạy của sb-ketoan.js (Kế toán/Dự án). Áp cho: Quản lý tài sản, Nhân sự. ===== */
(function (w, d) {
    "use strict";
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]; }); }

    // Lối PHỤ dùng chung: chèn nút góc "mở cửa sổ phân hệ" lên 1 ô tổ ong; THÂN ô vẫn mở thẳng màn chính như cũ.
    // selector: ô tổ ong; moCuaSo: hàm mở cửa sổ phân hệ; nhan: tên phân hệ (tooltip). Dùng cho cả factory lẫn các cửa sổ dựng ở file khác (Kế toán/Dự án/Lương).
    w.sbChenNutPhanHe = function (selector, moCuaSo, nhan) {
        if (!selector || typeof moCuaSo !== "function") return;
        function themNut() {
            var tile = document.querySelector(selector);
            if (!tile || tile.querySelector(".sb-ph-nut")) return true;
            if (getComputedStyle(tile).position === "static") tile.style.position = "relative";
            var btn = document.createElement("span");
            btn.className = "sb-ph-nut";
            btn.setAttribute("role", "button"); btn.setAttribute("tabindex", "0");
            btn.title = "Mở cửa sổ phân hệ " + (nhan || "");
            btn.innerHTML = '<i class="fas fa-external-link-alt" aria-hidden="true"></i>';
            // Ô tổ ong là LỤC GIÁC đỉnh phẳng: góc chữ nhật bị vát cắt -> đặt nút ở CHÍNH GIỮA mép trên (vùng còn thấy, phía trên icon).
            btn.style.cssText = "position:absolute;top:8px;left:50%;transform:translateX(-50%);z-index:30;width:22px;height:22px;display:flex;align-items:center;justify-content:center;border-radius:50%;background:#fff;color:var(--primary-color,#3166B3);border:1px solid rgba(0,0,0,.08);cursor:pointer;font-size:10px;line-height:1;transition:transform .15s,box-shadow .15s;box-shadow:0 1px 5px rgba(0,0,0,.25)";
            btn.onmouseenter = function () { btn.style.transform = "translateX(-50%) scale(1.14)"; btn.style.boxShadow = "0 2px 9px rgba(0,0,0,.33)"; };
            btn.onmouseleave = function () { btn.style.transform = "translateX(-50%)"; btn.style.boxShadow = "0 1px 5px rgba(0,0,0,.25)"; };
            function mo(e) { e.preventDefault(); e.stopPropagation(); try { moCuaSo(); } catch (err) { } }
            btn.addEventListener("click", mo);
            btn.addEventListener("keydown", function (e) { if (e.key === "Enter" || e.key === " ") mo(e); });
            tile.appendChild(btn);
            return true;
        }
        var n = 0;
        function thu() { if (themNut() || ++n > 20) return; setTimeout(thu, 300); }
        if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", thu); else thu();
    };

    w.SBModuleWindow = function (cfg) {
        var MODULES = cfg.modules || [];
        var win = null, built = false, cur = -1;
        // URL màn gốc (controller khác) → mục menu (view bọc trong controller gốc phân hệ). Tìm mục theo URL đã chuẩn hóa:
        // bỏ origin, bỏ sbembed/sbph, không phân biệt hoa thường, bỏ "/Index" ở cuối (/X/Index = /X). -1 nếu không có.
        function goc(url) {
            var u = String(url || "").replace(/^https?:\/\/[^\/]+/i, ""), h = "", k = u.indexOf("#");
            if (k >= 0) { h = u.slice(k); u = u.slice(0, k); }
            u = u.replace(/([?&])(sbembed|sbph)=[^&]*/gi, "$1").replace(/[?&]+$/, "").replace(/\?&+/, "?").toLowerCase().replace(/\/index(?=$|\?)/, "").replace(/\/+$/, "");
            return { u: u, h: h.toLowerCase() };
        }
        var BI_DANH = {}; Object.keys(cfg.biDanh || {}).forEach(function (k) { BI_DANH[goc(k).u] = cfg.biDanh[k]; });
        function chuan(url) { var g = goc(url); if (BI_DANH[g.u]) g = goc(BI_DANH[g.u]); return g.u + g.h; }
        function timMuc(url) { if (!url) return -1; var u = chuan(url); for (var i = 0; i < MODULES.length; i++) if (chuan(MODULES[i].url) === u) return i; return -1; }
        function embed(url) { var p = String(url).split("#"); return p[0] + (p[0].indexOf("?") >= 0 ? "&" : "?") + "sbembed=1&sbph=" + cfg.sbph + (p[1] ? "#" + p[1] : ""); }
        function menuHtml() {
            var out = "", nhom = null;
            MODULES.forEach(function (m, i) {
                if (m.nhom !== nhom) {
                    if (nhom !== null) out += "</div></div>";
                    nhom = m.nhom;
                    out += "<div class='ktw-node open'><button type='button' class='ktw-grp'><span>" + esc(nhom) + "</span><i class='fas fa-chevron-down ktw-caret'></i></button><div class='ktw-children'>";
                }
                out += "<button type='button' class='ktw-item' data-i='" + i + "'><i class='fas " + (m.icon || 'fa-dot-circle') + "'></i><span>" + esc(m.ten) + "</span></button>";
            });
            if (nhom !== null) out += "</div></div>";
            return "<div class='ktw-tree'>" + out + "</div>";
        }
        function shellHtml() {
            return "<div class='ktw'><aside class='ktw-menu'>" +
                "<div class='ktw-menu-head'><i class='fas " + cfg.headIcon + "'></i><span>" + esc(cfg.homeLabel) + "</span><button type='button' class='ktw-collapse' title='Thu gọn menu'><i class='fas fa-angle-double-left'></i></button></div>" +
                "<nav class='ktw-nav'>" + menuHtml() + "</nav></aside>" +
                "<div class='ktw-main'><div class='ktw-bar'>" +
                "<button type='button' class='ktw-expand' title='Mở menu'><i class='fas fa-bars'></i></button>" +
                "<button type='button' class='ktw-home' title='Về đầu phân hệ'><i class='fas fa-th-large'></i></button>" +
                "<nav class='ktw-crumb'></nav>" +
                "<button type='button' class='ktw-newtab' title='Mở màn hiện tại ở trang riêng'><i class='fas fa-external-link-alt'></i></button>" +
                "</div><div class='ktw-body'><div class='ktw-load'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div><div class='ktw-hub' hidden></div><iframe class='ktw-frame' title='" + esc(cfg.homeLabel) + "'></iframe></div></div></div>";
        }
        function setCrumb(i) {
            var c = win.element.find(".ktw-crumb");
            if (i < 0) { c.html("<span class='ktw-cur'><i class='fas " + cfg.headIcon + "'></i> " + esc(cfg.homeLabel) + "</span>"); return; }
            var m = MODULES[i];
            c.html("<a class='ktw-c0' data-hub='1'><i class='fas " + cfg.headIcon + "'></i> " + esc(cfg.homeLabel) + "</a><i class='fas fa-angle-right ktw-sep'></i><span class='ktw-cur'><i class='fas " + m.icon + "'></i> " + esc(m.ten) + "</span>");
        }
        // Trang ĐẦU phân hệ = tổ ong dựng từ chính menu (site.js sbToOngHoa); menu trái vẫn là điều hướng chính
        function hub() {
            if (!win) return;
            var h = win.element.find(".ktw-hub");
            if (!h.data("dung")) {
                var nhom = {}, thu = [];
                MODULES.forEach(function (m, i) { if (!nhom[m.nhom]) { nhom[m.nhom] = []; thu.push(m.nhom); } nhom[m.nhom].push(i); });
                h.html("<div class='ktw-hub-in' data-sb-to-ong>" + thu.map(function (g) {
                    return "<section class='ktw-hub-nhom'><h3>" + esc(g) + "</h3><div class='row'>" + nhom[g].map(function (i) {
                        var m = MODULES[i]; return "<a class='sb-mod' href='" + esc(m.url) + "' data-url='" + esc(m.url) + "' data-i='" + i + "'><i class='fas " + (m.icon || "fa-dot-circle") + "'></i><b class='font-weight-bold'>" + esc(m.ten) + "</b></a>";
                    }).join("") + "</div></section>";
                }).join("") + "</div>").data("dung", true);
                if (w.sbToOngHoa) w.sbToOngHoa(h.find("[data-sb-to-ong]")[0]);
            }
            win.element.find(".ktw-frame").hide(); win.element.find(".ktw-load").hide(); h.prop("hidden", false);
            win.element.find(".ktw-item").removeClass("on"); cur = -1; win._url = null; setCrumb(-1);
        }
        function go(i) {
            if (!win || !MODULES[i]) return;
            win.element.find(".ktw-hub").prop("hidden", true); win.element.find(".ktw-frame").show();
            var frame = win.element.find(".ktw-frame")[0], load = win.element.find(".ktw-load");
            if (!frame) return;
            load.show(); frame.onload = function () { load.hide(); };
            frame.src = embed(MODULES[i].url); cur = i; win._url = MODULES[i].url;
            win.element.find(".ktw-item").removeClass("on").filter("[data-i='" + i + "']").addClass("on");
            setCrumb(i);
        }
        function build() {
            if (built) return; built = true;
            var host = $("<div id='" + cfg.hostId + "'></div>").html(shellHtml());
            $("body").append(host);
            win = host.kendoWindow({
                title: cfg.title,
                width: Math.min(1180, $(window).width() - 48), height: Math.min(720, $(window).height() - 90),
                resizable: true, draggable: true, modal: false, actions: ["Minimize", "Maximize", "Close"]
            }).data("kendoWindow");
            win.wrapper.find(".k-window-content").addClass("ktw-content");
            var el = win.element;
            el.on("click", ".ktw-item", function () { go(+$(this).attr("data-i")); if (window.innerWidth < 768) el.find(".ktw").addClass("ktw-mini"); });
            el.on("click", ".ktw-grp", function () { $(this).closest(".ktw-node").toggleClass("open"); });
            el.on("click", ".ktw-collapse", function () { el.find(".ktw").addClass("ktw-mini"); });
            el.on("click", ".ktw-expand", function () { el.find(".ktw").removeClass("ktw-mini"); });
            el.on("click", ".ktw-home, .ktw-c0, [data-hub]", function () { hub(); });
            el.on("click", ".ktw-hub a.sb-mod", function (e) { e.preventDefault(); var k = timMuc($(this).attr("data-url")); if (k >= 0) go(k); });
            el.on("click", ".ktw-newtab", function () { if (win._url) w.open(win._url, "_blank"); });
        }
        function canhGiua() {
            if (!win) return;
            var ww = win.wrapper, wW = ww.outerWidth() || 1000, wH = ww.outerHeight() || 680, vw = $(window).width(), vh = $(window).height();
            win.setOptions({ position: { top: Math.max(8, ($(window).scrollTop() || 0) + Math.round((vh - wH) / 2)), left: Math.max(8, ($(window).scrollLeft() || 0) + Math.round((vw - wW) / 2)) } });
        }
        var api = function (url) {
            build(); win.open();
            // 03/12/2026 NGUYÊN TẮC: cửa sổ phân hệ mở mặc định FULL màn hình (mọi thiết bị); căn giữa trước để nút «thu nhỏ lại» về đúng giữa
        canhGiua(); try { win.maximize(); } catch (e) { } if (window.innerWidth < 768) win.element.find(".ktw").addClass("ktw-mini");
            var i = timMuc(url);
            if (url && i < 0) { var f = win.element.find(".ktw-frame")[0]; if (f) { win.element.find(".ktw-hub").prop("hidden", true); $(f).show(); f.src = embed(url); win._url = url; setCrumb(-1); return; } }
            if (i >= 0) go(i); else hub();
        };
        w[cfg.openName] = api;
        // Link bên trong màn nhúng (view bọc _Khung gọi parent["sbMoNeuCo_" + sbph]) mở đúng mục menu của cửa sổ; false = để trang tự điều hướng
        w["sbMoNeuCo_" + cfg.sbph] = function (url) { var i = timMuc(url); if (i < 0 || !win) return false; go(i); return true; };
        $(window).on("resize", function () { if (win && win.wrapper && win.wrapper.is(":visible") && !win.wrapper.hasClass("k-window-maximized")) canhGiua(); });
        // Chặn ô tổ ong / liên kết của phân hệ trên trang chủ -> mở cửa sổ thay vì điều hướng
        if (cfg.triggers) {
            d.addEventListener("click", function (ev) {
                var a = ev.target.closest && ev.target.closest(cfg.triggers);
                if (!a || a.target === "_blank" || a.closest("#" + cfg.hostId)) return;
                if (w.parent !== w) return;   // trong iframe: điều hướng bình thường
                ev.preventDefault(); ev.stopPropagation();
                api();
            }, true);
        }
        // Lối PHỤ: nút góc trên ô tổ ong (cfg.nutTile) -> mở cửa sổ phân hệ; THÂN ô vẫn mở thẳng màn chính như cũ.
        if (cfg.nutTile) w.sbChenNutPhanHe(cfg.nutTile, api, cfg.homeLabel);
    };

    // ===== Phân hệ QUẢN LÝ TÀI SẢN =====
    w.SBModuleWindow({
        hostId: "tsHost", sbph: "taisan", title: "Phân hệ Quản lý tài sản", headIcon: "fa-boxes", homeLabel: "Quản lý tài sản", openName: "openTaiSan",
        // Tile "Tài sản" mở THẲNG màn chính như cũ; nút góc (nutTile) mở cửa sổ phân hệ (lối phụ).
        triggers: "a[data-taisan-window]",
        nutTile: "#sbToOng a[data-o='Tài sản']",
        modules: [
            { nhom: "Tài sản", url: "/ThongTinTaiSan/Index", icon: "fa-boxes", ten: "Danh sách tài sản" },
            { nhom: "Tài sản", url: "/ThongTinTaiSan/DangQuanLy", icon: "fa-clipboard-check", ten: "Tài sản đang quản lý" },
            { nhom: "Tài sản", url: "/ThongTinTaiSan/CanXuLy", icon: "fa-exclamation-triangle", ten: "Tài sản cần xử lý" },
            { nhom: "Tài sản", url: "/ThongTinTaiSan/QuanLyXe", icon: "fa-car", ten: "Quản lý xe" },
            { nhom: "Tài sản", url: "/ThongTinTaiSan/BaoTri", icon: "fa-tools", ten: "Bảo trì tài sản" },
            { nhom: "Tài sản", url: "/ThongTinTaiSan/GiaoNhanXe", icon: "fa-car-side", ten: "Giao nhận xe · giấy tờ & hạn" },      // 06/12/2026 Google Sheet «giao XE oto»
            { nhom: "Tài sản", url: "/ThongTinTaiSan/MuaGiao", icon: "fa-dolly", ten: "Mua & giao thiết bị theo dự án" },        // 06/12/2026 Google Sheet «mua ts»
            { nhom: "Kế toán tài sản", url: "/ThongTinTaiSan/TaiSanKeToan", icon: "fa-landmark", ten: "TSCĐ · CCDC (sổ kế toán)" },
            { nhom: "Kế toán tài sản", url: "/ThongTinTaiSan/KhauHao", icon: "fa-business-time", ten: "Khấu hao · Phân bổ" },
            { nhom: "Danh mục", url: "/ThongTinTaiSan/ChungLoai", icon: "fa-sitemap", ten: "Chủng loại tài sản" }
        ],
        // Màn gốc → view bọc trong ThongTinTaiSanController (ThongTinTaiSanController.PhanHe.cs)
        biDanh: { "/taisandangquanly/index": "/ThongTinTaiSan/DangQuanLy", "/taisancanxuly/index": "/ThongTinTaiSan/CanXuLy", "/quanlyxe/index": "/ThongTinTaiSan/QuanLyXe",
            "/chungloaitaisan/index": "/ThongTinTaiSan/ChungLoai", "/ketoan/taisan/index": "/ThongTinTaiSan/TaiSanKeToan", "/ketoan/taisankhauhao/index": "/ThongTinTaiSan/KhauHao" }
    });

    // ===== Phân hệ NHÂN SỰ =====
    w.SBModuleWindow({
        hostId: "nsHost", sbph: "nhansu", title: "Phân hệ Nhân sự", headIcon: "fa-users", homeLabel: "Nhân sự", openName: "openNhanSu",
        // Tile "Nhân sự" mở THẲNG màn chính như cũ; nút góc (nutTile) mở cửa sổ phân hệ (lối phụ).
        triggers: "a[data-nhansu-window]",
        nutTile: "#sbToOng a[data-o='Nhân sự']",
        // 06/12/2026 — nhóm lại theo Google Sheet vận hành, sheet «fixx smartbee» (DOCUMENTS/RaSoat_LuongGoogleSheet_06-12.md mục 1):
        // 01 Tổng quan nhân sự · 02 Thông tin nhân sự · 03 Chấm công – Thu nhập · 04 Khen thưởng – Kỷ luật · 05 Báo cáo – Thống kê · Danh mục – Thiết lập.
        // Giữ đủ các mục cũ; mục mới mở MÀN GỐC (quyền của màn gốc, không tạo quyền mới). Menu trái (SYS_MENU) giữ nguyên.
        modules: [
            // 07/12/2026 gom dashboard (chủ dự án duyệt bỏ mục trùng): «Dashboard nhân sự» nay là tab «Cảnh báo & thống kê» của Tổng quan nhân sự → một mục
            { nhom: "01. Tổng quan nhân sự", url: "/ThongTinNhanSu/TongQuanNhanSu", icon: "fa-chart-pie", ten: "Tổng quan nhân sự (theo tháng · cảnh báo & thống kê)" },
            { nhom: "01. Tổng quan nhân sự", url: "/ThongTinNhanSu/KhaiBaoToChuc", icon: "fa-sitemap", ten: "Cơ cấu tổ chức (phòng · loại HĐ · chức vụ · VTVL)" },
            { nhom: "01. Tổng quan nhân sự", url: "/ViTriViecLam/Index", icon: "fa-briefcase", ten: "Vị trí việc làm" },
            { nhom: "01. Tổng quan nhân sự", url: "/Luong/SoLuong?sheet=biendong", icon: "fa-exchange-alt", ten: "Biến động nhân sự" },
            { nhom: "01. Tổng quan nhân sự", url: "/ThongTinNhanSu/NguonLuc", icon: "fa-th", ten: "Điều phối nguồn lực" },
            { nhom: "01. Tổng quan nhân sự", url: "/ThongTinNhanSu/TuyenDung", icon: "fa-user-plus", ten: "Tuyển dụng" },
            { nhom: "02. Thông tin nhân sự", url: "/ThongTinNhanSu/Index", icon: "fa-id-card", ten: "Hồ sơ nhân sự (hợp đồng lao động ở tab Hợp đồng)" },
            { nhom: "02. Thông tin nhân sự", url: "/ThongTinNhanSu/PhuLucHopDong", icon: "fa-file-contract", ten: "Hợp đồng · phụ lục (gia hạn · điều chỉnh lương)" },
            { nhom: "02. Thông tin nhân sự", url: "/Luong/PBaoHiem", icon: "fa-shield-alt", ten: "Bảo hiểm (bảng kê trích nộp theo lương)" },
            { nhom: "02. Thông tin nhân sự", url: "/ThongTinNhanSu/QuyetDinhNhanSu", icon: "fa-file-signature", ten: "Quyết định nhân sự (bổ nhiệm · điều chuyển · nghỉ việc)" },
            { nhom: "02. Thông tin nhân sự", url: "/ThongTinNhanSu/DaoTao", icon: "fa-graduation-cap", ten: "Đào tạo · bồi dưỡng" },
            { nhom: "02. Thông tin nhân sự", url: "/ThongTinNhanSu/KyNang", icon: "fa-user-graduate", ten: "Ma trận kỹ năng" },
            { nhom: "03. Chấm công – Thu nhập", url: "/DuLieuChamCong/Index", icon: "fa-fingerprint", ten: "Dữ liệu chấm công cá nhân" },
            { nhom: "03. Chấm công – Thu nhập", url: "/ChamCongTaiHienTruong/Index", icon: "fa-map-marker-alt", ten: "Chấm công tại hiện trường" },
            { nhom: "03. Chấm công – Thu nhập", url: "/Luong/ChamCongThang", icon: "fa-calendar-alt", ten: "Chấm công – Thu nhập (bảng công tháng)" },   // 06/12/2026
            { nhom: "03. Chấm công – Thu nhập", url: "/QuanLyChamCong/Index", icon: "fa-calendar-check", ten: "Quản lý chấm công" },
            { nhom: "03. Chấm công – Thu nhập", url: "/LamViecTaiNha/Index", icon: "fa-laptop-house", ten: "Làm việc tại nhà" },
            { nhom: "03. Chấm công – Thu nhập", url: "/NghiPhep/Index", icon: "fa-umbrella-beach", ten: "Nghỉ phép" },
            { nhom: "03. Chấm công – Thu nhập", url: "/ThongTinNhanSu/PhepTonLuyKe", icon: "fa-hourglass-half", ten: "Phép tồn luỹ kế (số dư phép)" },
            { nhom: "03. Chấm công – Thu nhập", url: "/QuanLyCongViec/Index", icon: "fa-tasks", ten: "Quản lý công việc" },
            { nhom: "03. Chấm công – Thu nhập", url: "/ThongTinNhanSu/DuyetGio", icon: "fa-user-clock", ten: "Duyệt giờ công" },
            { nhom: "03. Chấm công – Thu nhập", url: "/ThongTinNhanSu/DinhMucGio", icon: "fa-stopwatch", ten: "Định mức giờ nhập liệu" },
            { nhom: "03. Chấm công – Thu nhập", url: "/ThongTinNhanSu/DiemHieuQua", icon: "fa-star-half-alt", ten: "Năng suất – KPI: điểm hiệu quả & quỹ thưởng" },
            { nhom: "03. Chấm công – Thu nhập", url: "/ThongTinNhanSu/DiemDanhGia", icon: "fa-medal", ten: "Năng suất – KPI: điểm đánh giá & tích luỹ · thưởng cuối năm" },
            { nhom: "03. Chấm công – Thu nhập", url: "/ThongTinNhanSu/KyDanhGia", icon: "fa-clipboard-check", ten: "Kỳ đánh giá" },
            { nhom: "03. Chấm công – Thu nhập", url: "/Luong/SoLuong", icon: "fa-book-open", ten: "Tiền lương – thu nhập (Sổ lương)" },
            { nhom: "03. Chấm công – Thu nhập", url: "/Luong/TongThuNhap", icon: "fa-chart-bar", ten: "Tổng thu nhập (phòng ban · nhóm NS · cá nhân)" },   // 06/12/2026
            { nhom: "03. Chấm công – Thu nhập", url: "/PhieuInLuong/Index", icon: "fa-receipt", ten: "Phiếu lương" },
            { nhom: "04. Khen thưởng – Kỷ luật", url: "/ThongTinNhanSu/KhenThuong", icon: "fa-award", ten: "Khen thưởng · kỷ luật" },
            { nhom: "04. Khen thưởng – Kỷ luật", url: "/QuanLyCongViec/ViecCuoiThang", icon: "fa-calendar-times", ten: "Lỗi việc chốt cuối tháng" },
            { nhom: "05. Báo cáo – Thống kê", url: "/BaoCaoNhanSuCongViec/Index", icon: "fa-file-alt", ten: "Báo cáo nhân sự" },
            { nhom: "05. Báo cáo – Thống kê", url: "/BangChamCongTheoGio/Index", icon: "fa-door-open", ten: "Thống kê chấm công (giờ ra / vào)" },
            { nhom: "05. Báo cáo – Thống kê", url: "/ThongKeSoGioCong/Index", icon: "fa-clock", ten: "Thống kê giờ công nhân viên" },
            { nhom: "05. Báo cáo – Thống kê", url: "/Luong/SoLuong?sheet=tongcp", icon: "fa-calculator", ten: "Thống kê thu nhập (tổng hợp chi phí lương)" },
            { nhom: "05. Báo cáo – Thống kê", url: "/ThongKeBaoCaoCongViecCaNhan/Index", icon: "fa-chart-line", ten: "Thống kê năng suất – KPI cá nhân" },
            { nhom: "Danh mục – Thiết lập", url: "/ThongTinNhanSu/ChucVu", icon: "fa-user-tie", ten: "Chức vụ" },
            { nhom: "Danh mục – Thiết lập", url: "/ThongTinNhanSu/ChucDanh", icon: "fa-id-badge", ten: "Chức danh" },
            { nhom: "Danh mục – Thiết lập", url: "/ThongTinNhanSu/CaLamViec", icon: "fa-clock", ten: "Ca làm việc" },
            { nhom: "Danh mục – Thiết lập", url: "/ThongTinNhanSu/LoaiHopDong", icon: "fa-file-contract", ten: "Loại hợp đồng" },
            { nhom: "Danh mục – Thiết lập", url: "/LoaiPhep/Index", icon: "fa-list-alt", ten: "Loại phép" }
        ],
        // Màn gốc → view bọc trong ThongTinNhanSuController (ThongTinNhanSuController.PhanHe.cs)
        biDanh: { "/dashboardnhansu/index": "/ThongTinNhanSu/TongQuanNhanSu", "/thongtinnhansu/tongquan": "/ThongTinNhanSu/TongQuanNhanSu", "/quyetdinhdaotaoboiduong/index": "/ThongTinNhanSu/DaoTao", "/khenthuongkyluat/index": "/ThongTinNhanSu/KhenThuong",   // 07/12: gom dashboard (2 bí danh đầu)
            "/quanlyduan/phanhekhoi?w=diemhq": "/ThongTinNhanSu/DiemHieuQua", "/quanlycongviec/duyetgiocong": "/ThongTinNhanSu/DuyetGio", "/quanlycongviec/dinhmucnhaplieu": "/ThongTinNhanSu/DinhMucGio",
            "/quanlyduan/nguonluc": "/ThongTinNhanSu/NguonLuc", "/chucvu/index": "/ThongTinNhanSu/ChucVu", "/chucdanh/index": "/ThongTinNhanSu/ChucDanh", "/calamviec/index": "/ThongTinNhanSu/CaLamViec", "/loaihopdong/index": "/ThongTinNhanSu/LoaiHopDong" }
    });

    // ===== Nút góc cho các phân hệ ĐÃ có cửa sổ ở file khác (Kế toán/Dự án/Lương) — đồng bộ pattern.
    //        Tham chiếu hàm mở LAZY (gọi lúc bấm) nên không phụ thuộc thứ tự nạp sb-ketoan.js / sb-luong.js. =====
    w.sbChenNutPhanHe("#sbToOng a[data-o='Kế toán']", function () { if (w.openKeToan) w.openKeToan(); }, "Kế toán");
    w.sbChenNutPhanHe("#sbToOng a[data-o='Dự án']", function () { if (w.openDuAn) w.openDuAn(); }, "Dự án");
    w.sbChenNutPhanHe("#sbToOng a[data-o='Quản lý lương']", function () { if (w.openLuong) w.openLuong(); }, "Quản lý lương");
})(window, document);
