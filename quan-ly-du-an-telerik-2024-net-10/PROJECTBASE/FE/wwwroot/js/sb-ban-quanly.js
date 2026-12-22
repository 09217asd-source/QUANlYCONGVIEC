/* sb-ban-quanly.js (07/12/2026) — BÀN KẾ TOÁN – QUẢN LÝ (tab trang chủ «Kế toán – Quản lý», ?tab=ql).
   Chủ dự án: «Từ những chức năng, hãy thiết kế bố trí lại giao diện cho hienltt dễ dàng thao tác truy cập và dễ sử dụng nhất, đúng chuyên môn người quản lý công ty».
   Một màn gom MỌI chức năng người quản lý kế toán – hành chính dùng hằng ngày / hằng tháng, xếp theo nghiệp vụ (không theo phân hệ kỹ thuật):
     1. «Đang chờ bạn»  — đọc bộ đếm sẵn có ở đầu trang (chờ duyệt, thu chi cần theo dõi, việc giao, dự án quá hạn); bấm = mở đúng bảng sẵn có.
     2. «Quy trình tháng» — 7 bước theo trình tự công việc kế toán (thu–chi → tạm ứng → chi phí dự án → chấm công → sổ lương → phiếu lương → báo cáo).
     3. 6 nhóm chức năng (Thu–chi · Kế toán & hoá đơn · Lương · Nhân sự · Dự án · Tài sản & hành chính) + nút «＋» tạo nhanh (mở màn và bấm Thêm — #sbthem).
     4. «Ghim lên menu» (★ menu trái, nhớ theo tài khoản) + «Mở bàn này khi vào trang chủ».
   QUYỀN: KHÔNG tạo quyền mới — /Home/QuyenChiTiet trả quyền HIỆU LỰC của chính người đăng nhập (vai trò + quyền riêng + uỷ quyền); mục không có Xem → ẩn,
   nút «＋» cần Thêm; nhóm không còn mục → ẩn (nguyên tắc «ai có quyền gì chỉ hiện chức năng đó»). Mọi thao tác ghi vẫn do BE kiểm thật. Không SQL. */
(function () {
    if (window.SBBanQuanLy) return;
    var H = document.documentElement, NGUOI = (H.getAttribute("data-sb-user") || "").toLowerCase();
    function E(s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function khoa(k) { return "SmartBee.UI:" + (NGUOI || "anonymous") + ":" + k; }   // cùng khoá với sb-khung.js (ghim menu)
    function doc(k, md) { try { var v = localStorage.getItem(khoa(k)); return v === null ? md : v; } catch (e) { return md; } }
    function ghi(k, v) { try { localStorage.setItem(khoa(k), v); } catch (e) { } }

    // q = mã quyền (ControllerName bỏ «controller») — quyền XEM màn gốc; them = có nút «＋» (cần quyền Thêm)
    var BUOC = [
        { ten: "Thu – chi hằng ngày", url: "/QuanLyChi", q: "quanlychi", icon: "fa-exchange-alt" },
        { ten: "Đề nghị chi", url: "/QuanLyTamUng/DeNghiChi", q: "quanlytamung_denghichi", icon: "fa-hand-holding-usd" },
        { ten: "Chi phí dự án", url: "/ChiPhiDuAn/IndexNew", q: "chiphiduan", icon: "fa-file-invoice-dollar" },
        { ten: "Chấm công tháng", url: "/Luong/ChamCongThang", q: "payroll", icon: "fa-calendar-check" },
        { ten: "Sổ lương · trình duyệt", url: "/Luong/SoLuong", q: "payroll", icon: "fa-book-open" },
        { ten: "Phiếu lương · chuyển khoản", url: "/Luong/PhieuLuong", q: "payroll", icon: "fa-receipt" },
        { ten: "Báo cáo tài chính", url: "/DashBoardTaiChinh", q: "dashboardtaichinh", icon: "fa-chart-line" }
    ];
    var NHOM = [
        { ma: "thuchi", ten: "Thu – chi & thanh toán", icon: "fa-coins", mo: "Phiếu thu, phiếu chi, đề nghị chi", muc: [
            { ten: "Phiếu chi", url: "/QuanLyChi", q: "quanlychi", icon: "fa-arrow-up", them: 1 },
            { ten: "Phiếu thu", url: "/QuanLyThu", q: "quanlythu", icon: "fa-arrow-down", them: 1 },
            { ten: "Đề nghị chi", url: "/QuanLyTamUng/DeNghiChi", q: "quanlytamung_denghichi", icon: "fa-hand-holding-usd" },   // 16/12/2026: tạm ứng · hoàn ứng · thanh toán gom một màn
            { ten: "Tạm ứng và thu hồi", url: "/QuanLyTamUng/ThuHoi", q: "quanlytamung_thuhoi", icon: "fa-undo-alt" },
            { ten: "Thu – Chi (New)", url: "/QuanLyThu/ThuChiMoi", q: "quanlythu_thuchimoi", icon: "fa-wallet" },
            { ten: "Đề xuất mua hàng", url: "/KeToan/DeXuatMuaHang", q: "quanlychi", icon: "fa-shopping-cart" },
            { ten: "Chứng từ", url: "/QuanLyChungTu", q: "quanlychungtu", icon: "fa-copy" },
            { ten: "Quy trình xử lý phiếu", url: "/QuyTrinhXuLyPhieuTaiChinh", q: "quytrinhxulyphieutaichinh", icon: "fa-random" }
        ] },
        { ma: "ketoan", ten: "Kế toán & hoá đơn", icon: "fa-calculator", mo: "Sổ sách, hoá đơn điện tử, thuế, báo cáo", muc: [
            { ten: "Phân hệ Kế toán", url: "/KeToan", q: "ketoan", icon: "fa-calculator" },
            { ten: "Hoá đơn đầu ra", url: "/KeToan/HoaDonDienTu?tab=ra", q: "ketoan", icon: "fa-file-export" },
            { ten: "Hoá đơn đầu vào", url: "/KeToan/HoaDonDienTu?tab=vao", q: "ketoan", icon: "fa-file-import" },
            { ten: "Bảng kê thuế GTGT", url: "/KeToan/HoaDonDienTu?tab=thue", q: "ketoan", icon: "fa-percent" },
            { ten: "Dashboard tài chính · Lãi lỗ", url: "/DashBoardTaiChinh", q: "dashboardtaichinh", icon: "fa-chart-line" },
            { ten: "Thống kê quản lý chi", url: "/ThongKeQuanLyChi", q: "thongkequanlychi", icon: "fa-chart-pie" }
        ] },
        { ma: "luong", ten: "Lương – bảo hiểm", icon: "fa-wallet", mo: "Chấm công tháng, sổ lương, bảo hiểm, phiếu lương", muc: [
            { ten: "Sổ lương (tính · trình duyệt)", url: "/Luong/SoLuong", q: "payroll", icon: "fa-book-open" },
            { ten: "Chấm công tháng", url: "/Luong/ChamCongThang", q: "payroll", icon: "fa-calendar-check" },
            { ten: "Tổng thu nhập", url: "/Luong/TongThuNhap", q: "payroll", icon: "fa-chart-bar" },
            { ten: "Bảo hiểm", url: "/Luong/PBaoHiem", q: "payroll", icon: "fa-shield-alt" },
            { ten: "Lương khoán", url: "/Luong/LuongKhoan", q: "payroll", icon: "fa-hand-holding-usd" },
            { ten: "Phiếu lương", url: "/Luong/PhieuLuong", q: "payroll", icon: "fa-receipt" }
        ] },
        { ma: "nhansu", ten: "Nhân sự", icon: "fa-users", mo: "Hồ sơ, hợp đồng lao động, nghỉ phép, khen thưởng", muc: [
            { ten: "Hồ sơ nhân sự", url: "/ThongTinNhanSu", q: "thongtinnhansu", icon: "fa-id-card", them: 1 },
            { ten: "Hợp đồng – phụ lục", url: "/ThongTinNhanSu/PhuLucHopDong", q: "thongtinnhansu", icon: "fa-file-contract" },
            { ten: "Tổng quan nhân sự", url: "/ThongTinNhanSu/TongQuanNhanSu", q: "thongtinnhansu", icon: "fa-chart-area" },
            { ten: "Nghỉ phép", url: "/NghiPhep", q: "nghiphep", icon: "fa-umbrella-beach" },
            { ten: "Khen thưởng, kỷ luật", url: "/KhenThuongKyLuat", q: "khenthuongkyluat", icon: "fa-award" },
            { ten: "Vị trí việc làm", url: "/ViTriViecLam", q: "vitrivieclam", icon: "fa-briefcase" }
        ] },
        { ma: "duan", ten: "Dự án — theo dõi tài chính", icon: "fa-project-diagram", mo: "Hợp đồng, kế hoạch – thực tế chi phí, hồ sơ, tiến độ", muc: [
            { ten: "Danh sách dự án", url: "/QuanLyDuAn", q: "quanlyduan", icon: "fa-folder-open" },
            { ten: "Chi phí dự án", url: "/ChiPhiDuAn/IndexNew", q: "chiphiduan", icon: "fa-file-invoice-dollar" },
            { ten: "Kế hoạch chi phí", url: "/KeHoachChiPhi", q: "kehoachchiphi", icon: "fa-clipboard-list" },
            { ten: "Ghi nhận chi phí thực tế", url: "/GhiNhanChiPhiThucTeDuAn", q: "ghinhanchiphithucteduan", icon: "fa-receipt" },
            { ten: "Hồ sơ dự án", url: "/HoSoDuAn", q: "hosoduan", icon: "fa-folder" },
            { ten: "Tiến độ dự án", url: "/TienDoDuAn", q: "tiendoduan", icon: "fa-stream" }
        ] },
        { ma: "taisan", ten: "Tài sản & hành chính", icon: "fa-boxes", mo: "Tài sản, xe, văn bản, hồ sơ chung, lịch công tác", muc: [
            { ten: "Thông tin tài sản", url: "/ThongTinTaiSan", q: "thongtintaisan", icon: "fa-boxes" },
            { ten: "Mua & giao thiết bị", url: "/ThongTinTaiSan/MuaGiao", q: "thongtintaisan", icon: "fa-dolly" },
            { ten: "Giao nhận xe", url: "/ThongTinTaiSan/GiaoNhanXe", q: "thongtintaisan", icon: "fa-car-side" },
            { ten: "Văn bản đến", url: "/QuanLyVanBanDen", q: "quanlyvanbanden", icon: "fa-inbox" },
            { ten: "Hồ sơ chung", url: "/HoSoDuAn/HoSoChung?tab=tep", q: "*", icon: "fa-folder-open" },
            { ten: "Lịch công tác", url: "/QuanLyCongViec/LichCongTac", q: "quanlycongviec", icon: "fa-calendar-alt" }
        ] }
    ];
    // 4 bộ đếm sẵn có ở đầu trang (Header/Default.cshtml) — đọc số, bấm = mở đúng bảng của nút đó
    var CHO = [
        { ten: "Chờ tôi duyệt / xác nhận", nut: "#sbApprovalTrigger", so: "#sbApprovalCounter", icon: "fa-user-check", tone: "do" },
        { ten: "Thu chi cần theo dõi", nut: "#sbWatchTrigger", so: "#sbWatchCounter", icon: "fa-hand-holding-usd", tone: "cam" },
        { ten: "Việc giao cho tôi", nut: "#sbAssignedTrigger", so: "#sbAssignedCounter", icon: "fa-inbox", tone: "xanh" },
        { ten: "Dự án quá hạn liên quan", nut: "#sbOverdueTrigger", so: "#sbOverdueCounter", icon: "fa-calendar-times", tone: "do" }
    ];

    var QUYEN = null;   // { "<q>": {Xem, Them} }
    function layQuyen() {
        if (QUYEN) return $.Deferred().resolve(QUYEN).promise();
        var ds = {}; BUOC.concat.apply(BUOC, NHOM.map(function (n) { return n.muc; })).forEach(function (m) { if (m.q !== "*") ds[m.q + "controller"] = 1; });
        return $.ajax({ url: "/Home/QuyenChiTiet", data: { ds: Object.keys(ds).join(",") }, dataType: "json", global: false, cache: false })
            .then(function (r) { QUYEN = {}; var d = (r && r.Data) || {}; Object.keys(d).forEach(function (k) { QUYEN[k.replace(/controller$/, "")] = d[k]; }); return QUYEN; });
    }
    function xem(m) { return m.q === "*" || !!(QUYEN[m.q] && QUYEN[m.q].Xem); }
    function them(m) { return m.them && QUYEN[m.q] && QUYEN[m.q].Them; }

    function soDem(sel) { var e = document.querySelector(sel); if (!e) return null; var t = (e.textContent || "").replace(/[^\d]/g, ""); return t === "" ? 0 : +t; }
    function coNut(sel) { var e = document.querySelector(sel); if (!e) return false; var li = e.closest("li"); return !(li && li.classList.contains("d-none")) && !e.closest(".d-none"); }
    function veCho($g) {
        var o = CHO.filter(function (c) { return coNut(c.nut); });
        if (!o.length) { $g.find(".bql-cho").remove(); return; }
        $g.find(".bql-cho__ds").html(o.map(function (c) {
            var n = soDem(c.so);
            return "<button type='button' class='bql-cho__o bql-" + c.tone + (n ? " co" : "") + "' data-nut='" + c.nut + "'><i class='fas " + c.icon + "' aria-hidden='true'></i>" +
                "<span>" + E(c.ten) + "</span><b class='sb-so'>" + (n == null ? "–" : n.toLocaleString("vi-VN")) + "</b></button>";
        }).join(""));
    }

    function muc(m) {
        return "<li><a class='bql-muc' href='" + E(m.url) + "'><i class='fas " + m.icon + "' aria-hidden='true'></i><span>" + E(m.ten) + "</span></a>" +
            (them(m) ? "<a class='bql-them' href='" + E(m.url) + "#sbthem' title='Tạo mới: " + E(m.ten) + "' aria-label='Tạo mới " + E(m.ten) + "'><i class='fas fa-plus' aria-hidden='true'></i></a>" : "") + "</li>";
    }

    function mount(el) {
        if (!el) return; var $g = $(el).addClass("bql").html("<p class='lt-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang tải…</p>");
        layQuyen().then(function () {
            var buoc = BUOC.filter(xem), nhom = NHOM.map(function (n) { return $.extend({}, n, { muc: n.muc.filter(xem) }); }).filter(function (n) { return n.muc.length; });
            if (!nhom.length) { $g.html("<p class='lt-trong'>Tài khoản chưa được cấp chức năng kế toán – quản lý nào.</p>"); return; }
            var nhanh = []; nhom.forEach(function (n) { n.muc.forEach(function (m) { if (them(m)) nhanh.push(m); }); });
            $g.html(
                "<div class='bql-dau'><div><h2><i class='fas fa-briefcase' aria-hidden='true'></i> Kế toán – Quản lý</h2><p>Mọi việc thu – chi, lương, nhân sự, dự án và tài sản ở một chỗ — chỉ hiện chức năng tài khoản được cấp.</p></div>" +
                (nhanh.length ? "<div class='bql-nhanh'>" + nhanh.slice(0, 5).map(function (m) { return "<a class='btn bql-nut' href='" + E(m.url) + "#sbthem'><i class='fas fa-plus' aria-hidden='true'></i> " + E(m.ten) + "</a>"; }).join("") + "</div>" : "") + "</div>" +
                "<section class='bql-cho' aria-label='Đang chờ bạn'><div class='bql-nhan'>Đang chờ bạn</div><div class='bql-cho__ds'></div></section>" +
                (buoc.length ? "<section class='bql-buoc' aria-label='Quy trình tháng'><div class='bql-nhan'>Quy trình tháng</div><ol>" + buoc.map(function (b, i) {
                    return "<li><a href='" + E(b.url) + "'><em class='sb-so'>" + (i + 1) + "</em><i class='fas " + b.icon + "' aria-hidden='true'></i><span>" + E(b.ten) + "</span></a></li>"; }).join("") + "</ol></section>" : "") +
                "<div class='bql-luoi'>" + nhom.map(function (n) {
                    return "<section class='bql-the' data-ma='" + n.ma + "'><div class='bql-the__dau'><i class='fas " + n.icon + "' aria-hidden='true'></i><div><b>" + E(n.ten) + "</b><small>" + E(n.mo) + "</small></div></div>" +
                        "<ul>" + n.muc.map(muc).join("") + "</ul></section>"; }).join("") + "</div>" +
                "<div class='bql-chan'><label><input type='checkbox' class='bql-mo-dau'" + (doc("banQlMoDau", "0") === "1" ? " checked" : "") + "> Mở bàn này khi vào trang chủ</label>" +
                "<button type='button' class='btn bql-ghim'><i class='fas fa-star' aria-hidden='true'></i> Ghim việc hằng ngày lên menu trái</button></div>");
            veCho($g); setTimeout(function () { veCho($g); }, 2500); setTimeout(function () { veCho($g); }, 8000);   // bộ đếm đầu trang tải sau
            $g.on("click", ".bql-cho__o", function () { var b = document.querySelector(this.getAttribute("data-nut")); if (b) b.click(); });
            $g.on("change", ".bql-mo-dau", function () { ghi("banQlMoDau", this.checked ? "1" : "0"); });
            $g.on("click", ".bql-ghim", function () {
                // ghim (★ menu trái mới, nhớ theo tài khoản — cùng chỗ lưu với sb-khung.js) các mục làm hằng ngày mà tài khoản có quyền; giữ ghim cũ, tối đa 12
                var cu = []; try { cu = JSON.parse(doc("ghim", "[]")) || []; } catch (e) { }
                // menu trái chỉ hiện ghim có trong cây menu (đúng href của cây) → đổi mục của bàn sang href của cây; mục không có trong menu thì bỏ qua
                function chuan(h) { return String(h || "").toLowerCase().replace(/#.*$/, "").replace(/\/index(?=$|\?)/, "").replace(/\/(?=$|\?)/, ""); }
                var cay = {}; document.querySelectorAll(".sbm-ds .sbm-muc[href], #smartbee-left-tree a.nav-link[href]").forEach(function (a) { var h = a.getAttribute("href"); if (h && h !== "#" && !cay[chuan(h)]) cay[chuan(h)] = h; });
                var them0 = 0, ds = BUOC.filter(xem).concat(nhom[0] ? nhom[0].muc.slice(0, 3) : []);
                ds.forEach(function (m) { var h = cay[chuan(m.url)]; if (h && !cu.some(function (g) { return g.href === h; })) { cu.push({ href: h, ten: m.ten }); them0++; } });
                ghi("ghim", JSON.stringify(cu.slice(0, 12)));
                var m0 = them0 ? "Đã ghim " + them0 + " mục lên đầu menu trái (nhóm «Đã ghim») — tải lại trang để thấy." : "Các mục hằng ngày đã được ghim (hoặc chưa có trong menu trái mới).";
                if (window.toastr) toastr.success(m0); else alert(m0);
            });
        }, function () { $g.html("<p class='lt-trong'>Không đọc được quyền — tải lại trang để thử lại.</p>"); });
    }

    // Tab chỉ hiện cho người có ít nhất một màn thu – chi / kế toán / lương (menu trái đã lọc quyền)
    function coVaiTro() {
        var co = false;
        $("#smartbee-left-tree a[href], .sbm-ds a[href]").each(function () { if (/\/(quanlythu|quanlychi|quanlytamung|ketoan|payroll|phieuinluong|luong)(\/|$|\?)/i.test(this.getAttribute("href") || "")) { co = true; return false; } });
        return co;
    }
    window.SBBanQuanLy = { mount: mount, coVaiTro: coVaiTro, moDau: function () { return doc("banQlMoDau", "0") === "1"; } };
})();
