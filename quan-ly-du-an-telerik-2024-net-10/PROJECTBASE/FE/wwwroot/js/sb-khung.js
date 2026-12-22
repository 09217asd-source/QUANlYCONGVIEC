/* =====================================================================================================
   KHUNG GIAO DIỆN — GIAI ĐOẠN 1 (06/12/2026, kế hoạch DOCUMENTS/KeHoach_NangCap_ERP_06-12.md mục 3, 7)
   Chỉ FE, không BE / DB mới. Mọi phần tự gắn sau khi trang vẽ, không sửa Header / LeftMenu gốc:
     1. Menu trái MỚI (≤2 cấp) dựng ĐÚNG theo cây menu cũ (06/12 tối: nhóm = /NhomQuyen, mục = /Menu, quyền = /VaiTro; sắp xếp ở /Menu › Bố cục menu) — chỉ lấy mục có trong
        menu cũ #smartbee-left-tree (đã lọc quyền ở BE). Công tắc «Menu mới / Menu cũ» (localStorage theo người dùng);
        mặc định BẬT cho ceo, người khác menu cũ. Thu gọn: chỉ icon + bảng bay (flyout) danh sách mục, có tooltip.
     2. Header: breadcrumb động, nút «Tìm hoặc gõ lệnh… Ctrl K», «+ Thêm nhanh», chuông gom nhóm, mục giao diện trong menu tài khoản.
     3. Bảng lệnh Ctrl/⌘+K: tìm chức năng + lệnh nhanh; tiền tố «?» hỏi AI, «/» tìm trong trang, «>» chỉ lệnh; Tab đổi nhóm.
        06/12: + tìm BẢN GHI (Dự án / Nhân sự / Phiếu chi, endpoint FE sẵn có, theo quyền menu) — Enter mở màn + popup Xem (#sbxem=<Id>).
        Thanh Tìm/AI cũ (sb-timchung.js / sb-ai.js) giữ nguyên: phím «/» như cũ, Ctrl+K khi con trỏ đang ở ô Tìm/AI vẫn đổi chế độ.
     4. Mật độ Gọn / Thoáng (html[data-matdo]) — CSS ở sb-khung.css, chỉ áp ≥992px.
     5. Ngăn kéo trượt phải dùng chung: SBNganKeo.mo({ tieuDe, url | html, rong }) / SBNganKeo.dong() — ✕, Esc, bấm nền.
   Tắt cả khung: localStorage «SmartBee.UI:<user>:khung» = "tat" (hoặc ?sbkhung=0) → giao diện cũ hoàn toàn.
   ===================================================================================================== */
(function (w, d) {
    "use strict";
    if (w.SBKhung) return;
    var H = d.documentElement;
    var NGUOI = (H.getAttribute("data-sb-user") || "").toLowerCase();
    var LA_CEO = H.getAttribute("data-sb-ceo") === "1";
    var NHUNG = H.classList.contains("sb-embed") || /[?&]sbembed=1/.test(location.search);

    function khoaLuu(k) { return "SmartBee.UI:" + (NGUOI || "anonymous") + ":" + k; }
    function doc(k, md) { try { var v = localStorage.getItem(khoaLuu(k)); return v === null ? md : v; } catch (e) { return md; } }
    function ghi(k, v) { try { localStorage.setItem(khoaLuu(k), v); } catch (e) { } }
    function el(tag, cls, html) { var e = d.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function chuan(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "d").toLowerCase().replace(/\s+/g, " ").trim(); }
    function khoaUrl(href) {
        try {
            var u = new URL(href, location.href); if (u.origin !== location.origin) return null;
            var p = u.pathname.toLowerCase().replace(/\/+$/, "").replace(/\/index$/, "").replace(/^\//, "");
            return p;
        } catch (e) { return null; }
    }
    var MAC = /Mac|iPhone|iPad/.test(navigator.platform || navigator.userAgent);

    var batKhung = !NHUNG && doc("khung", "bat") !== "tat" && !/[?&]sbkhung=0/.test(location.search);

    /* ---------------- MẬT ĐỘ ---------------- */
    function matDo() { return H.getAttribute("data-matdo") || "gon"; }
    function datMatDo(v) {
        H.setAttribute("data-matdo", v); ghi("matdo", v);
        capNhatTk();
        if (w.kendo && w.jQuery) setTimeout(function () { try { kendo.resize(jQuery(".k-grid:visible")); } catch (e) { } }, 60);
        w.dispatchEvent(new Event("resize"));
    }

    /* ---------------- 11/12/2026: CỠ CHỮ (mọi theme) — html[data-cochu] = nho | lon | rlon; «vua» = mặc định của theme (bỏ thuộc tính) ---------------- */
    function coChu() { var v = H.getAttribute("data-cochu"); return v === "nho" || v === "lon" || v === "rlon" ? v : "vua"; }
    function datCoChu(v) {
        if (v === "nho" || v === "lon" || v === "rlon") H.setAttribute("data-cochu", v); else { H.removeAttribute("data-cochu"); v = "vua"; }
        ghi("cochu", v);
        d.querySelectorAll("iframe").forEach(function (f) { try { var h2 = f.contentDocument && f.contentDocument.documentElement; if (h2) { if (v === "vua") h2.removeAttribute("data-cochu"); else h2.setAttribute("data-cochu", v); } } catch (e) { } });
        capNhatTk();
        if (w.kendo && w.jQuery) setTimeout(function () { try { kendo.resize(jQuery(".k-grid:visible, .k-chart:visible")); } catch (e) { } }, 60);
        w.dispatchEvent(new Event("resize"));
    }

    /* ---------------- 11/12/2026: PHÔNG CHỮ — html[data-phong] = hethong (mặc định) | bvp | inter; «theme» = phông riêng của giao diện (bỏ thuộc tính) ---------------- */
    function phongChu() { var v = H.getAttribute("data-phong"); return v === "hethong" || v === "bvp" || v === "inter" ? v : "theme"; }
    function datPhongChu(v) {
        if (v !== "bvp" && v !== "inter" && v !== "theme") v = "hethong";
        if (v === "theme") H.removeAttribute("data-phong"); else H.setAttribute("data-phong", v);
        ghi("phongchu", v);
        d.querySelectorAll("iframe").forEach(function (f) { try { var h2 = f.contentDocument && f.contentDocument.documentElement; if (h2) { if (v === "theme") h2.removeAttribute("data-phong"); else h2.setAttribute("data-phong", v); } } catch (e) { } });
        if (w.kendo && w.jQuery) setTimeout(function () { try { kendo.resize(jQuery(".k-grid:visible, .k-chart:visible")); } catch (e) { } }, 120);
        w.dispatchEvent(new Event("resize"));
    }

    /* ---------------- 06/12 GĐ1b: GIAO DIỆN Sáng / Tối (token; đặt sớm ở _Layout) ---------------- */
    function giaoDien() { return H.getAttribute("data-sb-giaodien") === "toi" ? "toi" : "sang"; }
    function datGiaoDien(v) {
        if (v === "toi") H.setAttribute("data-sb-giaodien", "toi"); else H.removeAttribute("data-sb-giaodien");
        ghi("giaodien", v === "toi" ? "toi" : "sang");
        // khung nhúng (iframe ?sbembed=1) cùng gốc: đổi theo
        d.querySelectorAll("iframe").forEach(function (f) { try { var h2 = f.contentDocument && f.contentDocument.documentElement; if (h2) { if (v === "toi") h2.setAttribute("data-sb-giaodien", "toi"); else h2.removeAttribute("data-sb-giaodien"); } } catch (e) { } });
        capNhatTk();
    }

    /* ---------------- 06/12 GĐ1b: TRANG MỞ ĐẦU theo vai trò (một lần mỗi phiên trình duyệt, chỉ khi mở «/» trống) ---------------- */
    var TRANG_DAU = { tudong: "Tự động theo vai trò", trangchu: "Trang chủ", dieuhanh: "Tổng quan", viec: "Việc của tôi" };
    function trangDau() { var v = doc("trangdau", "tudong"); return TRANG_DAU[v] ? v : "tudong"; }
    function urlTrangDau(v) {
        if (v === "tudong") v = LA_CEO ? "dieuhanh" : "trangchu";   // Giám đốc: dòng tiền + cảnh báo rủi ro (Bento); vai trò khác: Trang chủ (chờ chủ dự án chốt kế toán / hiện trường)
        return v === "dieuhanh" ? "/?tab=dieuhanh" : v === "viec" ? "/XuLyCongViec" : "";
    }
    function apTrangDau() {
        try {
            if (sessionStorage.getItem("sbkTrangDau")) return;
            sessionStorage.setItem("sbkTrangDau", "1");
        } catch (e) { return; }
        var p = location.pathname.replace(/\/+$/, "").toLowerCase();
        // 12/12/2026 tối: Ban Giám đốc mở «/» được máy chủ chuyển thẳng /?tab=dieuhanh (HomeController.Index) → coi như trang trống để vẫn theo «Trang mở đầu» đã chọn
        var laTq = location.search === "?tab=dieuhanh";
        if ((p !== "" && p !== "/home" && p !== "/home/index") || (location.search && !laTq) || location.hash) return;
        var v = trangDau();
        if (v !== "tudong") { var u = urlTrangDau(v); if (u && !(laTq && u === "/?tab=dieuhanh")) location.replace(u); return; }
        if (laTq) return;
        // 11/12/2026 khuya — chủ dự án duyệt «Tư vấn menu theo mã nhân sự» (DOCUMENTS/HeThong/ThietKe_Menu_TheoMaNhanSu_11-12.md mục 4.3):
        // «Tự động theo vai trò» = lớp vai trước, rồi lớp cá nhân theo mã NS — BGĐ → Dashboard tổng · NS01_ → Tổng quan Việc (tab vai)
        // · NS01_NS_ / NS02_CTV_ → Việc của tôi · NS04_ (thời vụ) → Công của tôi (chấm công) · không đọc được vai → như cũ
        sbVai().then(function (r) {
            var u = !r ? urlTrangDau("tudong")
                : r.BanGiamDoc ? "/?tab=dieuhanh"   // 12/12 tối chủ dự án «đổi luôn»: Ban Giám đốc mở đầu Tổng quan điều hành (bỏ /Home/DashboardTong)
                : r.NhomMa === "NS04" ? "/Home/Index?tab=congtoi"
                : r.NhomMa === "NS01" || r.QLDA || r.TruongPhong || r.Leader ? "/DashBoardCongViec/Index"
                : r.NhomMa === "NS01_NS" || r.NhomMa === "NS02_CTV" ? "/XuLyCongViec"
                : urlTrangDau("tudong");
            if (u && location.pathname.replace(/\/+$/, "").toLowerCase() === p && !location.search && !location.hash) location.replace(u);
        });
    }
    // 11/12/2026 khuya — vai người dùng (mã NS + Leader / QLDA / Trưởng phòng / Tài chính / BGĐ / Admin), BE/Helper/VaiNguoiDung.cs qua /Home/VaiApi;
    // nhớ trong phiên theo tài khoản; dùng chung mọi màn (window.sbVai()). Chỉ để ẩn / hiện — BE kiểm quyền thật.
    function sbVai() {
        if (sbVai.p) return sbVai.p;
        var khoa = khoaLuu("vai"), co = null;
        try { co = JSON.parse(sessionStorage.getItem(khoa) || "null"); } catch (e) { }
        sbVai.p = new Promise(function (ok) {
            if (co) return ok(co);
            var x = new XMLHttpRequest(); x.open("GET", "/Home/VaiApi", true);
            x.onload = function () { try { var r = JSON.parse(x.responseText); if (r && r.IsSuccess && r.Data) { try { sessionStorage.setItem(khoa, JSON.stringify(r.Data)); } catch (e) { } return ok(r.Data); } } catch (e) { } ok(null); };
            x.onerror = function () { ok(null); }; x.send();
        });
        return sbVai.p;
    }
    w.sbVai = sbVai;

    /* ---------------- MENU: dữ liệu ---------------- */
    var DUOC = {};        // khoá → { href, ten, nhom }
    var GOP = [];         // màn có quyền Xem nhưng đã gộp thành tab của màn khác: [{ ten, href, icon, nhom }]
    var CAY = [];         // phân hệ đã lọc quyền: { ma, ten, icon, href?, muc: [{nhan}|{ten,href,icon,khoa}] }
    var TAT_CA = [];      // mọi mục (kể cả danh mục / ẩn) cho bảng lệnh: { ten, href, icon, ph }
    var HIEN_TAI = null;  // { ph, muc }

    function docMenuCu() {
        DUOC = {};
        var goc = d.getElementById("smartbee-left-tree"); if (!goc) return false;
        goc.querySelectorAll("a.nav-link[href]").forEach(function (a) {
            var href = a.getAttribute("href"); if (!href || href === "#") return;
            var li = a.parentElement; if (li && li.querySelector(":scope > ul.nav-treeview")) return;
            var k = khoaUrl(href); if (k == null) return;
            var nhomA = a.closest("ul.nav-treeview"); var nhom = "";
            if (nhomA && nhomA.parentElement) { var p = nhomA.parentElement.querySelector(":scope > a.nav-link > p"); if (p) nhom = p.textContent.replace(/\s+/g, " ").trim(); }
            var t = a.querySelector("p"); var ten = (t ? t.textContent : a.textContent).replace(/\s+/g, " ").trim();
            if (!DUOC[k]) DUOC[k] = { href: href, ten: ten, nhom: nhom, id: a.id };
        });
        // 15/12/2026: màn đã gộp vào thanh tab (NhomTab.cs) không còn dòng menu riêng nhưng người dùng vẫn có quyền → giữ khoá cho bảng tìm / lệnh nhanh
        GOP = []; try { GOP = JSON.parse(goc.getAttribute("data-gop") || "[]"); } catch (e) { }
        GOP.forEach(function (m) { var k = khoaUrl(m.href); if (k && !DUOC[k]) DUOC[k] = { href: m.href, ten: m.ten, nhom: m.nhom, id: "", gop: 1 }; });
        return true;
    }

    /* 06/12 (tối) — chủ dự án: menu do /Menu (SYS_MENU: tên, nhóm, thứ tự, hiện menu) + gốc lớn do /NhomQuyen (tên, icon, thứ tự, nhóm cha)
       + quyền do /VaiTro → menu mới dựng ĐÚNG theo cây menu cũ #smartbee-left-tree (BE đã lọc quyền, đã xếp Sort), không tự đặt bố cục riêng.
       Nhóm gốc = phân hệ; nhóm con = nhãn trong phân hệ. sb-menu-bocuc.js chỉ còn cho icon từng mục (SYS_MENU chưa có cột icon). */
    function iconCua(a) {
        var i = a && a.querySelector(":scope > i"); if (!i) return null;
        var m = String(i.className).match(/\bfa-(?!fw\b|lg\b|angle-left\b|angle-right\b)[a-z0-9-]+/g);
        return m && m.length ? m[0] : null;
    }
    // 11/12/2026: thành phần (nhóm con) hiện kèm icon + mô tả — theo thiết kế «Mô tả smartbee» (ảnh menu 6 nhóm: Việc · Dự án · Nhân sự · Tài chính · Tài sản · Quản trị).
    // Khoá = tên nhóm gốc (chữ thường, khớp đúng). «Quản lý dự án» theo mẫu chỉ icon + tên (khongSo: không số, không mô tả).
    var NHOM_CON = {
        "quản lý nhân sự": {
            // phần tử 4 (11/12 khuya): màn gốc của mục — dòng menu mở màn này (khoá controller/action), có thêm khoá trang con để thanh lối vào nhận đúng mục
            motDong: true, bietDanh: { "lương – phụ cấp": "03", "danh mục – thiết lập": "02" },
            // 13/12/2026 — chủ dự án «Chấm công – Thu nhập thành các chức năng con như hình, mỗi hình một chức năng riêng» (chọn «Menu 6 mục như hình»):
            // mục 03 là nhóm con MỞ / THU chỉ hiện đúng 6 chức năng SYS_MENU theo thứ tự (khoá controller/action); chức năng khác của mục ẩn khỏi menu
            // (vẫn trong cây cho Ctrl+K / ghim / thanh lối vào khi đang ở trang đó). SQL: DOCUMENTS/NhanSu/ChamCongThuNhap/menu_chamcong_thunhap_6muc_13-12.sql
            // 14/12/2026 chủ dự án «6 màn hình là sáu chức năng gắn vào menu»: «Tiền công» tách 6 chức năng (tiencong_6chucnang_14-12.sql)
            hienMuc: { "03": ["chamcongnhanvien/chamcongtuan", "luong/thunhap", "luong/tienluong", "chamcongnhanvien/tiencongchamcong", "chamcongnhanvien/tiencongsanluong", "chamcongnhanvien/tiencongkehoach", "chamcongnhanvien/tiencongtinh", "chamcongnhanvien/tiencongbangke", "chamcongnhanvien/tiencongchuyenkhoan", "luong/pbaohiem", "chamcongnhanvien/dangkyot"] },
            "01": ["Tổng quan nhân sự", "fa-th-large", "Quản lý nguồn lực và cơ cấu tổ chức", ["dashboardnhansu", "thongtinnhansu/tongquannhansu"]],
            "02": ["Thông tin nhân sự", "fa-id-card", "Quản lý hồ sơ và pháp lý nhân sự", ["thongtinnhansu"]],
            // phần tử 5 (11/12 khuya, chủ dự án «chức năng riêng, độc lập»): trang riêng của mục — dòng menu mở thẳng trang này, trang không có thanh lối vào
            "03": ["Chấm công – Thu nhập", "fa-calendar-alt", "Quản lý thời gian, công việc, hiệu suất và thu nhập", ["luong/chamcongthunhap", "luong/tongthunhap"]],   // 13/12 tối chủ dự án «bỏ link ChamCongThuNhap?sbph=luong…, thay theo đề xuất»: bỏ phần tử 5 (trang riêng) — dòng 03 là nhóm mở / thu (hienMuc)
            "04": ["Khen thưởng – Kỷ luật", "fa-award", "Quản lý thành tích và trách nhiệm", ["khenthuongkyluat"]],
            "05": ["Báo cáo – Thống kê", "fa-chart-bar", "Tổng hợp số liệu phục vụ điều hành", ["thongkesogiocong"]]
        },
        "quản lý dự án": {
            // 11/12/2026 khuya — chủ dự án gửi hình nhóm 5 mục: mỗi mục một dòng (motDong) mở màn gốc, trang con ở thanh lối vào
            khongSo: true, motDong: true,
            "01": ["Tổng quan", "fa-th-large", "", ["dashboardduan"]],
            "02": ["Thông tin dự án", "fa-folder", "", ["quanlyduan"]],
            "03": ["Cơ hội & Báo giá", "fa-handshake", "", ["quanlyduan/cohoi"]],
            // 13/12/2026 (chủ dự án chọn A): dòng 04 mở màn mới «Hồ sơ dự án» /HoSoDuAn/KhoHoSoDuAn (chức năng SYS_MENU hosoduan_khohosoduancontroller);
            // không có quyền màn mới → về màn cũ (Hồ sơ chung › Lưu trữ / hạn sử dụng, vẫn vào từ thanh lối vào + Hồ sơ chung)
            "04": ["Kho lưu trữ hồ sơ", "fa-archive", "", ["hosoduan/khohosoduan", "hosoduan/khohoso"]],
            "05": ["Báo cáo & Thống kê", "fa-chart-line", "", ["quanlyduan/baocaotonghop", "quanlyduan/baocaothongke"]]   // 13/12/2026: chủ dự án dời «Báo cáo tổng hợp» (quanlyduan_baocaotonghopcontroller) vào nhóm này, tên «Báo cáo & Thống kê»
        },
        "quản lý tài chính": {
            // 13/12/2026 (chủ dự án duyệt đề xuất Menu Quản lý Tài chính — hình 1): dòng mô tả dưới tên + ô biểu tượng nền nhạt + đường nối dọc (chỉ nhóm này)
            motDong: true, moTaDuoi: true,
            "01": ["Tổng quan", "fa-th-large", "Tình hình tài chính, dòng tiền và lợi nhuận.", ["dashboardtaichinh"]],
            "02": ["Kế hoạch tài chính", "fa-calculator", "Kế hoạch doanh thu, chi phí và ngân sách.", ["chiphiduan/kehoachtaichinh", "kehoachchiphi"]],   // 12/12/2026: cùng tên SYS_MENU kehoachchiphi (chủ dự án) · 13/12 Kế hoạch tài chính Đợt A: dòng mở màn kế hoạch năm /ChiPhiDuAn/KeHoachTaiChinh (chiphiduan_kehoachtaichinhcontroller), không có quyền → Kế hoạch chi phí dự án như cũ
            "03": ["Thu – Chi", "fa-exchange-alt", "Phiếu thu, phiếu chi, chứng từ và công nợ.", ["quanlythu"]],
            // 16/12/2026: «Đề nghị chi» (quanlytamung_denghichicontroller) thay ba màn Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán — một dòng riêng, mọi người thấy
            "06": ["Đề nghị chi", "fa-hand-holding-usd", "Xin tiền, hoàn ứng và theo dõi đã chi chưa.", ["quanlytamung/denghichi"]],
            // 16/12/2026: «Tạm ứng và thu hồi» (quanlytamung_thuhoicontroller) — xin tạm ứng, quyết toán dần, nộp lại tiền, gia hạn; màn «Đề nghị chi» giữ nguyên
            "07": ["Tạm ứng và thu hồi", "fa-hand-holding-water", "Ai đang giữ tiền, quyết toán và nộp lại.", ["quanlytamung/thuhoi"]],
            // 16/12/2026: «Thu – Chi (New)» (quanlythu_thuchimoicontroller) — dòng tiền, phải thu, phải trả, sổ thu chi; màn «Thu – Chi» cũ (03) giữ nguyên
            "08": ["Thu – Chi (New)", "fa-wallet", "Dòng tiền, phải thu, phải trả, sổ thu chi.", ["quanlythu/thuchimoi"]],
            "04": ["Lợi nhuận – Phân phối", "fa-chart-pie", "Lợi nhuận và phân chia cho các phòng ban.", ["quanlyduan/dashboardtaichinh", "chiphiduan/loinhuanphanphoi", "chiphiduan/tongquanphong"]],   // 13/12: + «Tổng quan phân bổ – phòng mình» (Trưởng phòng)
            "05": ["Báo cáo – Thống kê", "fa-chart-bar", "Tổng hợp, đối chiếu và quyết toán tài chính.", ["chiphiduan/tonghoptaichinh", "thongkequanlychi"]]   // 14/12 chủ dự án «gọi sai link»: mục mở màn Tổng hợp – Đối chiếu – Quyết toán (đúng mô tả), không mở Thống kê phiếu chi
        },
        "quản lý tài sản": {
            "01": ["Tổng quan", "fa-th-large", "Số lượng, giá trị, tình trạng và hiệu suất sử dụng tài sản."],
            "02": ["Danh mục tài sản", "fa-laptop", "Hồ sơ tài sản, thiết bị, công cụ dụng cụ và khấu hao."],
            "03": ["Mua sắm – Cấp phát", "fa-cart-plus", "Đề xuất, mua sắm, nhập kho, cấp phát, điều chuyển."],
            "04": ["Bảo trì – Kiểm kê", "fa-tools", "Bảo dưỡng, sửa chữa, kiểm kê và thanh lý tài sản."],
            "05": ["Báo cáo – Thống kê", "fa-chart-bar", "Tổng hợp giá trị, chi phí, khấu hao và hiệu quả sử dụng."]
        },
        "quản trị hệ thống": {
            // 11/12/2026: «03. Danh mục dùng chung» là MỘT dòng mở màn gốc /DanhMucDungChung (12/12: DanhMucDungChungController, /Home/DanhMuc cũ chuyển hướng) (gom mọi danh mục, mã định danh, dữ liệu chuẩn);
            // không có quyền màn gốc (chỉ admin) → mở danh mục đầu tiên được phép, các danh mục khác ở thanh lối vào. Mục 01/02/04/05 giữ như cũ.
            motDongMuc: ["03"],
            "01": ["Cơ cấu tổ chức", "fa-sitemap", "Quản lý đơn vị, phòng ban, chức danh và vị trí việc làm."],
            "02": ["Tài khoản – Phân quyền", "fa-user-shield", "Quản lý người dùng, nhóm quyền, phạm vi truy cập và ủy quyền."],
            "03": ["Danh mục dùng chung", "fa-list-ul", "Quản lý danh mục, mã định danh và dữ liệu chuẩn.", ["danhmucdungchung", "home/danhmuc"]],
            "04": ["Cấu hình hệ thống", "fa-cog", "Thiết lập tham số, quy trình, định mức, KPI và thông báo."],
            "05": ["Nhật ký – Bảo mật", "fa-history", "Theo dõi truy cập, lịch sử thao tác, bảo mật và sao lưu dữ liệu."]
        }
    };
    // Mục đứng thẳng trong nhóm (không nhóm con) có icon + mô tả theo mẫu — «Quản lý Việc»
    var MUC_MOTA = {
        "quản lý việc": {
            "tổng quan": ["fa-chart-bar", "Tình hình công việc, tiến độ, quá hạn."],
            "việc của tôi": ["fa-user-check", "Danh sách và xử lý các công việc được giao."],
            "phân công công việc": ["fa-users", "Giao việc cho cá nhân, nhóm hoặc dự án."],
            "giao việc": ["fa-share-square", "Lãnh đạo, quản lý giao việc cho người khác theo thẩm quyền."],
            "báo cáo nhanh": ["fa-file-alt", "Cập nhật tiến độ, kết quả và vướng mắc."],
            "chốt công việc": ["fa-calendar-alt", "Tổng hợp, xác nhận kết quả theo tuần / tháng / 6 tháng / năm."],
            // 12/12/2026: SYS_MENU đặt tên «Chốt việc định kỳ» (dashboardcongviec_menuchotkycontroller) — cùng mục mẫu, trước đây lệch tên nên bị ẩn
            "chốt việc định kỳ": ["fa-calendar-alt", "Tổng hợp, xác nhận kết quả theo tuần / tháng / 6 tháng / năm."],
            "cảnh báo & nhắc việc": ["fa-bell", "Công việc quá hạn, sắp đến hạn, cần xử lý."],
            // 12/12/2026 tối — chủ dự án «đưa Phân công dự án vào nhóm Công việc, mặc định ai cũng truy cập» (SYS_MENU phancongduancontroller ở nhóm này;
            // quyền Xem cấp ở vai trò nền mặc định — DOCUMENTS/DuAn/phancong_macdinh_moinguoi_12-12.sql); danh sách tự lọc dự án của người xem
            "phân công dự án": ["fa-user-friends", "Người tham gia, quản lý chấm công, đối tác của dự án mình tham gia."],
            // 15/12/2026: dự báo công việc sắp tới (quanlycongviec_dubaocontroller, mọi người có quyền Xem, dữ liệu theo đơn vị đang chọn)
            "dự báo khối lượng & rủi ro": ["fa-chart-line", "Giờ làm dự kiến 1–4 tuần, ai quá tải, việc có nguy cơ trễ hạn."]
        }
    };
    function chuanTen(t) { return (t || "").toLowerCase().replace(/\s+/g, " ").trim(); }
    function nhomCon(tenPh, tenNhan) {
        var bo = NHOM_CON[chuanTen(tenPh)]; if (!bo) return null;
        // menu cũ có thể bỏ số «01.» trước tên nhóm con → khớp theo số, không có số thì theo tên
        var so = ((tenNhan || "").match(/^\s*(\d{2})/) || [])[1], ten = chuanTen((tenNhan || "").replace(/^\s*\d{2}\.?\s*/, ""));
        // 11/12 khuya: khớp TÊN trước (vd «04. Lương – Phụ cấp» trùng số 04 với Khen thưởng), rồi bí danh (nhóm con ngoài hình gộp vào mục gần nhất), cuối cùng theo số
        var theoTen = Object.keys(bo).filter(function (k) { return /^\d{2}$/.test(k) && chuanTen(bo[k][0]) === ten; })[0];
        if (theoTen) so = theoTen; else if (bo.bietDanh && bo.bietDanh[ten]) so = bo.bietDanh[ten];
        else if (!so || !bo[so]) so = null;
        var x = so && bo[so]; if (!x) return null;
        var hien = bo.hienMuc && bo.hienMuc[so] || null;   // 13/12: nhóm con mở / thu chỉ hiện các chức năng này (không một dòng)
        return { so: bo.khongSo ? "" : so, ten: x[0], icon: x[1], mota: x[2], goc: x[3] || [], trang: x[4] || "", motDong: !hien && (!!bo.motDong || (bo.motDongMuc || []).indexOf(so) >= 0), moTaDuoi: !!bo.moTaDuoi, hien: hien };
    }
    // 11/12/2026 chủ dự án «đúng và đủ như hình»: nhóm có MUC_MOTA chỉ hiện đúng các mục mẫu, mục ngoài mẫu ẩn khỏi menu (còn trong Ctrl+K)
    // 12/12/2026 P2-5 (chủ dự án «Làm P2-5»): BỎ lọc theo danh sách tên — mục nào hiện, thứ tự ra sao do SYS_MENU (/VaiTro › Chức năng: Hiện menu, Sort) + quyền;
    //   MUC_MOTA chỉ còn gắn icon + mô tả. Muốn ẩn một mục khỏi menu: tắt «Hiện menu» dòng SYS_MENU đó.
    function mucMoTa(tenPh, ten) { var bo = MUC_MOTA[chuanTen(tenPh)]; return bo && bo[chuanTen(ten)] || null; }
    // 13/12/2026 — chủ dự án «còn nhiều menu chưa có icon hoặc icon giống nhau, không có phân biệt»: mục chưa có icon riêng (sb-menu-bocuc.js)
    // lấy icon theo từ khoá trong tên; trong cùng một nhóm gốc không để hai mục trùng icon (khongTrungIcon). Chỉ hiển thị, không đổi quyền.
    var TU_ICON = [
        [/tổng quan|dashboard/, ["fa-th-large", "fa-tachometer-alt"]], [/định mức/, ["fa-ruler-combined"]], [/lợi nhuận/, ["fa-chart-pie", "fa-sack-dollar"]],
        [/kế hoạch.*năm/, ["fa-calendar-alt"]], [/kế hoạch tài chính/, ["fa-calculator"]], [/kế hoạch/, ["fa-clipboard-list", "fa-calendar-check"]],
        [/ghi nhận/, ["fa-receipt"]], [/chi phí/, ["fa-file-invoice-dollar", "fa-coins"]], [/tạm ứng/, ["fa-hand-holding-usd"]], [/thanh toán/, ["fa-money-check-alt"]],
        [/công nợ/, ["fa-balance-scale-left"]], [/phiếu thu|\bthu\b/, ["fa-donate"]], [/phiếu chi|\bchi\b/, ["fa-money-bill-wave"]], [/hoá đơn|hóa đơn/, ["fa-file-invoice"]],
        [/giờ ra|ra\/vào|ra vào/, ["fa-door-open"]], [/giờ công|giờ/, ["fa-user-clock", "fa-clock"]], [/kết quả/, ["fa-check-double", "fa-flag-checkered"]],
        [/báo cáo/, ["fa-file-alt", "fa-clipboard-list"]], [/thống kê|tổng hợp/, ["fa-chart-bar", "fa-table"]],
        [/vai trò/, ["fa-user-tag"]], [/tài khoản/, ["fa-users-cog", "fa-user"]], [/nhóm menu|nhóm quyền/, ["fa-layer-group"]], [/menu|chức năng/, ["fa-bars", "fa-stream"]],
        [/cập nhật|phục hồi/, ["fa-cloud-upload-alt", "fa-sync-alt"]], [/cấu hình|thiết lập/, ["fa-sliders-h", "fa-cogs"]], [/nhật ký|lịch sử/, ["fa-history"]],
        [/theo dõi/, ["fa-eye"]], [/bảo mật/, ["fa-lock"]], [/đánh giá|góp ý/, ["fa-star-half-alt", "fa-comment-dots"]], [/danh mục/, ["fa-list-ul"]],
        [/hợp đồng/, ["fa-file-signature"]], [/tài sản|thiết bị/, ["fa-laptop"]], [/văn bản|công văn/, ["fa-file-alt"]], [/hồ sơ/, ["fa-folder-open"]],
        [/dự án/, ["fa-project-diagram"]], [/công việc|việc/, ["fa-tasks"]], [/nhân sự|nhân viên|người/, ["fa-users"]], [/chấm công/, ["fa-calendar-check"]],
        [/lương|thu nhập/, ["fa-wallet"]], [/bán hàng|đơn hàng/, ["fa-shopping-cart"]], [/kho|nhập|xuất/, ["fa-boxes"]], [/phân bổ/, ["fa-th"]]
    ];
    var ICON_DU = ["fa-circle", "fa-square", "fa-dot-circle", "fa-bookmark", "fa-tag", "fa-cube", "fa-shapes", "fa-puzzle-piece", "fa-thumbtack", "fa-gem"];
    function iconTheoTen(ten) {
        var t = chuanTen(ten), ds = [];
        TU_ICON.forEach(function (r) { if (r[0].test(t)) r[1].forEach(function (i) { if (ds.indexOf(i) < 0) ds.push(i); }); });
        return ds.concat(ICON_DU);
    }
    function khongTrungIcon(ph) {   // nhóm con + mục mô tả giữ icon khai báo; mục khác trùng icon thì lấy lựa chọn kế tiếp theo tên
        var dung = {};
        ph.muc.forEach(function (m) { if (m.nc) dung[m.nc.icon] = 1; else if (m.mota && m.icon) dung[m.icon] = 1; });
        ph.muc.forEach(function (m) {
            if (m.nhan || m.nc || m.mota) return;
            if (m.icon && !dung[m.icon] && m.icon !== "fa-circle") { dung[m.icon] = 1; return; }
            var ds = [m.icon].concat(iconTheoTen(m.ten)).filter(function (i) { return i && i !== "fa-circle"; });
            var moi = ds.filter(function (i) { return !dung[i]; })[0] || m.icon || "fa-circle";
            m.icon = moi; dung[moi] = 1;
        });
    }
    function dungCay() {
        CAY = []; TAT_CA = [];
        var goc = d.getElementById("smartbee-left-tree"); if (!goc) return false;
        var ICON = {}, bc = w.SB_MENU_BOCUC;
        if (bc && bc.phanHe) bc.phanHe.forEach(function (ph) {
            (ph.muc || []).forEach(function (m) {
                if (!m.icon || m.nhan) return;
                (Array.isArray(m.k) ? m.k : [m.k || (m.url ? khoaUrl(m.url) : null)]).forEach(function (k) { if (k != null && !ICON[k]) ICON[k] = m.icon; });
            });
        });
        function mucTu(a, phu) {
            var href = a.getAttribute("href"); if (!href || href === "#") return null;
            var k = khoaUrl(href); if (k == null) return null;
            var t = a.querySelector(":scope > p"), ten = (t ? t.textContent : a.textContent).replace(/\s+/g, " ").trim();
            var o = { ten: ten, href: href, icon: ICON[k] || (k === "danhmucdungchung" || k === "home/danhmuc" ? "fa-th-list" : iconTheoTen(ten)[0]), khoa: k, phu: phu };
            // 08/12/2026: «Dự án của tôi» (action MenuDuAnCuaToi) chuyển hướng server về /ChamCongNhanVien/Index?dact=1
            // → thêm URL phụ có tham số dact=1 để sáng đúng mục này, không nhảy sang «Dữ liệu chấm công lao động».
            if (/\/menuduancuatoi\b/i.test(href)) o.khopUrl = "/ChamCongNhanVien/Index?dact=1";
            // 08/12/2026: GỘP «Chấm công nhanh · QR» vào «Chấm công sản lượng» — 12/12 P2-5: ẩn bằng SYS_MENU (chamcongchinhly_menuchamnhanhcontroller IsShowMenu = 0), không viết cứng ở đây
            return o;
        }
        Array.prototype.forEach.call(goc.children, function (li) {
            if (li.classList.contains("ddhn-menu")) return;   // 11/12/2026: mục «Điểm danh hôm nay» do sb-ddhn.js chèn vào menu cũ — menu mới tự chèn riêng, không lặp
            var a = li.querySelector(":scope > a.nav-link"); if (!a) return;
            var con = li.querySelector(":scope > ul.nav-treeview");
            if (!con) {   // liên kết đứng riêng: Dashboard (Trang chủ) / Tất cả danh mục
                var m = mucTu(a); if (!m) return;
                if (a.id === "header_home") {
                    CAY.push({ ma: "home", ten: "Dashboard", icon: "fa-home", muc: [
                        // 12/12/2026 tối — chủ dự án «Ban Giám đốc thì bỏ menu Trang chủ» (áp cả ceo / admin — anBgd()); «Tổng quan điều hành» đổi tên «Tổng quan»
                        { ten: "Trang chủ", href: "/", icon: "fa-home", khoa: "", anBgd: true },   // 11/12: Ban Giám đốc (trừ ceo/admin, vd hienltt) chỉ thấy «Tổng quan Ban Giám đốc» trong nhóm Dashboard
                        // 12/12/2026 tối — chủ dự án: «nhóm Dashboard bỏ menu Tổng quan (Home/DashboardTong), thay bằng Tổng quan điều hành (?tab=dieuhanh)»
                        //   → bỏ mục /Home/DashboardTong; «Tổng quan điều hành» hiện cho mọi người có quyền Xem home_dieuhanhcontroller (kể cả Ban Giám đốc — bỏ anBgd)
                        { ten: "Tổng quan", href: "/?tab=dieuhanh", icon: "fa-th-large", khoa: "", quyen: "home_dieuhanhcontroller" }] });   // 12/12: chức năng SYS_MENU riêng — hiện theo quyền Xem
                } else CAY.push({ ma: m.khoa, ten: m.ten, icon: iconCua(a) || m.icon, href: m.href, khoa: m.khoa, muc: [] });
                return;
            }
            var tenPh = ((a.querySelector(":scope > p") || a).textContent || "").replace(/\s+/g, " ").trim();
            var ds = [];
            Array.prototype.forEach.call(con.children, function (li2) {
                if (li2.classList.contains("ddhn-menu")) return;   // 12/12/2026: «Điểm danh hôm nay» do sb-ddhn.js chèn vào nhóm Chấm công – SL của menu cũ — menu mới tự chèn riêng
                var a2 = li2.querySelector(":scope > a.nav-link"); if (!a2) return;
                var con2 = li2.querySelector(":scope > ul.nav-treeview");
                if (!con2) { var m2 = mucTu(a2, tenPh); if (m2) { var mt = mucMoTa(tenPh, m2.ten); if (mt) { m2.icon = mt[0]; m2.mota = mt[1]; } ds.push(m2); } return; }
                var tenNhan = ((a2.querySelector(":scope > p") || a2).textContent || "").replace(/\s+/g, " ").trim(), mc = [];
                con2.querySelectorAll(":scope > li > a.nav-link").forEach(function (a3) { var m3 = mucTu(a3, tenPh + " › " + tenNhan); if (m3) mc.push(m3); });
                // 11/12/2026 (chủ dự án «cập nhật lại menu Quản lý nhân sự đúng những thành phần này»): nhóm có khai báo NHOM_CON (Quản lý Nhân sự)
                // hiện 5 thành phần (icon + mô tả) mở / thu từng thành phần; nhóm khác giữ danh sách phẳng như 07/12
                var nc = nhomCon(tenPh, tenNhan);
                [["quanlytamung/denghichi", "Đề nghị chi"], ["quanlytamung/thuhoi", "Tạm ứng và thu hồi"], ["quanlythu/thuchimoi", "Thu – Chi (New)"]].forEach(function (rieng) {
                var dnc = mc.filter(function (x) { return x.khoa === rieng[0]; }), ncD = dnc.length ? nhomCon(tenPh, rieng[1]) : null;
                if (ncD) { var maD = tenPh + "|" + ncD.ten; mc = mc.filter(function (x) { return dnc.indexOf(x) < 0; }); ds.push({ nhan: ncD.ten, nc: ncD, ma: maD }); dnc.forEach(function (x) { x.ncCua = maD; ds.push(x); }); }
                });
                // 11/12 khuya: mã thành phần theo TÊN thành phần (không theo nhãn cũ) → nhóm con cũ gộp bằng bí danh vào cùng một dòng
                if (mc.length && nc) { var maNc = tenPh + "|" + nc.ten; if (!ds.some(function (x) { return x.ma === maNc; })) ds.push({ nhan: tenNhan, nc: nc, ma: maNc }); mc.forEach(function (x) { x.ncCua = maNc; }); }
                if (mc.length) { ds = ds.concat(mc); }   // 07/12/2026 (chủ dự án): BỎ tiêu đề nhóm (.sbm-nhan) — chỉ hiện danh sách chức năng cho gọn
            });
            if (ds.some(function (x) { return !x.nhan; })) { var phMoi = { ma: li.id || a.id || tenPh, ten: tenPh, icon: iconCua(a) || "fa-folder", muc: ds }; khongTrungIcon(phMoi); CAY.push(phMoi); }
        });
        CAY.forEach(function (ph) {
            if (ph.href) TAT_CA.push({ ten: ph.ten, href: ph.href, icon: ph.icon, ph: "" });
            ph.muc.forEach(function (m) { if (!m.nhan && !(m.bgd && !laBgd()) && !(m.anBgd && anBgd()) && !(m.quyen && !coQuyenTc(m.quyen))) TAT_CA.push({ ten: m.ten, href: m.href, icon: m.icon, ph: ph.ten, phu: m.phu }); });
        });
        GOP.forEach(function (m) { var k = khoaUrl(m.href); if (!TAT_CA.some(function (x) { return khoaUrl(x.href) === k; })) TAT_CA.push({ ten: m.ten, href: m.href, icon: m.icon || "fa-file", ph: m.nhom }); });
        return CAY.length > 0;
    }

    function timHienTai() {
        var cur = new URL(location.href), kc = khoaUrl(location.href), tot = null, diem = -1;
        // 07/12/2026: nhớ mục menu con vừa bấm (sessionStorage) để sau khi chuyển trang GIỮ ĐÚNG mục đã chọn,
        // không bị nhảy sang mục trùng ở phân hệ khác (một chức năng có thể xuất hiện ở nhiều phân hệ).
        var chon = null; try { chon = JSON.parse(sessionStorage.getItem("sbmChon") || "null"); } catch (e) { }
        var curFull = cur.pathname.replace(/\/+$/, "") + cur.search;
        CAY.forEach(function (ph) {
            var ds = ph.href ? [{ href: ph.href, ten: ph.ten, _ph: true }] : ph.muc;
            ds.forEach(function (m) {
                if (m.nhan) return;
                // 08/12/2026: một mục có thể khớp qua URL phụ (khopUrl) — vd action chuyển hướng server MenuDuAnCuaToi
                // dừng ở /ChamCongNhanVien/Index?dact=1. khopUrl có tham số (dact=1) nên CHỈ khớp đúng trang đó,
                // không thể "dính" sáng ở trang khác cùng controller (Dữ liệu chấm công = /ChamCongNhanVien/Index không có tham số).
                var cands = m.khopUrl ? [m.href, m.khopUrl] : [m.href];
                for (var ci = 0; ci < cands.length; ci++) {
                    var u; try { u = new URL(cands[ci], location.href); } catch (e) { continue; }
                    if (khoaUrl(u.href) !== kc && !(m.khop && m.khop.indexOf(kc) >= 0)) continue;
                    var hop = true, n = 0;
                    u.searchParams.forEach(function (v, ten) { if (cur.searchParams.getAll(ten).indexOf(v) < 0) hop = false; n++; });
                    if (!hop) continue;
                    var dm = n;   // điểm = số tham số khớp + thưởng ưu tiên
                    if (chon) { if (chon.href === m.href) dm += 1000; if (chon.ma && ph.ma === chon.ma) dm += 100; }   // mục/phân hệ vừa bấm thắng tuyệt đối
                    if (u.pathname.replace(/\/+$/, "") + u.search === curFull) dm += 10;   // khớp đúng cả đường dẫn + tham số
                    if (dm > diem) { tot = { ph: ph, muc: m._ph ? null : m }; diem = dm; }
                }
            });
        });
        if (!tot && kc) {   // màn con cùng controller (vd /ThongTinNhanSu/Edit) → chỉ biết phân hệ
            var dau = kc.split("/")[0];
            CAY.some(function (ph) { return ph.muc.some(function (m) { if (!m.nhan && m.khoa && m.khoa.split("/")[0] === dau) { tot = { ph: ph, muc: null, gan: m }; return true; } }); });
        }
        HIEN_TAI = tot; return tot;
    }

    /* ---------------- MENU: vẽ ---------------- */
    var menuMoiBat = false;
    function cheDoMenu() { return doc("menu", "moi"); }   // 06/12 GĐ1b: mặc định MỌI tài khoản (quyền vẫn theo menu cũ)

    function nhoChon(href) {   // giữ cơ chế «mở lại trang cuối sau đăng nhập» của menu cũ (_Layout: SmartBee.LeftMenu.v2)
        try {
            var k = khoaUrl(href), cu = DUOC[k]; if (!cu || cu.gop) return;
            var u = new URL(href, location.href);
            localStorage.setItem("SmartBee.LeftMenu.v2:" + (H.getAttribute("data-sb-user") || "anonymous") + ":/:selected", JSON.stringify({ id: cu.id, url: u.pathname + u.search }));
        } catch (e) { }
    }

    // 11/12/2026: mục chỉ Ban Giám đốc (data-sb-bgd) — nhớ kết quả theo tài khoản trong phiên, hỏi máy chủ một lần (/Home/LaBanGiamDocApi, cùng luật tổng quan toàn công ty)
    // 12/12/2026: «Tổng quan Ban Giám đốc» thành chức năng riêng — /Home/LaBanGiamDocApi trả quyền Xem chức năng home_dashboardtongcontroller (Phân quyền vai trò / từng người); khoá nhớ đổi bgd → bgd2 để phiên đang mở hỏi lại
    var BGD = null;
    function laBgd() {
        if (BGD === null) {
            try { BGD = sessionStorage.getItem(khoaLuu("bgd2")); } catch (e) { BGD = undefined; }
            if (BGD === null || BGD === undefined) {
                BGD = "0";
                var x = new XMLHttpRequest(); x.open("GET", "/Home/LaBanGiamDocApi", true);
                x.onload = function () { try { var r = JSON.parse(x.responseText); BGD = r && r.Data ? "1" : "0"; sessionStorage.setItem(khoaLuu("bgd2"), BGD); if (d.getElementById("sbMenuMoi")) { veMenu(); try { veLoiVao(); } catch (e2) { } } } catch (e) { } d.querySelectorAll("[data-sb-bgd]").forEach(function (a) { a.hidden = BGD !== "1"; }); d.querySelectorAll("[data-sb-anbgd]").forEach(function (a) { a.hidden = anBgd() || (a.hasAttribute("data-sb-quyen") && !coQuyenTc(a.getAttribute("data-sb-quyen"))); }); };
                x.send();
            }
        }
        return BGD === "1";
    }
    // 11/12/2026 chủ dự án: «Trong nhóm Dashboard, bỏ Trang chủ và Tổng quan điều hành đối với hienltt» → Ban Giám đốc không phải ceo/admin chỉ thấy «Tổng quan Ban Giám đốc»
    // 12/12/2026 — chủ dự án «thành phần menu không có trong SYS_MENU → chức năng riêng cho SYS_MENU quản lý» (DOCUMENTS/HeThong/RaSoat_MenuNgoaiSYSMENU_12-12.md):
    // mục viết cứng có «quyen» (ControllerName SYS_MENU) chỉ hiện khi có quyền Xem — hỏi máy chủ một lần (/Home/QuyenXem), nhớ trong phiên theo tài khoản.
    var MA_TC = ["home_dieuhanhcontroller", "home_banketoancontroller"], QTC = null;
    function coQuyenTc(ma) {
        if (QTC === null) {
            try { QTC = JSON.parse(sessionStorage.getItem(khoaLuu("qtc1")) || "null"); } catch (e) { QTC = null; }
            if (!QTC) {
                QTC = [];
                var x = new XMLHttpRequest(); x.open("GET", "/Home/QuyenXem?ds=" + encodeURIComponent(MA_TC.join(",")), true);
                x.onload = function () { try { var r = JSON.parse(x.responseText); if (r && r.IsSuccess) { QTC = r.Data || []; sessionStorage.setItem(khoaLuu("qtc1"), JSON.stringify(QTC)); } } catch (e) { } d.querySelectorAll("[data-sb-quyen]").forEach(function (a) { a.hidden = !coQuyenTc(a.getAttribute("data-sb-quyen")) || (a.hasAttribute("data-sb-anbgd") && anBgd()); }); if (d.getElementById("sbMenuMoi")) { veMenu(); try { veLoiVao(); } catch (e2) { } } };
                x.send();
            }
        }
        return QTC.indexOf(String(ma).toLowerCase()) >= 0;
    }
    w.sbCoQuyenTc = coQuyenTc;
    // 12/12/2026 tối — chủ dự án: bỏ «Trang chủ» với MỌI Ban Giám đốc, kể cả ceo / admin (trước miễn ceo/admin); chỉ khi có «Tổng quan» để thay (cùng điều kiện HomeController.Index)
    function anBgd() { return laBgd() && coQuyenTc("home_dieuhanhcontroller"); }
    function veMenu() {
        var nav = d.querySelector(".main-sidebar .sidebar nav"); if (!nav) return;
        var cu = d.getElementById("sbMenuMoi"); if (cu) cu.remove();
        var moNho = []; try { moNho = JSON.parse(doc("menuMo", "[]")) || []; } catch (e) { }
        var ul = el("ul", "sbm-cay"); ul.id = "sbMenuMoi"; ul.setAttribute("aria-label", "Menu chính (bố cục mới)");
        // 11/12/2026 khuya: mục đứng riêng (vd «Báo cáo & Thống kê» cứng của Quản lý dự án) trùng một mục đã có trong nhóm → bỏ, chỉ giữ trong nhóm
        var trongNhom = {}; CAY.forEach(function (p) { p.muc.forEach(function (m) { var k = m.href && khoaUrl(m.href); if (k) trongNhom[k] = 1; }); });
        CAY.forEach(function (ph) {
            if (ph.href && !ph.muc.length && trongNhom[khoaUrl(ph.href)]) return;
            var li = el("li", "sbm-ph"); li.setAttribute("data-ma", ph.ma);
            var dangPh = HIEN_TAI && HIEN_TAI.ph === ph;
            // 11/12/2026 khuya — chủ dự án: «Nhóm Dashboard bỏ chức năng bên trong và gắn link vào tên nhóm» + «Việc này thực hiện khi nhóm chỉ có
            // một chức năng duy nhất» → MỌI nhóm chỉ còn đúng 1 chức năng hiện được (sau quyền / Ban Giám đốc / ẩn menu) thì tên nhóm là liên kết thẳng tới nó
            var hienDuoc = ph.href ? [] : ph.muc.filter(function (m) { return (m.nc || !m.nhan) && !m.anMenu && !m.ncCua && !(m.bgd && !laBgd()) && !(m.anBgd && anBgd()) && !(m.quyen && !coQuyenTc(m.quyen)); });
            var hrefPh = ph.href || (hienDuoc.length === 1 && !hienDuoc[0].nc && hienDuoc[0].href ? hienDuoc[0].href : null);
            if (hrefPh) {
                var a = el("a", "sbm-ph__dau", "<i class='fas " + esc(ph.icon) + " sbm-ic' aria-hidden='true'></i><span class='sbm-ten'>" + esc(ph.ten) + "</span>");
                a.href = hrefPh; a.title = ph.ten; if (dangPh) { a.classList.add("dang"); a.setAttribute("aria-current", "page"); }
                li.appendChild(a); ul.appendChild(li); return;
            }
            var mo = HIEN_TAI && HIEN_TAI.ph ? dangPh : moNho.indexOf(ph.ma) >= 0;   // 07/12: trang thuộc nhóm nào thì chỉ mở nhóm đó (nhóm cũ đóng lại)
            if (mo) li.classList.add("mo"); if (dangPh) li.classList.add("dang");
            var b = el("button", "sbm-ph__dau", "<i class='fas " + esc(ph.icon) + " sbm-ic' aria-hidden='true'></i><span class='sbm-ten'>" + esc(ph.ten) + "</span><i class='fas fa-chevron-right sbm-mui' aria-hidden='true'></i>");
            b.type = "button"; b.title = ph.ten; b.setAttribute("aria-expanded", mo ? "true" : "false");
            var ds = el("div", "sbm-ds"); ds.setAttribute("role", "group"); ds.setAttribute("aria-label", ph.ten);
            var ncDs = {}, ncMoNho = []; try { ncMoNho = JSON.parse(doc("menuNcMo", "[]")) || []; } catch (e) { }
            ph.muc.forEach(function (m) {
                if (m.nc) {   // 11/12/2026: thành phần (icon + tên + mô tả), mở / thu; mở sẵn thành phần chứa trang đang xem
                    var coDang = HIEN_TAI && HIEN_TAI.muc && HIEN_TAI.muc.ncCua === m.ma, moNc = coDang || ncMoNho.indexOf(m.ma) >= 0;
                    var khoi = el("div", "sbm-nc" + (moNc ? " mo" : "") + (coDang ? " dang" : ""));
                    var bn = el("button", "sbm-nc__dau", "<i class='fas " + esc(m.nc.icon) + " sbm-nc__ic' aria-hidden='true'></i><span class='sbm-nc__chu'><b>" + esc(m.nc.ten) + "</b>" + "</span><i class='fas fa-chevron-right sbm-nc__mui' aria-hidden='true'></i>");
                    bn.type = "button"; bn.title = m.nc.ten + " — " + m.nc.mota; bn.setAttribute("aria-expanded", moNc ? "true" : "false");
                    var dsNc = el("div", "sbm-nc__ds"); dsNc.setAttribute("role", "group"); dsNc.setAttribute("aria-label", m.nc.ten);
                    bn.addEventListener("click", function () {
                        var mo2 = !khoi.classList.contains("mo"); khoi.classList.toggle("mo", mo2); bn.setAttribute("aria-expanded", mo2 ? "true" : "false");
                        var l = []; ul.querySelectorAll(".sbm-nc.mo").forEach(function (x) { if (x.__ma) l.push(x.__ma); }); ghi("menuNcMo", JSON.stringify(l));
                    });
                    khoi.__ma = m.ma; khoi.__nc = m.nc; khoi.appendChild(bn); khoi.appendChild(dsNc); ds.appendChild(khoi); ncDs[m.ma] = dsNc; return;
                }
                if (m.nhan) { ds.appendChild(el("div", "sbm-nhan", esc(m.nhan))); return; }
                if (m.anMenu) return;   // 08/12/2026: ẩn khỏi menu trái (vd «Chấm công nhanh · QR» đã gộp) — vẫn còn trong Ctrl+K
                // 11/12/2026 khuya — chủ dự án: «các chức năng hãy bỏ dòng ghi chú dưới tên» → không vẽ <small> mô tả (nhóm con + mục), mô tả chỉ còn ở title
                var a2 = m.mota ? el("a", "sbm-muc sbm-muc--mt", "<i class='fas " + esc(m.icon) + " sbm-nc__ic' aria-hidden='true'></i><span class='sbm-nc__chu'><b>" + esc(m.ten) + "</b></span>")
                    : el("a", "sbm-muc sbm-muc--mt sbm-muc--ic", "<i class='fas " + esc(m.icon || "fa-circle") + " sbm-nc__ic' aria-hidden='true'></i><span class='sbm-nc__chu'><b>" + esc(m.ten) + "</b></span>");   // 13/12: mục thường cũng có icon riêng
                a2.setAttribute("data-sbm-ic", m.icon || ""); a2.href = m.href; a2.title = m.phu ? m.ten + " — " + m.phu : (m.mota ? m.ten + " — " + m.mota : m.ten);
                if (m.bgd) { a2.setAttribute("data-sb-bgd", ""); a2.hidden = !laBgd(); }
                if (m.anBgd) { a2.setAttribute("data-sb-anbgd", ""); a2.hidden = anBgd(); }
                if (m.quyen) { a2.setAttribute("data-sb-quyen", m.quyen); if (!coQuyenTc(m.quyen)) a2.hidden = true; }
                if (HIEN_TAI && HIEN_TAI.muc === m) { a2.classList.add("dang"); a2.setAttribute("aria-current", "page"); }
                (m.ncCua && ncDs[m.ncCua] || ds).appendChild(a2);
            });
            // 11/12/2026 chủ dự án «bị lặp chức năng quá nhiều»: thành phần chỉ có MỘT chức năng → bấm thẳng vào thành phần (không mở danh sách
            // lặp lại cùng tên); thành phần nhiều chức năng thì mục trùng tên thành phần bỏ phần tên lặp. Thành phần rỗng (không quyền) ẩn.
            Object.keys(ncDs).forEach(function (ma) {
                var dsNc = ncDs[ma], khoi = dsNc.parentNode, bn = khoi && khoi.querySelector(".sbm-nc__dau"); if (!bn) return;
                var con = [].filter.call(dsNc.children, function (x) { return x.tagName === "A" && !x.hidden; });
                if (!con.length) { khoi.hidden = true; return; }
                // 11/12 khuya (chủ dự án «theo như hình», mọi tài khoản): nhóm motDong (Quản lý Nhân sự · Quản lý Tài chính) — mỗi thành phần
                // là MỘT dòng (icon + tên + mô tả, không số) mở màn gốc (NHOM_CON phần tử 4; không có quyền màn gốc → chức năng đầu được phép).
                // Chức năng khác của thành phần không thành dòng menu: vào từ thanh «lối vào» đầu trang (veLoiVao) + Ctrl+K; vẫn giữ trong cây (ẩn) cho ghim / gần đây.
                var ncCfg = khoi.__nc || {};
                // 13/12/2026: nhóm con «hien» (Chấm công – Thu nhập 6 mục như hình) — giữ khối mở / thu, chỉ hiện đúng các chức năng khai báo, đúng thứ tự
                if (ncCfg.hien) {
                    var thuTu = []; ncCfg.hien.forEach(function (g) { con.forEach(function (x) { if (khoaUrl(x.getAttribute("href")) === g && thuTu.indexOf(x) < 0) thuTu.push(x); }); });
                    con.forEach(function (x) { if (thuTu.indexOf(x) < 0) { x.classList.remove("dang"); x.removeAttribute("aria-current"); x.hidden = true; x.setAttribute("data-sbm-an", ""); } });
                    if (!thuTu.length) { khoi.hidden = true; return; }
                    thuTu.forEach(function (x) { dsNc.appendChild(x); });
                    if (thuTu.some(function (x) { return x.classList.contains("dang"); })) { khoi.classList.add("mo", "dang"); bn.setAttribute("aria-expanded", "true"); }
                    var mui0 = bn.querySelector(".sbm-nc__mui"); if (mui0) mui0.className = "fas fa-chevron-right sbm-nc__mui";
                    khoi.classList.add("sbm-nc--hien");
                    return;
                }
                if (ncCfg.motDong) {
                    var goc = null; (ncCfg.goc || []).some(function (g) { goc = con.filter(function (x) { return khoaUrl(x.getAttribute("href")) === g; })[0]; return !!goc; });
                    goc = goc || con[0];
                    var lk1 = el("a", "sbm-nc__dau sbm-nc__lk sbm-muc", bn.innerHTML); lk1.href = ncCfg.trang || goc.getAttribute("href"); lk1.title = ncCfg.ten + (ncCfg.mota ? " — " + ncCfg.mota : "");
                    if (ncCfg.trang && khoaUrl(ncCfg.trang) === khoaUrl(location.href)) { lk1.classList.add("dang"); lk1.setAttribute("aria-current", "page"); }
                    var mui1 = lk1.querySelector(".sbm-nc__mui, .fa-chevron-right, .fa-chevron-down"); if (mui1) mui1.remove();
                    if (con.some(function (x) { return x.classList.contains("dang"); })) { lk1.classList.add("dang"); lk1.setAttribute("aria-current", "page"); }
                    con.forEach(function (x) { x.classList.remove("dang"); x.removeAttribute("aria-current"); x.hidden = true; x.setAttribute("data-sbm-an", ""); });
                    if (ncCfg.moTaDuoi && ncCfg.mota) { var chu1 = lk1.querySelector(".sbm-nc__chu"); if (chu1) chu1.appendChild(el("small", "", esc(ncCfg.mota))); khoi.classList.add("sbm-nc--the"); ds.querySelectorAll(".sbm-nc--cuoi").forEach(function (x) { x.classList.remove("sbm-nc--cuoi"); }); khoi.classList.add("sbm-nc--cuoi"); }   // 13/12: Quản lý Tài chính theo hình
                    khoi.replaceChild(lk1, bn); dsNc.hidden = true; khoi.classList.add("sbm-nc--mot"); khoi.classList.remove("mo");
                    return;
                }
                if (con.length === 1) {
                    var lk = el("a", "sbm-nc__dau sbm-nc__lk", bn.innerHTML); lk.href = con[0].getAttribute("href"); lk.title = con[0].title || bn.title;
                    var mui = lk.querySelector(".sbm-nc__mui, .fa-chevron-right, .fa-chevron-down"); if (mui) mui.remove();
                    if (con[0].classList.contains("dang")) { lk.classList.add("dang"); lk.setAttribute("aria-current", "page"); }
                    con[0].classList.add("sbm-muc"); lk.classList.add("sbm-muc");   // giữ nhận diện mục (Gần đây / nhớ chọn)
                    khoi.replaceChild(lk, bn); dsNc.remove(); khoi.classList.add("sbm-nc--mot"); khoi.classList.remove("mo");
                    return;
                }
                // 11/12/2026 khuya chủ dự án «bỏ các group menu bên trong» (mọi tài khoản): thành phần nhiều chức năng không còn là nhóm mở/thu —
                // các chức năng đưa ra thẳng dưới nhóm chính, đúng chỗ thành phần cũ (giữ thứ tự), mang icon của thành phần.
                var ic = bn.querySelector(".sbm-nc__ic"), icCls = ic ? ic.className : "fas fa-circle sbm-nc__ic";
                con.forEach(function (x) {
                    var ten = (x.querySelector("b") || x).textContent.trim();
                    x.className = "sbm-muc sbm-muc--mt sbm-muc--phang" + (x.classList.contains("dang") ? " dang" : "");
                    var icRieng = x.getAttribute("data-sbm-ic");   // 13/12: dùng icon riêng của chức năng (không mượn chung icon nhóm con → hết trùng)
                    x.innerHTML = "<i class='" + esc(icRieng && icRieng !== "fa-circle" ? "fas " + icRieng + " sbm-nc__ic" : icCls) + "' aria-hidden='true'></i><span class='sbm-nc__chu'><b>" + esc(ten) + "</b></span>";
                    ds.insertBefore(x, khoi);
                });
                khoi.remove();
            });
            b.addEventListener("click", function () {
                if (thuGon()) { moBay(li, ph, true); return; }
                var m2 = !li.classList.contains("mo"); li.classList.toggle("mo", m2); b.setAttribute("aria-expanded", m2 ? "true" : "false");
                var ds2 = []; ul.querySelectorAll(".sbm-ph.mo").forEach(function (x) { ds2.push(x.getAttribute("data-ma")); }); ghi("menuMo", JSON.stringify(ds2));
            });
            li.addEventListener("mouseenter", function () { if (thuGon()) moBay(li, ph); });
            li.addEventListener("mouseleave", function () { if (thuGon()) henDongBay(); });
            li.appendChild(b); li.appendChild(ds); ul.appendChild(li);
        });
        // 12/12/2026 (chủ dự án): bỏ nút «Dùng menu cũ» khỏi cuối menu trái — vẫn đổi được qua bảng lệnh Ctrl+K («Dùng menu cũ / mới»)
        ul.addEventListener("click", function (e) {
            var a = e.target.closest && e.target.closest("a[href]"); if (!a) return; nhoChon(a.getAttribute("href"));
            var li = a.closest(".sbm-ph");
            // 07/12/2026: ghi mục con vừa bấm (href + phân hệ) để timHienTai giữ đúng trạng thái chọn sau khi chuyển trang
            if (a.classList.contains("sbm-muc")) { try { sessionStorage.setItem("sbmChon", JSON.stringify({ href: a.getAttribute("href"), ma: li ? li.getAttribute("data-ma") : null })); } catch (er) { } }
            // 07/12/2026 (chủ dự án): chọn mục thuộc nhóm khác → đóng các nhóm đang mở khác, chỉ giữ nhóm của mục vừa chọn (cả lần mở trang sau)
            if (!li || !a.classList.contains("sbm-muc")) return;
            ul.querySelectorAll(".sbm-ph.mo").forEach(function (x) { if (x !== li) { x.classList.remove("mo"); var bx = x.querySelector(".sbm-ph__dau"); if (bx) bx.setAttribute("aria-expanded", "false"); } });
            ghi("menuMo", JSON.stringify([li.getAttribute("data-ma")]));
        });
        // 11/12/2026: liên kết đứng riêng cấp gốc (vd «Báo cáo & Thống kê») trùng một chức năng đã nằm trong nhóm → ẩn, tránh lặp
        (function () {
            function kh(h) { return String(h || "").toLowerCase().split(/[?#]/)[0].replace(/\/index$/, "").replace(/\/$/, ""); }
            var trongNhom = {}; ul.querySelectorAll(".sbm-ds a[href]").forEach(function (x) { if (!x.hidden) trongNhom[kh(x.getAttribute("href"))] = 1; });
            ul.querySelectorAll(":scope > .sbm-ph > a.sbm-ph__dau[href]").forEach(function (x) { if (trongNhom[kh(x.getAttribute("href"))] && kh(x.getAttribute("href")) !== "") x.parentNode.hidden = true; });
        })();
        nav.appendChild(ul);
        // 10/12/2026: «Gần đây» (sb-menu-loitat.js) — ghi trang chức năng đang mở (mục menu đã khớp, đã lọc quyền) một lần mỗi lần mở trang
        if (w.SBLoiTatMenu && HIEN_TAI) {
            var mGd = HIEN_TAI.muc || (HIEN_TAI.ph && HIEN_TAI.ph.href ? HIEN_TAI.ph : null);
            if (mGd && !mGd.anMenu) w.SBLoiTatMenu.ghiGanDay({ href: mGd.href, ten: mGd.ten, icon: mGd.icon });
        }
        ganLocGhim(ul);
        // cuộn mục đang chọn vào GIỮA khung menu cho dễ thấy (08/12/2026 — chủ dự án; cuộn trong khung menu, không cuộn cả trang)
        // 11/12/2026 (chủ dự án): đích cuộn là MỤC THẬT trong cây (.sbm-ds / mục cấp 1) — KHÔNG lấy mục trùng ở khu «Đã ghim» / «Gần đây»
        // (trước lấy .sbm-muc.dang đầu tiên → trúng mục Gần đây ở đầu menu). Chỉ cuộn khung menu; không có khung cuộn thì bỏ qua (không cuộn cả trang).
        function cuonGiua() {
            var a = ul.querySelector(".sbm-ds .sbm-muc.dang, a.sbm-ph__dau.dang"); if (!a || thuGon() || !a.getBoundingClientRect || !a.getClientRects().length) return;
            var sc = a.parentElement;   // tìm khung cuộn thật của menu
            while (sc && sc !== d.body) { var ov = getComputedStyle(sc).overflowY; if (/(auto|scroll|overlay)/.test(ov) && sc.scrollHeight > sc.clientHeight + 4) break; sc = sc.parentElement; }
            if (!sc || sc === d.body) return;
            try {
                var dich = a.getBoundingClientRect().top - sc.getBoundingClientRect().top + sc.scrollTop - (sc.clientHeight - a.offsetHeight) / 2;
                sc.scrollTop = Math.max(0, Math.min(dich, sc.scrollHeight - sc.clientHeight));
            } catch (e) { }
        }
        setTimeout(cuonGiua, 400);
        // điện thoại / máy tính bảng: menu trượt ra (body.sidebar-open) → cuộn mục thật vào giữa một lần nữa
        // (menu có thể dựng lại nhiều lần → chỉ một bộ theo dõi, luôn gọi hàm của lần dựng mới nhất)
        d.body.__sbmCuonGiua = cuonGiua;
        if (w.MutationObserver && !d.body.__sbmTheoDoiMo) {
            d.body.__sbmTheoDoiMo = 1; var moTruoc = d.body.classList.contains("sidebar-open");
            new MutationObserver(function () { var mo = d.body.classList.contains("sidebar-open"); if (mo && !moTruoc && d.body.__sbmCuonGiua) setTimeout(d.body.__sbmCuonGiua, 320); moTruoc = mo; })
                .observe(d.body, { attributes: true, attributeFilter: ["class"] });
        }
    }

    /* ---- 11/12/2026 khuya — THANH «LỐI VÀO» CÙNG MỤC (chủ dự án «gắn các màn đã có vào menu phù hợp nhất») ----
       Nhóm một-dòng (Quản lý Nhân sự · Quản lý Tài chính): menu chỉ một dòng / mục theo hình; trang thuộc mục đó có từ 2 chức năng được phép
       → đầu trang một hàng liên kết tới các chức năng cùng mục (lấy từ cây menu đã lọc quyền — không gọi máy chủ, không quyền mới). */
    function veLoiVao() {
        if (d.getElementById("sbLoiVao")) return;
        if (/^(danhmucdungchung|home\/danhmuc)$/.test(khoaUrl(location.href) || "")) return;   // 11/12: màn gốc «Danh mục dùng chung» đã có danh sách danh mục riêng
        var kc = khoaUrl(location.href), hm = HIEN_TAI && HIEN_TAI.muc, ph = null, ma = null, quaGoc = false;
        if (hm && hm.ncCua) { ph = HIEN_TAI.ph; ma = hm.ncCua; }
        else CAY.some(function (p) { return p.muc.some(function (m) { if (m.nc && m.nc.motDong && (m.nc.goc || []).indexOf(kc) >= 0) { ph = p; ma = m.ma; quaGoc = true; return true; } return false; }); });
        if (!ph || !ma) return;
        var dau = ph.muc.filter(function (m) { return m.ma === ma && m.nc; })[0]; if (!dau || !(dau.nc.motDong || dau.nc.hien)) return;
        // 13/12/2026: nhóm con «hien» — 6 chức năng đã là dòng menu; thanh lối vào chỉ hiện khi đang ở chức năng KHÁC của mục (ẩn khỏi menu) để quay lại / chuyển nhanh
        if (dau.nc.hien && dau.nc.hien.indexOf(kc) >= 0) return;
        if (dau.nc.trang && khoaUrl(dau.nc.trang) === kc) return;   // trang riêng, độc lập của mục: không thanh lối vào
        var ds = ph.muc.filter(function (m) { return !m.nhan && m.ncCua === ma && !m.anMenu; });
        if (ds.length < 2) return;
        var khung = d.getElementById("idpagebodywrapper"); if (!khung) return;
        var dang = hm && ds.indexOf(hm) >= 0 ? hm : null;
        if (!dang) dang = ds.filter(function (m) { return khoaUrl(m.href) === kc; })[0] || null;
        if (!dang && quaGoc) (dau.nc.goc || []).some(function (g) { dang = ds.filter(function (m) { return khoaUrl(m.href) === g; })[0] || null; return !!dang; });
        var nav = el("nav", "sb-loivao"); nav.id = "sbLoiVao"; nav.setAttribute("aria-label", dau.nc.ten + " — chức năng cùng mục");
        // 11/12/2026 khuya — chủ dự án «bỏ các tiêu đề đầu tab»: không vẽ nhãn tên mục ở đầu thanh (tên đã có ở đường dẫn + mục menu đang chọn)
        var h = "<div class='sb-loivao__ds'>";
        ds.forEach(function (m) { var on = m === dang; h += "<a class='sb-loivao__muc" + (on ? " dang" : "") + "' href='" + esc(m.href) + "'" + (on ? " aria-current='page'" : "") + ">" + esc(m.ten) + "</a>"; });
        nav.innerHTML = h + "</div>";
        khung.insertBefore(nav, khung.firstChild);
        nav.addEventListener("click", function (e) { var a = e.target.closest && e.target.closest("a[href]"); if (a) nhoChon(a.getAttribute("href")); });
        var on = nav.querySelector(".sb-loivao__muc.dang"), dsN = nav.querySelector(".sb-loivao__ds");
        if (on && dsN.scrollWidth > dsN.clientWidth) dsN.scrollLeft = on.offsetLeft - 10;
        setTimeout(function () { try { w.dispatchEvent(new Event("resize")); } catch (e) { } }, 0);   // bảng «lấp đầy» tính lại chiều cao
        // 11/12/2026 khuya — chủ dự án «làm gọn vùng này»: màn đã có thanh tab nhóm (site.js sbTabNhom/sbTabGom, .sb-tabgom — vd Theo dõi dự án ·
        // Dự án quá hạn) → không để hai thanh chồng nhau lặp tên màn: đưa các lối vào KHÁC màn đang mở vào cuối thanh tab nhóm (liên kết thường,
        // không data-tt nên không bị thanh tab bắt), bỏ thanh lối vào riêng. Thanh tab nhóm vẽ sau (chờ quyền) → thử lại tối đa ~4 giây.
        var lan = 0;
        (function gop() {
            if (!nav.isConnected) return;
            // chỉ thanh tab nhóm .sb-tabgom (site.js); KHÔNG gộp vào .ttn-tabs Chấm công – Thu nhập (chủ dự án «tránh nhúng tùm lum»)
            var tg = khung.querySelector(".sb-tabgom");
            if (!tg) { if (++lan < 20) setTimeout(gop, 200); return; }
            var laUl = tg.tagName === "UL";
            var coSan = {}; tg.querySelectorAll("a[href]").forEach(function (a) { var k = khoaUrl(a.getAttribute("href")); if (k) coSan[k] = 1; });
            ds.forEach(function (m) {
                if (m === dang || coSan[khoaUrl(m.href)]) return;
                var a = el("a", laUl ? "nav-link" : "sb-loivao-gop", esc(m.ten)); a.href = m.href; a.title = dau.nc.ten + " › " + m.ten;
                a.addEventListener("click", function () { nhoChon(m.href); });
                if (laUl) { var li = el("li", "nav-item sb-loivao-gop"); li.appendChild(a); tg.appendChild(li); } else tg.appendChild(a);
            });
            nav.remove(); try { w.dispatchEvent(new Event("resize")); } catch (e) { }
        })();
    }

    /* ---- 06/12 GĐ1b: ô LỌC trong menu + mục GHIM (★) — chỉ trên các mục người dùng đã có quyền (đã nằm trong cây) ---- */
    // 07/12/2026 — MẪU BỐ CỤC THEO VỊ TRÍ (sb-bocuc.js): chưa ghim riêng ở máy này → dùng lối tắt của mẫu vị trí / ghim riêng đã lưu máy chủ
    // (đã lọc quyền ở máy chủ; ở đây còn chỉ lấy mục CÓ trong menu đã lọc quyền → không bao giờ hiện mục ngoài quyền). Ghim ★ ở máy này vẫn thắng.
    var ghimMau = null;
    var GHIM_TOI_DA = w.SBLoiTatMenu ? w.SBLoiTatMenu.TOI_DA_GHIM : 12;   // 10/12/2026: có khu lối tắt (sb-menu-loitat.js) → tối đa 5
    function coGhimRieng() { return doc("ghim", null) !== null; }
    function dsGhim(ul) {
        if (coGhimRieng() || !ul || !ghimMau) { try { var a = JSON.parse(doc("ghim", "[]")); return Array.isArray(a) ? a : []; } catch (e) { return []; } }
        var theoKhoa = {}; ul.querySelectorAll(".sbm-ds .sbm-muc").forEach(function (x) { var k = khoaUrl(x.getAttribute("href")); if (k != null && !theoKhoa[k]) theoKhoa[k] = x; });
        return ghimMau.map(function (g) { var x = theoKhoa[khoaUrl(g.href)]; return x ? { href: x.getAttribute("href"), ten: g.ten || (x.querySelector("span") || x).textContent.trim() } : null; }).filter(Boolean);
    }
    function veGhim(ul) {
        var nhom = ul.querySelector(".sbm-ghim-nhom"); if (!nhom) return;
        var coQuyen = {}; ul.querySelectorAll(".sbm-ds .sbm-muc").forEach(function (a) { coQuyen[a.getAttribute("href")] = a; });
        var ds = dsGhim(ul).filter(function (g) { return coQuyen[g.href]; });
        var rieng = coGhimRieng();
        var nhanGhim = (rieng || !ghimMau ? "Đã ghim" : "Lối tắt theo vị trí") + (rieng && w.SBBoCuc ? " <button type='button' class='sbm-ghim-vemau' title='Bỏ ghim riêng, dùng lối tắt của mẫu vị trí'>Về mẫu</button>" : "");
        if (w.SBLoiTatMenu) {   // 10/12/2026: khu lối tắt «Đã ghim» (tối đa 5) + «Gần đây» vẽ ở sb-menu-loitat.js — dữ liệu ghim vẫn của sb-khung
            ds = ds.slice(0, GHIM_TOI_DA);
            var ICON = {}; CAY.forEach(function (ph) { if (ph.href) ICON[ph.href] = ph.icon; ph.muc.forEach(function (m) { if (!m.nhan && !ICON[m.href]) ICON[m.href] = m.icon; }); });
            var dangA = ul.querySelector(".sbm-ds .sbm-muc.dang, a.sbm-ph__dau.dang");
            var quyen2 = {}; Object.keys(coQuyen).forEach(function (h) { quyen2[h] = coQuyen[h]; });
            ul.querySelectorAll("a.sbm-ph__dau[href]").forEach(function (a) { quyen2[a.getAttribute("href")] = a; });   // mục cấp 1 đứng riêng (Tất cả danh mục)
            w.SBLoiTatMenu.ve({
                nhom: nhom, ghim: ds, nhanGhim: nhanGhim, coQuyen: quyen2,
                icon: function (h) { return ICON[h]; }, dangHref: dangA ? dangA.getAttribute("href") : null,
                boGhim: function (h) { var g = coQuyen[h]; if (g) doiGhim(g, ul); }
            });
        } else {
        nhom.hidden = !ds.length;
        var nhan = nhom.querySelector(".sbm-nhan--ghim");   // 07/12: nhãn theo nguồn + «Về mẫu của vị trí»
        if (nhan) nhan.innerHTML = nhanGhim;
        var hop = nhom.querySelector(".sbm-ghim-ds"); hop.innerHTML = "";
        ds.forEach(function (g) {
            var goc = coQuyen[g.href];
            var a = el("a", "sbm-muc sbm-muc--ghim" + (goc.classList.contains("dang") ? " dang" : ""), "<i class='fas fa-star sbm-ghim-ic' aria-hidden='true'></i><span>" + esc(g.ten) + "</span>");
            a.href = g.href; a.title = g.ten; hop.appendChild(a);
        });
        }
        ul.querySelectorAll(".sbm-ds .sbm-muc").forEach(function (a) {
            var on = ds.some(function (g) { return g.href === a.getAttribute("href"); });
            a.classList.toggle("sbm-da-ghim", on);
            var sao = a.querySelector(".sbm-sao"); if (sao) { sao.setAttribute("aria-pressed", on ? "true" : "false"); sao.title = on ? "Bỏ ghim" : "Ghim lên đầu menu"; }
        });
    }
    function doiGhim(a, ul) {
        var href = a.getAttribute("href"), ten = (a.querySelector("span") || a).textContent.trim();
        var ds = dsGhim(ul), i = -1; ds.forEach(function (g, k) { if (g.href === href) i = k; });
        if (i < 0 && ds.length >= GHIM_TOI_DA) {   // 10/12/2026 (chủ dự án): tối đa 5 chức năng ghim
            if (w.SBLoiTatMenu) w.SBLoiTatMenu.baoNhe("Chỉ ghim tối đa " + GHIM_TOI_DA + " chức năng"); return;
        }
        if (i >= 0) ds.splice(i, 1); else ds.push({ href: href, ten: ten });
        ghi("ghim", JSON.stringify(ds.slice(0, GHIM_TOI_DA))); veGhim(ul);
        // 07/12/2026: lưu ghim riêng lên máy chủ (theo tài khoản, có lịch sử) → máy khác / điện thoại cũng thấy; lỗi thì vẫn giữ ở máy này
        if (w.SBBoCuc) w.SBBoCuc.lay().then(function (dl) { var r = w.jQuery.extend({}, (dl && dl.Rieng) || {}); r.LoiTat = ds.slice(0, GHIM_TOI_DA); return w.SBBoCuc.luuRieng(r); });
    }
    function veMauGhim(ul) {   // bỏ ghim riêng (máy này + máy chủ), giữ phần sắp xếp riêng khác (Bàn làm việc)
        try { localStorage.removeItem(khoaLuu("ghim")); } catch (e) { }
        if (!w.SBBoCuc) { veGhim(ul); return; }
        w.SBBoCuc.lay(true).then(function (dl) {
            var r = w.jQuery.extend({}, (dl && dl.Rieng) || {}); delete r.LoiTat;
            return (Object.keys(r).length ? w.SBBoCuc.luuRieng(r) : w.SBBoCuc.veMau());
        }).then(function (dl) { ghimMau = ((dl && dl.BoCuc) || {}).LoiTat || []; veGhim(ul); });
    }
    function locMenu(ul, q) {
        var k = chuan(q); ul.classList.toggle("sbm-dang-loc", !!k);
        var dau = null;
        ul.querySelectorAll(".sbm-ph").forEach(function (li) {
            var coMuc = false, ds = li.querySelector(".sbm-ds"), tenPh = chuan((li.querySelector(".sbm-ten") || {}).textContent);
            if (!ds) { var khop0 = !k || tenPh.indexOf(k) >= 0; li.hidden = !khop0; if (k && khop0 && !dau) dau = li.querySelector("a"); return; }
            var phKhop = k && tenPh.indexOf(k) >= 0;
            ds.querySelectorAll(".sbm-muc:not([data-sbm-an])").forEach(function (a) {   // 11/12 khuya: chức năng ẩn sau dòng một-mục (data-sbm-an) không bị lọc làm hiện lại
                var khop = !k || phKhop || chuan(a.textContent + " " + (a.title || "")).indexOf(k) >= 0;
                a.hidden = !khop; if (khop) coMuc = true; if (k && khop && !dau) dau = a;
            });
            ds.querySelectorAll(".sbm-nhan").forEach(function (n) { n.hidden = !!k; });
            ds.querySelectorAll(".sbm-nc").forEach(function (n) { n.hidden = !!k && !n.querySelector(".sbm-muc:not([hidden])"); n.classList.toggle("sbm-nc--loc", !!k); });
            li.hidden = !!k && !coMuc;
            li.classList.toggle("sbm-mo-loc", !!k && coMuc);
        });
        var gn = ul.querySelector(".sbm-ghim-nhom"); if (gn) gn.classList.toggle("sbm-an-loc", !!k);
        var trong = ul.querySelector(".sbm-loc-trong"); if (trong) trong.hidden = !k || !!dau;
        return dau;
    }
    function ganLocGhim(ul) {
        // ô lọc
        var liLoc = el("li", "sbm-loc");
        liLoc.innerHTML = "<label class='sbm-loc__o'><i class='fas fa-search' aria-hidden='true'></i><input type='search' id='sbmLoc' placeholder='Lọc menu…' autocomplete='off' aria-label='Lọc mục trong menu' />" +
            "<kbd title='Mở bảng lệnh'>" + (MAC ? "⌘" : "Ctrl") + " K</kbd></label><div class='sbm-loc-trong' hidden>Không có mục phù hợp — <button type='button' class='sbm-loc-ai'>tìm bằng " + (MAC ? "⌘" : "Ctrl") + "+K</button></div>";
        ul.insertBefore(liLoc, ul.firstChild);
        var inp = liLoc.querySelector("input");
        inp.addEventListener("input", function () { locMenu(ul, inp.value); });
        inp.addEventListener("keydown", function (e) {
            if (e.key === "Enter") { var a = locMenu(ul, inp.value); if (a) { e.preventDefault(); nhoChon(a.getAttribute("href")); location.href = a.href; } }
            else if (e.key === "Escape") { if (inp.value) { e.stopPropagation(); inp.value = ""; locMenu(ul, ""); } else inp.blur(); }
            else if (e.key === "ArrowDown") { var ds = [].filter.call(ul.querySelectorAll("a[href]"), function (x) { return x.offsetParent; }); if (ds[0]) { e.preventDefault(); ds[0].focus(); } }
        });
        liLoc.querySelector(".sbm-loc-ai").addEventListener("click", function () { moLenh(inp.value); });
        liLoc.querySelector("kbd").addEventListener("click", function (e) { e.preventDefault(); moLenh(inp.value); });
        // nhóm ghim
        var liG = el("li", "sbm-ghim-nhom"); liG.hidden = true;
        liG.innerHTML = "<div class='sbm-nhan sbm-nhan--ghim'>Đã ghim</div><div class='sbm-ghim-ds'></div>";
        ul.insertBefore(liG, liLoc.nextSibling);
        // nút ★ trên từng mục (span — không lồng button trong a)
        ul.querySelectorAll(".sbm-ds .sbm-muc").forEach(function (a) {
            var sao = el("span", "sbm-sao", "<i class='fas " + (w.SBLoiTatMenu ? "fa-thumbtack" : "fa-star") + "' aria-hidden='true'></i>");   // 10/12: icon ghim
            sao.setAttribute("role", "button"); sao.setAttribute("tabindex", "-1"); sao.setAttribute("aria-label", "Ghim / bỏ ghim");
            a.appendChild(sao);
        });
        ul.addEventListener("click", function (e) {
            var vm = e.target.closest && e.target.closest(".sbm-ghim-vemau"); if (vm) { e.preventDefault(); e.stopImmediatePropagation(); veMauGhim(ul); return; }   // 07/12
            var sao = e.target.closest && e.target.closest(".sbm-sao"); if (!sao) return;
            e.preventDefault(); e.stopImmediatePropagation(); doiGhim(sao.closest("a"), ul);
        }, true);
        veGhim(ul);
        if (w.SBBoCuc && w.jQuery) w.SBBoCuc.lay().then(function (dl) { ghimMau = ((dl && dl.BoCuc) || {}).LoiTat || []; veGhim(ul); });   // 07/12: lối tắt theo mẫu vị trí
    }

    /* ---- 06/12 GĐ1b: Ô CHỌN ĐƠN VỊ đầu menu (LeftMenu/Default.cshtml #sbhDonVi) — logo chữ viết tắt + tên; đổi đơn vị dùng .sb-donvi-item (Header) ---- */
    function vietTat(t) {
        var bo = { "cong": 1, "ty": 1, "tnhh": 1, "co": 1, "phan": 1, "cp": 1, "mtv": 1, "va": 1, "&": 1, "-": 1, "–": 1 };
        var tu = String(t || "").trim().split(/\s+/).filter(function (x) { return x && !bo[chuan(x)]; });
        if (!tu.length) return "SB";
        var vt = tu.length === 1 ? tu[0].slice(0, 2) : tu[0][0] + tu[tu.length - 1][0];
        return vt.toUpperCase();
    }
    var dvDs = null, dvBay = null;
    function veDonVi(ds) {
        dvDs = ds || [];
        var cur = dvDs.filter(function (x) { return x.IsDangChon; })[0] || dvDs[0];
        var ten = cur ? cur.TenDonVi : "", logo = d.getElementById("sbhDvLogo"), t = d.getElementById("sbhDvTen"), phu = d.getElementById("sbhDvPhu"), nut = d.getElementById("sbhDonVi");
        if (!nut) return;
        if (ten) { t.textContent = ten; logo.textContent = vietTat(ten); nut.title = ten + (dvDs.length > 1 ? " — bấm để đổi đơn vị" : ""); }
        var hdr = d.getElementById("sbhHdrDv"); if (hdr && ten) { hdr.textContent = vietTat(ten); hdr.parentNode.title = ten + " — mở menu"; }
        phu.textContent = cur && cur.IsXemTatCa ? "Xem tất cả đơn vị" : (cur && cur.TenVaiTro ? cur.TenVaiTro : "SmartBee");
        nut.classList.toggle("sbh-dv--mot", dvDs.length < 2);
    }
    function napDonVi() {
        var nut = d.getElementById("sbhDonVi"); if (!nut) return;
        var k = "sbkDonVi:" + NGUOI;
        try { var c = JSON.parse(sessionStorage.getItem(k) || "null"); if (c) veDonVi(c); } catch (e) { }
        if (!w.jQuery) return;
        jQuery.post("/TaiKhoan/GetDonViCuaToi").done(function (r) { if (r && r.IsSuccess && r.Data) { try { sessionStorage.setItem(k, JSON.stringify(r.Data)); } catch (e) { } veDonVi(r.Data); } });
        nut.addEventListener("click", function (e) {
            e.stopPropagation();
            if (dvBay && !dvBay.hidden) { dongDv(); return; }
            if (!dvBay) { dvBay = el("div", "sbm-bay sbh-dv-bay"); dvBay.setAttribute("role", "menu"); d.body.appendChild(dvBay); }
            var ds = dvDs || [];
            dvBay.innerHTML = "<div class='sbm-bay__dau'>Đơn vị làm việc</div>" + (ds.length ? ds.map(function (x) {
                return "<button type='button' role='menuitem' class='sbh-dv-muc sb-donvi-item" + (x.IsDangChon ? " is-active" : "") + "' data-donvi='" + esc(x.DonViId) + "'><span class='sbh-dv__logo'>" + esc(vietTat(x.TenDonVi)) + "</span><span class='sbh-dv-muc__ten'>" + esc(x.TenDonVi) +
                    (x.TenVaiTro ? "<small>" + esc(x.TenVaiTro) + "</small>" : "") + "</span>" + (x.IsDangChon ? "<i class='fas fa-check' aria-hidden='true'></i>" : "") + "</button>";
            }).join("") : "<div class='sbh-dv-trong'>Đang tải…</div>") + (ds.length === 1 ? "<div class='sbh-dv-trong'>Tài khoản chỉ thuộc một đơn vị.</div>" : "");
            var r = nut.getBoundingClientRect();
            dvBay.style.left = Math.max(8, r.left) + "px"; dvBay.style.top = (r.bottom + 6) + "px"; dvBay.style.width = Math.max(260, r.width) + "px";
            dvBay.hidden = false; dvBay.classList.add("hien"); nut.setAttribute("aria-expanded", "true");
            var dau = dvBay.querySelector("button"); if (dau) dau.focus();
        });
        d.addEventListener("click", function (e) { if (dvBay && dvBay.contains(e.target) && !e.target.closest(".sb-donvi-item")) return; dongDv(); });   // nút đơn vị: để jQuery (.sb-donvi-item ở Header) xử lý đổi đơn vị
        d.addEventListener("keydown", function (e) { if (e.key === "Escape") dongDv(); });
    }
    function dongDv() { if (dvBay && !dvBay.hidden) { dvBay.hidden = true; var n = d.getElementById("sbhDonVi"); if (n) n.setAttribute("aria-expanded", "false"); } }

    function thuGon() { return d.body.classList.contains("sidebar-collapse") && w.innerWidth >= 992; }
    var bay = null, henBay = 0;
    function moBay(li, ph, bam) {
        clearTimeout(henBay);
        if (!bay) {
            bay = el("div", "sbm-bay"); bay.setAttribute("role", "menu"); d.body.appendChild(bay);
            bay.addEventListener("mouseenter", function () { clearTimeout(henBay); });
            bay.addEventListener("mouseleave", henDongBay);
            bay.addEventListener("click", function (e) { var a = e.target.closest("a[href]"); if (a) nhoChon(a.getAttribute("href")); });
        }
        var h = "<div class='sbm-bay__dau'>" + esc(ph.ten) + "</div><div class='sbm-bay__ds'>";
        // 14/12/2026 — chủ dự án «menu trái thu hẹp, rê chuột thể hiện menu con không đúng phân quyền»: bảng bay trước dựng từ CAY gốc
        // (bỏ qua lọc của menu mở rộng: quyền data-sb-quyen, nhóm con «hien» 6 mục, nhóm một dòng, Ban Giám đốc…) → nay lấy ĐÚNG các mục
        // menu mở rộng đang hiện (cùng thứ tự); chưa dựng được DOM thì giữ cách cũ.
        var dsMo = li && li.querySelector(".sbm-ds"), coDom = false;
        if (dsMo) dsMo.querySelectorAll("a[href], button.sbm-nc__dau, .sbm-nhan").forEach(function (x) {
            if (x.hidden || x.closest("[hidden]") || x.hasAttribute("data-sbm-an")) return;
            var b = x.querySelector(".sbm-nc__chu b") || x.querySelector("b"), ten = ((b || x).textContent || "").trim(); if (!ten) return;
            coDom = true;
            if (x.tagName !== "A") { h += "<div class='sbm-nhan'>" + esc(ten) + "</div>"; return; }
            h += "<a class='sbm-muc" + (x.classList.contains("dang") ? " dang" : "") + "' href='" + esc(x.getAttribute("href")) + "'>" + esc(ten) + "</a>";
        });
        if (!coDom) ph.muc.forEach(function (m) {
            if (m.nhan) { h += "<div class='sbm-nhan'>" + esc(m.nhan) + "</div>"; return; }
            h += "<a class='sbm-muc" + (HIEN_TAI && HIEN_TAI.muc === m ? " dang" : "") + "' href='" + esc(m.href) + "'>" + esc(m.ten) + "</a>";
        });
        bay.innerHTML = h + "</div>";
        var r = li.getBoundingClientRect(), sb = d.querySelector(".main-sidebar").getBoundingClientRect();
        bay.style.left = Math.round(sb.right + 6) + "px";
        bay.hidden = false; bay.classList.add("hien");
        var top = Math.max(8, Math.min(r.top, w.innerHeight - bay.offsetHeight - 8));
        bay.style.top = Math.round(top) + "px";
        if (bam) { var a = bay.querySelector("a"); if (a) a.focus(); }
    }
    function henDongBay() { clearTimeout(henBay); henBay = setTimeout(dongBay, 220); }
    function dongBay() { if (bay) { bay.classList.remove("hien"); bay.hidden = true; } }

    function datMenu(v) {
        ghi("menu", v);
        apMenu();
        capNhatTk();
    }
    function apMenu() {
        var moi = cheDoMenu() === "moi" && CAY.length > 0 && !!d.getElementById("sbMenuMoi");
        menuMoiBat = moi;
        H.classList.toggle("sb-menu-moi", moi);
        var aside = d.querySelector(".main-sidebar");
        if (aside) aside.classList.toggle("sidebar-no-expand", moi);   // thu gọn: dùng bảng bay thay vì bung cả menu khi rê chuột
        if (!moi) dongBay();
    }

    /* ---------------- HEADER ---------------- */
    function veBreadcrumb() {
        var tr = d.querySelector("nav.main-header .sb-left"); if (!tr) return;
        var cu = d.getElementById("sbkBcLi"); if (cu) cu.remove();
        var ht = HIEN_TAI; if (!ht) { H.classList.remove("sbk-co-bc"); return; }
        // 12/12/2026 tối: Ban Giám đốc không còn Trang chủ → nút nhà mở «Tổng quan»
        var tq = anBgd(), phan = ["<a class='sbk-bc__home' href='" + (tq ? "/?tab=dieuhanh" : "/") + "' title='" + (tq ? "Tổng quan" : "Trang chủ") + "' aria-label='" + (tq ? "Tổng quan" : "Trang chủ") + "'><i class='fas fa-home' aria-hidden='true'></i></a>"];
        if (ht.ph && ht.ph.ma !== "home") {
            var dau = ht.ph.muc && ht.ph.muc.filter(function (m) { return !m.nhan; })[0];
            phan.push(dau ? "<a href='" + esc(dau.href) + "'>" + esc(ht.ph.ten) + "</a>" : "<span>" + esc(ht.ph.ten) + "</span>");
        }
        // 13/12/2026: chức năng thuộc nhóm con mở / thu (hienMuc, vd «Chấm công – Thu nhập») → đường dẫn có tên nhóm con: Quản lý nhân sự / Chấm công – Thu nhập / Tiền công
        if (ht.muc && ht.muc.ncCua && ht.ph && ht.ph.muc) ht.ph.muc.some(function (m) { if (m.ma === ht.muc.ncCua && m.nc && m.nc.hien) { phan.push("<span>" + esc(m.nc.ten) + "</span>"); return true; } return false; });
        var cuoi = ht.muc ? ht.muc.ten : (ht.ph.ma === "home" ? ht.ph.ten : ((d.querySelector("nav.main-header .sb-title") || {}).textContent || "").trim());
        // 11/12 khuya: trang riêng của thành phần (NHOM_CON phần tử 5, vd /Luong/ChamCongThuNhap) không có dòng menu máy chủ → lấy tên thành phần
        if (!ht.muc && ht.ph && ht.ph.muc) ht.ph.muc.some(function (m) { if (m.nc && m.nc.trang && khoaUrl(m.nc.trang) === khoaUrl(location.href)) { cuoi = m.nc.ten; return true; } return false; });
        var them = d.querySelector("#idpagebodywrapper [data-breadcrumb]");
        var themTen = them ? (them.getAttribute("data-breadcrumb") || "").trim() : "";
        if (cuoi) phan.push(themTen ? "<a href='" + esc((ht.muc || {}).href || location.pathname) + "'>" + esc(cuoi) + "</a>" : "<span class='sbk-bc__cuoi' aria-current='page'>" + esc(cuoi) + "</span>");
        if (themTen) phan.push("<span class='sbk-bc__cuoi' aria-current='page'>" + esc(themTen) + "</span>");
        var li = el("li", "nav-item sbk-bc-li"); li.id = "sbkBcLi";
        li.innerHTML = "<nav class='sbk-bc' aria-label='Đường dẫn'>" + phan.join("<i class='fas fa-chevron-right sbk-bc__ngan' aria-hidden='true'></i>") + "</nav>";
        var brand = tr.querySelector(".sb-brand");
        if (brand && brand.nextSibling) tr.insertBefore(li, brand.nextSibling); else tr.appendChild(li);
        H.classList.add("sbk-co-bc");
    }

    function nutHeader() {
        // 06/12 GĐ1b: các nút đã dựng sẵn trong Header/Default.cshtml (không nháy); chỉ tự tạo khi view cũ chưa có (dự phòng)
        var phai = d.querySelector("nav.main-header .sb-right"); if (!phai || phai.getAttribute("data-sbk-gan")) return;
        phai.setAttribute("data-sbk-gan", "1");
        var phim = (MAC ? "⌘" : "Ctrl");
        function lay(id, liId, cls, html, truoc) {
            var b = d.getElementById(id); if (b) return b;
            var li = el("li", "nav-item " + cls); li.id = liId; li.innerHTML = html;
            phai.insertBefore(li, truoc || null); return li.querySelector("button");
        }
        var user = phai.querySelector(".sb-user-dropdown"), lamThay = phai.querySelector(".sb-lamthay-chip");
        // 1) Bảng lệnh
        var bLenh = lay("sbkLenhNut", "sbkLenhLi", "sbk-lenh-li", "<button type='button' class='sbk-lenh' id='sbkLenhNut' aria-label='Mở bảng lệnh'><i class='fas fa-search' aria-hidden='true'></i><span class='sbk-lenh__chu'>Tìm dự án, công việc, người, tài liệu…</span><kbd class='sbk-lenh__phim'>" + phim + " K</kbd></button>", phai.firstChild);
        bLenh.title = "Tìm chức năng, bản ghi hoặc gõ lệnh (" + phim + "+K)";
        var kb = bLenh.querySelector(".sbk-lenh__phim"); if (kb) kb.textContent = phim + " K";
        bLenh.addEventListener("click", function () { moLenh(""); });
        // 2) + Thêm nhanh
        var bThem = lay("sbkThemNut", "sbkThemLi", "sbk-them-li", "<button type='button' class='sbk-them' id='sbkThemNut' aria-haspopup='menu' aria-expanded='false' title='Thêm nhanh'><i class='fas fa-plus' aria-hidden='true'></i><span class='sbk-them__chu'>Thêm</span><i class='fas fa-chevron-down sbk-them__mui' aria-hidden='true'></i></button>", user);
        bThem.addEventListener("click", function (e) { e.stopPropagation(); moHop("them", this); });
        // 2b) Trợ lý AI (Copilot) — khung trượt phải (sb-ai.js)
        var bAi = lay("sbkAiNut", "sbkAiLi", "sbk-ai-li", "<button type='button' class='sbk-ai' id='sbkAiNut' aria-label='Mở Trợ lý AI'><i class='fas fa-magic' aria-hidden='true'></i><span class='sbk-ai__chu'>Trợ lý</span></button>", user);
        if (w.SBAi) { bAi.title = "Trợ lý AI — hỏi bằng ngôn ngữ tự nhiên (" + phim + "+J)"; bAi.addEventListener("click", function (e) { e.stopPropagation(); moTroLy(); }); }
        else { var liAi = bAi.closest("li"); if (liAi) liAi.hidden = true; }
        // 13/12/2026 chủ dự án «di dời nút trợ lý nằm ở footer»: chuyển nút Trợ lý từ header xuống chân trang (nhóm tiện ích giữa, trước nút Trang chủ);
        // giữ nguyên nút + sự kiện (Ctrl+J vẫn mở). Trang không có chân trang (nhúng) thì để nguyên trên header.
        (function () {
            var chan = d.querySelector("footer.main-footer .section-footer-center"); if (!chan || !w.SBAi || bAi.closest("footer")) return;
            var liH = bAi.closest("li"), moc = chan.querySelector(".sbf-sep2");
            bAi.className = "sbf-btn sbf-troly";
            chan.insertBefore(bAi, moc ? moc.nextSibling : chan.firstChild);
            if (liH) liH.hidden = true;
        })();
        // 3) Chuông gom nhóm
        var bChuong = lay("sbkChuongNut", "sbkChuongLi", "sbk-chuong-li", "<button type='button' class='sbk-chuong' id='sbkChuongNut' aria-haspopup='dialog' aria-expanded='false' title='Thông báo'><i class='fas fa-bell' aria-hidden='true'></i><span class='sbk-chuong__so' hidden>0</span></button>", lamThay || user);
        bChuong.addEventListener("click", function (e) { e.stopPropagation(); moHop("chuong", this); });
        demChuong(); setInterval(demChuong, 4000);
        // 10/12/2026 (chủ dự án «cho icon trên header để mở KPI của cá nhân và mọi người»): 🏅 KPI ngay trước chuông → hộp: điểm của tôi + KPI của tôi + điểm tích luỹ mọi người
        var bKpi = lay("sbkKpiNut", "sbkKpiLi", "sbk-chuong-li sbk-kpi-li", "<button type='button' class='sbk-chuong sbk-kpi' id='sbkKpiNut' aria-haspopup='menu' aria-expanded='false' title='KPI — của tôi và mọi người' aria-label='KPI của tôi và mọi người'><i class='fas fa-medal' aria-hidden='true'></i><span class='sbk-kpi__so' hidden></span></button>", bChuong.closest("li"));
        bKpi.addEventListener("click", function (e) { e.stopPropagation(); moHop("kpi", this); });
        // 4) Menu tài khoản (nhóm Giao diện) + ẩn nút đã chuyển vào menu tài khoản / «+ Thêm»
        menuTaiKhoan();
        // 06/12/2026: biểu tượng 📂 Hồ sơ dùng chung GIỮ trên header (chủ dự án hỏi «sao mất icon») — vẫn có thêm mục trong menu tài khoản
        [d.getElementById("sbHdrDiemLi"), (phai.querySelector(".sb-add-task") || {}).parentElement].forEach(function (x) { if (x && x.classList) x.classList.add("sbk-an"); });
    }

    /* ----- Hộp thả (Thêm nhanh / Chuông) ----- */
    var hop = null, hopLoai = "", hopNut = null;
    function dongHop() { if (hop) { hop.hidden = true; } if (hopNut) hopNut.setAttribute("aria-expanded", "false"); hopLoai = ""; hopNut = null; }
    function moHop(loai, nut) {
        if (hopLoai === loai) { dongHop(); return; }
        dongHop();
        if (!hop) {
            hop = el("div", "sbk-hop"); hop.hidden = true; d.body.appendChild(hop);
            d.addEventListener("click", function (e) { if (hop && !hop.hidden && !hop.contains(e.target)) dongHop(); });
            d.addEventListener("keydown", function (e) { if (e.key === "Escape" && hop && !hop.hidden) { var n = hopNut; dongHop(); if (n) n.focus(); } });
            w.addEventListener("resize", dongHop);
        }
        hop.innerHTML = loai === "them" ? noiDungThem() : loai === "kpi" ? noiDungKpi() : noiDungChuong();
        hop.setAttribute("data-loai", loai);
        hop.hidden = false; hopLoai = loai; hopNut = nut; nut.setAttribute("aria-expanded", "true");
        var r = nut.getBoundingClientRect(), rong = hop.offsetWidth;
        var trai = Math.min(w.innerWidth - rong - 8, Math.max(8, r.right - rong));
        if (w.innerWidth < 768) trai = 8;
        hop.style.left = trai + "px"; hop.style.top = Math.round(r.bottom + 6) + "px";
        hop.querySelectorAll("[data-lenh]").forEach(function (b) {
            b.addEventListener("click", function (e) { e.preventDefault(); var i = +b.getAttribute("data-lenh"); dongHop(); chayHanhDong(HD[i]); });
        });
        var dau = hop.querySelector("a, button"); if (dau) setTimeout(function () { try { dau.focus({ preventScroll: true }); } catch (e) { } }, 0);
    }
    var HD = [];   // hành động đang hiển thị trong hộp (theo chỉ số)
    function chayHanhDong(h) {
        if (!h) return;
        if (h.chay) { try { h.chay(); } catch (e) { } return; }
        if (h.href) { nhoChon(h.href); location.href = h.href; }
    }

    // nút «Thêm…» chính của màn đang mở (ngữ cảnh) — nút nhìn thấy, ngoài popup, chữ bắt đầu Thêm / Tạo / Lập
    function nutThemTrenMan() {
        var vung = d.getElementById("idpagebodywrapper"); if (!vung) return null;
        var ds = vung.querySelectorAll("button, a.btn, .k-button, [role=button]");
        for (var i = 0; i < ds.length; i++) {
            var b = ds[i]; if (b.closest(".k-window, .modal, .k-grid-content, table, .sbk-hop, #sbAiBar")) continue;
            if (b.disabled || !b.getClientRects().length) continue;
            var t = (b.textContent || "").replace(/\s+/g, " ").trim();
            if (/^\+?\s*(Thêm|Tạo|Lập)\b/i.test(t) && t.length <= 40 && !/cột|bộ lọc|điều kiện/i.test(t)) return { nut: b, ten: t.replace(/^\+\s*/, "") };
        }
        return null;
    }
    function dsThem() {
        var ds = [], ngu = nutThemTrenMan();
        if (ngu) ds.push({ ten: ngu.ten.length <= 6 && HIEN_TAI && HIEN_TAI.muc ? ngu.ten + " — " + HIEN_TAI.muc.ten : ngu.ten, phu: "Trên màn này", icon: "fa-plus-circle", chay: function () { ngu.nut.click(); } });
        var nutCv = d.querySelector("nav.main-header .sb-add-task");
        if (nutCv && typeof w.themCongViecHeader === "function" && !(nutCv.closest("li") || nutCv).classList.contains("d-none")) ds.push({ ten: "Công việc", phu: "Giao / tạo việc mới", tu: ["tao task", "tao viec", "giao viec", "them viec", "new task"], uu: 3, icon: "fa-tasks", chay: function () { w.themCongViecHeader(); } });
        var mau = [
            { k: "quanlychi", ten: "Phiếu chi", uu: 7, icon: "fa-arrow-up", href: "/QuanLyChi" },
            { k: "quanlythu", ten: "Phiếu thu", icon: "fa-arrow-down", href: "/QuanLyThu" },
            { k: "quanlytamung/denghichi", ten: "Tạm ứng", lap: 1, icon: "fa-hand-holding-usd", href: "/QuanLyTamUng/Lap" },
            { k: "quanlytamung/denghichi", ten: "Hoàn ứng", lap: 1, tu: ["thanh toan tam ung", "quyet toan tam ung"], icon: "fa-exchange-alt", href: "/QuanLyThanhToanTamUng/Lap" },
            { k: "quanlytamung/denghichi", ten: "Đề nghị thanh toán", lap: 1, icon: "fa-file-invoice", href: "/QuanLyDeNghiThanhToan/Lap" },
            { k: "quanlychi", ten: "Đề xuất mua hàng", icon: "fa-shopping-cart", href: "/KeToan/DeXuatMuaHang" },
            { k: "nghiphep", ten: "Đơn nghỉ phép", tu: ["xin phep", "xin nghi", "nghi phep", "don nghi"], uu: 5, icon: "fa-umbrella-beach", href: "/NghiPhep" },
            { k: "chamcongtaihientruong", ten: "Chấm công hiện trường", icon: "fa-map-marker-alt", href: "/ChamCongTaiHienTruong" },
            { k: "quanlyvanbanden", ten: "Văn bản đến", icon: "fa-inbox", href: "/QuanLyVanBanDen" },
            { k: "quanlyduan", ten: "Dự án", icon: "fa-folder-plus", href: "/QuanLyDuAn" },
            { k: "thongtinnhansu", ten: "Nhân sự", icon: "fa-user-plus", href: "/ThongTinNhanSu" }
        ];
        // 14/12/2026 Workforce Đợt C: lệnh nhanh chấm công / xin phép cho MỌI nhân viên (tự chấm, tự xin không cần quyền màn quản lý — BE vẫn kiểm)
        ds.push({ ten: "Chấm công vào / ra ngay", phu: "Chấm công tại công ty bằng điện thoại", tu: ["cham cong", "vao ca", "ra ca", "check in", "check out", "checkin"], uu: 1, lenh: 1, icon: "fa-fingerprint", href: "/ChamCongTaiHienTruong/Index" });
        ds.push({ ten: "Bổ sung công / giải trình", phu: "Công của tôi — ngày thiếu chấm công, đi muộn", tu: ["bo sung cong", "giai trinh", "quen cham cong", "cong cua toi"], uu: 4, lenh: 1, icon: "fa-user-clock", href: "/Home/Index?tab=congtoi" });
        ds.push({ ten: "Xin làm tại nhà", phu: "Đơn làm việc từ xa", tu: ["xin phep lam tai nha", "wfh", "lam viec tu xa"], uu: 6, lenh: 1, icon: "fa-laptop-house", href: "/LamViecTaiNha#sbthem" });
        ds.push({ ten: "Ghi giờ việc", phu: "Việc của tôi — ghi giờ một chạm", tu: ["ghi gio", "cham gio", "log work"], uu: 2, lenh: 1, icon: "fa-stopwatch", chay: function () {
            if (w.SBConLai && d.querySelector(".sbcl-dai")) { var n = d.querySelector(".sbcl-dai"); n.scrollIntoView({ behavior: "smooth", block: "center" }); return; }
            location.href = "/XuLyCongViec";
        } });
        var cur = khoaUrl(location.href);
        mau.forEach(function (m) {
            if (!DUOC[m.k]) return;
            if (m.lap) { ds.push({ ten: m.ten, phu: "Lập đề nghị chi", tu: m.tu, icon: m.icon, href: m.href }); return; }   // 16/12/2026: mở thẳng trang lập
            var h = DUOC[m.k].href && m.href.toLowerCase().indexOf("/" + m.k) === 0 ? DUOC[m.k].href : m.href;
            if (khoaUrl(h) === cur && ngu) return;   // đang ở màn này: đã có «Trên màn này»
            ds.push({ ten: m.ten, phu: "Mở màn và bấm Thêm", tu: m.tu, uu: m.uu, icon: m.icon, href: h + "#sbthem" });
        });
        return ds;
    }
    function noiDungThem() {
        HD = dsThem();
        if (!HD.length) return "<div class='sbk-hop__trong'>Không có tác vụ thêm nhanh theo quyền của bạn.</div>";
        return "<div class='sbk-hop__dau'>Thêm nhanh</div>" + HD.map(function (h, i) {
            return "<a href='#' class='sbk-hop__muc' data-lenh='" + i + "'><i class='fas " + esc(h.icon) + "' aria-hidden='true'></i><span><b>" + esc(h.ten) + "</b><small>" + esc(h.phu || "") + "</small></span></a>";
        }).join("");
    }
    // Đến màn bằng «#sbthem» → bấm nút Thêm chính của màn (một lần)
    function thuBamThem() {
        if (location.hash !== "#sbthem") return;
        try { history.replaceState(null, "", location.pathname + location.search); } catch (e) { }
        var lan = 0;
        (function thu() { var n = nutThemTrenMan(); if (n) { n.nut.click(); return; } if (++lan < 12) setTimeout(thu, 400); })();
    }

    /* ----- Chuông gom nhóm: đọc số từ các bộ đếm sẵn có (không đổi BE) ----- */
    function so(sel) { var e = d.querySelector(sel); if (!e) return null; var t = (e.textContent || "").replace(/[^\d]/g, ""); return t === "" ? null : +t; }
    function coHien(sel) { var e = d.querySelector(sel); if (!e) return false; var li = e.closest("li"); return !(li && li.classList.contains("d-none")); }
    function nguonChuong() {
        var ds = [];
        var duyet = so("#sbApprovalCounter"), xem = so("#sbWatchCounter"), giao = so("#sbAssignedCounter"), qua = so("#sbOverdueCounter"), chat = so("[data-sb-chatso]");
        var gio = (d.querySelector("#sbHoursCounter") || {}).textContent || "";
        var sn = ((d.getElementById("sinhNhatContent") || {}).textContent || "").replace(/\s+/g, " ").trim();
        if (d.getElementById("sbWatchTrigger")) ds.push({ nhom: "Chi phí", ten: "Thu chi cần theo dõi", so: xem, icon: "fa-hand-holding-usd", tone: "warning", chay: function () { bam("#sbWatchTrigger"); } });
        if (coHien("#sbApprovalTrigger")) ds.push({ nhom: "Duyệt công & lương", ten: "Chờ tôi duyệt / xác nhận", so: duyet, icon: "fa-user-check", tone: "danger", chay: function () { bam("#sbApprovalTrigger"); } });
        if (coHien("#sbAssignedTrigger")) ds.push({ nhom: "Việc", ten: "Việc giao cho tôi", so: giao, icon: "fa-inbox", tone: "primary", href: (d.getElementById("sbAssignedTrigger") || {}).getAttribute ? d.getElementById("sbAssignedTrigger").getAttribute("href") : null });
        if (coHien("#sbOverdueTrigger")) ds.push({ nhom: "Việc", ten: "Dự án quá hạn liên quan", so: qua, icon: "fa-calendar-times", tone: "danger", href: d.getElementById("sbOverdueTrigger").getAttribute("href") });
        if (d.getElementById("sbHoursTrigger")) ds.push({ nhom: "Việc", ten: "Nhắc việc & giờ công tháng", chu: gio.trim(), icon: "fa-business-time", tone: "primary", chay: function () { bam("#sbHoursTrigger"); } });
        if (d.querySelector("[data-sb-chat]")) ds.push({ nhom: "Hệ thống", ten: "Nhắn tin nội bộ", so: chat, icon: "fa-comments", tone: "primary", chay: function () { bam("[data-sb-chat]"); } });
        if (sn) ds.push({ nhom: "Hệ thống", ten: sn.length > 70 ? sn.slice(0, 68) + "…" : sn, icon: "fa-birthday-cake", tone: "warning", chay: function () { var x = d.querySelector("#sinhNhatContent a, #sinhNhatContent button, #sinhNhatContent [onclick]"); if (x) x.click(); } });
        if (w.SBCapNhat && w.SBCapNhat.nguonChuong) { try { w.SBCapNhat.nguonChuong(ds); } catch (e) { } }   // 06/12: «Có gì mới» (sb-capnhat.js)
        if (w.SBTbNhanh && w.SBTbNhanh.nguonChuong) { try { w.SBTbNhanh.nguonChuong(ds); } catch (e) { } }   // 06/12: thông báo nhanh (sb-tbnhanh.js)
        if (w.SBXinQuyen && w.SBXinQuyen.nguonChuong) { try { w.SBXinQuyen.nguonChuong(ds); } catch (e) { } }   // 07/12: xin cấp quyền / admin duyệt (sb-xinquyen.js)
        if (w.SBDanhGia && w.SBDanhGia.nguonChuong) { try { w.SBDanhGia.nguonChuong(ds); } catch (e) { } }   // 12/12: đánh giá / góp ý chức năng (sb-danhgia-cn.js)
        return ds;
    }
    function bam(sel) { var e = d.querySelector(sel); if (e) setTimeout(function () { e.click(); }, 30); }
    function demChuong() {
        var n = 0; nguonChuong().forEach(function (x) { if (x.tone === "danger" || x.tone === "warning" || x.ten === "Nhắn tin nội bộ") n += x.so || 0; });
        var b = d.querySelector("#sbkChuongNut .sbk-chuong__so"); if (!b) return;
        b.hidden = !n; b.textContent = n > 99 ? "99+" : n;
        d.getElementById("sbkChuongNut").title = n ? n + " thông báo cần xử lý" : "Thông báo";
    }
    /* 14/12 Workforce Đợt H: «Ghi nhận & thành tích» — nạp sb-ghinhan.js khi cần (hộp 🏅 KPI, chuông ?ghinhan=1) */
    function moGhiNhan(tab) {
        if (w.SBGhiNhan) { w.SBGhiNhan.mo(tab); return; }
        var s = d.createElement("script"); s.src = "/js/sb-ghinhan.js?v=1515ui"; s.onload = function () { if (w.SBGhiNhan) w.SBGhiNhan.mo(tab); }; d.head.appendChild(s);
    }
    try { if (/[?&]ghinhan=1\b/.test(location.search)) setTimeout(function () { moGhiNhan("toi"); }, 300); } catch (e) { }
    function noiDungKpi() {
        var so = d.querySelector("#sbHdrDiem .sb-hdr-diem__so"), phu = d.querySelector("#sbHdrDiem .sb-hdr-diem__phu");
        var diem = so && so.textContent.trim() && so.textContent.trim() !== "—" ? so.textContent.trim() : "";
        HD = [{ href: "/ThongTinNhanSu/DiemDanhGia?tab=toi" }, { href: "/ThongTinNhanSu/DiemDanhGia?tab=thuong" }, { href: "/ThongTinNhanSu/DiemDanhGia?tab=bang" }, { href: "/Home/HuongDan?ma=kpi-diem-tichluy-cho-moi-nguoi" }, { chay: function () { moGhiNhan("toi"); } }, { href: "/ThongTinNhanSu/DiemDanhGia?tab=vd" }, { href: "/ThongTinNhanSu/DiemDanhGia?tab=tg" }];   // 15/12: + Bảng vinh danh   // 14/12 Workforce Đợt H: ghi nhận & thành tích (sb-ghinhan.js)   // 11/12: + bài đọc nhanh KPI & điểm tích luỹ
        return "<div class='sbk-hop__dau'>KPI" + (diem ? " · điểm tích luỹ của tôi <b>" + esc(diem) + "</b>" + (phu && phu.textContent.trim() ? " <small>" + esc(phu.textContent.trim()) + "</small>" : "") : "") + "</div>" +
            "<a href='/ThongTinNhanSu/DiemDanhGia?tab=tg' class='sbk-hop__muc' data-lenh='6'><i class='fas fa-chart-line' aria-hidden='true'></i><span><b>Hiệu suất của tôi và nhân viên</b><small class='d-block'>Đánh giá nhanh, xu hướng, khen hoặc nhắc, dự báo</small></span></a>" +   // 15/12: sb-hieusuat.js
            "<a href='/ThongTinNhanSu/DiemDanhGia?tab=toi' class='sbk-hop__muc' data-lenh='0'><i class='fas fa-user-check' aria-hidden='true'></i><span><b>KPI của tôi</b><small class='d-block'>Điểm tháng, cộng / trừ, tích luỹ, khiếu nại</small></span></a>" +
            "<a href='/ThongTinNhanSu/DiemDanhGia?tab=thuong' class='sbk-hop__muc' data-lenh='1'><i class='fas fa-trophy' aria-hidden='true'></i><span><b>Điểm tích luỹ mọi người</b><small class='d-block'>Bảng xếp hạng công khai từ đầu năm đến nay</small></span></a>" +
            "<a href='/ThongTinNhanSu/DiemDanhGia?tab=bang' class='sbk-hop__muc' data-lenh='2'><i class='fas fa-table' aria-hidden='true'></i><span><b>Bảng điểm tháng</b><small class='d-block'>Theo phạm vi được xem</small></span></a>" +
            "<a href='/Home/HuongDan?ma=kpi-diem-tichluy-cho-moi-nguoi' class='sbk-hop__muc' data-lenh='3'><i class='fas fa-book-open' aria-hidden='true'></i><span><b>Đọc nhanh: KPI và điểm tích luỹ</b><small class='d-block'>Cộng / trừ điểm thế nào, ví dụ bằng con số, hỏi đáp</small></span></a>" +
            "<a href='#' class='sbk-hop__muc' data-lenh='4'><i class='fas fa-award' aria-hidden='true'></i><span><b>Ghi nhận &amp; thành tích</b><small class='d-block'>Cảm ơn đồng nghiệp, chuỗi xong việc đúng hạn, hạng trong phòng</small></span></a>" +
            "<a href='/ThongTinNhanSu/DiemDanhGia?tab=vd' class='sbk-hop__muc' data-lenh='5'><i class='fas fa-award' aria-hidden='true'></i><span><b>Bảng vinh danh</b><small class='d-block'>Xuất sắc tháng, thành tích, thả cảm xúc và chúc mừng</small></span></a>";
    }
    function noiDungChuong() {
        HD = nguonChuong();
        var thuTu = ["Chi phí", "Duyệt công & lương", "Việc", "Hệ thống"], h = "<div class='sbk-hop__dau'>Thông báo</div>";
        thuTu.forEach(function (nh) {
            var ds = HD.map(function (x, i) { return { x: x, i: i }; }).filter(function (o) { return o.x.nhom === nh; });
            if (!ds.length) return;
            h += "<div class='sbk-hop__nhom'>" + esc(nh) + "</div>";
            ds.forEach(function (o) {
                var x = o.x, sl = x.so != null ? "<em class='sbk-dem sbk-dem--" + x.tone + (x.so ? "" : " is-0") + "'>" + x.so + "</em>" : (x.chu ? "<em class='sbk-dem sbk-dem--nhat'>" + esc(x.chu) + "</em>" : "");
                h += "<a href='#' class='sbk-hop__muc' data-lenh='" + o.i + "'><i class='fas " + esc(x.icon) + "' aria-hidden='true'></i><span><b>" + esc(x.ten) + "</b></span>" + sl + "</a>";
            });
        });
        if (!HD.length) h += "<div class='sbk-hop__trong'>Không có thông báo.</div>";
        return h;
    }

    /* ----- Menu tài khoản: Giao diện (mật độ, menu) + mục chuyển từ header ----- */
    function menuTaiKhoan() {
        var mn = d.querySelector("nav.main-header .sb-user-menu"); if (!mn || mn.getAttribute("data-sbk-gan")) return;
        mn.setAttribute("data-sbk-gan", "1");
        var sanCo = mn.querySelector(".sbk-tk");   // 06/12 GĐ1b: dựng sẵn trong Header/Default.cshtml
        var khoi = sanCo || el("div", "sbk-tk");
        var diem = d.getElementById("sbHdrDiem");
        if (!sanCo) khoi.innerHTML =
            "<div class='sbk-tk__hang'><span class='sbk-tk__nhan'><i class='fas fa-compress-alt' aria-hidden='true'></i>Mật độ</span>" +
            "<span class='sbk-gat' role='radiogroup' aria-label='Mật độ hiển thị'><button type='button' data-md='gon' role='radio'>Gọn</button><button type='button' data-md='thoang' role='radio'>Thoáng</button></span></div>" +
            "<div class='sbk-tk__hang'><span class='sbk-tk__nhan'><i class='fas fa-bars' aria-hidden='true'></i>Menu</span>" +
            "<span class='sbk-gat' role='radiogroup' aria-label='Kiểu menu trái'><button type='button' data-mn='moi' role='radio'>Mới</button><button type='button' data-mn='cu' role='radio'>Cũ</button></span></div>" +
            "<div class='sbk-tk__hang'><span class='sbk-tk__nhan'><i class='fas fa-adjust' aria-hidden='true'></i>Giao diện</span>" +
            "<span class='sbk-gat' role='radiogroup' aria-label='Giao diện sáng tối'><button type='button' data-gd='sang' role='radio'>Sáng</button><button type='button' data-gd='toi' role='radio'>Tối</button></span></div>" +
            "<div class='sbk-tk__hang'><span class='sbk-tk__nhan'><i class='fas fa-door-open' aria-hidden='true'></i>Trang đầu</span>" +
            "<select class='sbk-tk__chon' data-td aria-label='Trang mở đầu sau khi đăng nhập' data-no-vi>" + Object.keys(TRANG_DAU).map(function (k) { return "<option value='" + k + "'>" + esc(TRANG_DAU[k]) + "</option>"; }).join("") + "</select></div>" +
            "<a class='dropdown-item sb-dropdown-item' href='/HoSoDuAn/HoSoChung?tab=tep'><i class='fad fa-folder-open mr-2'></i> Hồ sơ dùng chung</a>" +
            (diem ? "<a class='dropdown-item sb-dropdown-item' href='/?tab=diem'><i class='fad fa-medal mr-2'></i> Điểm tích luỹ <b class='sbk-tk__diem'></b></a>" : "") +
            "<a class='dropdown-item sb-dropdown-item' href='javascript:void(0)' data-sbk-tat><i class='fad fa-history mr-2'></i> Về giao diện cũ (tắt khung mới)</a>" +
            "<div class='dropdown-divider my-0'></div>";
        khoi.querySelector("[data-sbk-tat]").addEventListener("click", function (e) { e.preventDefault(); w.SBKhung.tat(); });
        khoi.addEventListener("click", function (e) {
            if (e.target.closest("select")) { e.stopPropagation(); return; }
            var b = e.target.closest("button[data-md], button[data-mn], button[data-gd], button[data-cc]"); if (!b) return;
            e.preventDefault(); e.stopPropagation();
            if (b.hasAttribute("data-md")) datMatDo(b.getAttribute("data-md"));
            else if (b.hasAttribute("data-cc")) datCoChu(b.getAttribute("data-cc"));
            else if (b.hasAttribute("data-gd")) datGiaoDien(b.getAttribute("data-gd"));
            else datMenu(b.getAttribute("data-mn"));
        });
        var chonTd = khoi.querySelector("select[data-td]");
        chonTd.value = trangDau();
        chonTd.addEventListener("change", function () { ghi("trangdau", chonTd.value); });
        var chonPc = khoi.querySelector("select[data-pc]");
        if (chonPc) { chonPc.value = phongChu(); chonPc.addEventListener("change", function () { datPhongChu(chonPc.value); }); }
        if (!sanCo) { var dau = mn.querySelector(".dropdown-divider"); if (dau && dau.nextSibling) mn.insertBefore(khoi, dau.nextSibling); else mn.appendChild(khoi); }
        // menu tài khoản không tự đóng khi bấm nút gạt / chọn màu trong nhóm Giao diện
        mn.addEventListener("click", function (e) { if (e.target.closest(".sbk-tk__hang, .sbk-mau")) e.stopPropagation(); });
        capNhatTk();
        // 12/12/2026: chọn bộ màu tối / sáng bằng chấm màu (_Layout applyTheme) cũng bật / tắt data-sb-giaodien → vẽ lại nút Nền Sáng/Tối (trước chỉ vẽ khi bấm nút)
        try { new MutationObserver(function () { capNhatTk(); }).observe(H, { attributes: true, attributeFilter: ["data-sb-giaodien"] }); } catch (e) { }
        setInterval(function () { var s = d.querySelector("#sbHdrDiem .sb-hdr-diem__so"), t = mn.querySelector(".sbk-tk__diem"); if (s && t) t.textContent = s.textContent; }, 3000);
    }
    function capNhatTk() {
        d.querySelectorAll(".sbk-tk button[data-md]").forEach(function (b) { var on = b.getAttribute("data-md") === matDo(); b.classList.toggle("on", on); b.setAttribute("aria-checked", on); });
        d.querySelectorAll(".sbk-tk button[data-cc]").forEach(function (b) { var on = b.getAttribute("data-cc") === coChu(); b.classList.toggle("on", on); b.setAttribute("aria-checked", on); });
        d.querySelectorAll(".sbk-tk button[data-gd]").forEach(function (b) { var on = b.getAttribute("data-gd") === giaoDien(); b.classList.toggle("on", on); b.setAttribute("aria-checked", on); });
        d.querySelectorAll(".sbk-tk button[data-mn]").forEach(function (b) { var on = b.getAttribute("data-mn") === (menuMoiBat ? "moi" : "cu"); b.classList.toggle("on", on); b.setAttribute("aria-checked", on); b.disabled = b.getAttribute("data-mn") === "moi" && !CAY.length; });
    }

    /* ---------------- BẢNG LỆNH (Ctrl/⌘+K) ---------------- */
    var lenh = null, lenhIn = null, lenhDs = null, lenhChon = 0, lenhKq = [], lenhNhom = "tat";
    var NHOM = [["tat", "Tất cả"], ["chucnang", "Chức năng"], ["lenh", "Lệnh"], ["ai", "Hỏi AI"]];
    function dsLenh() {
        var ds = [];
        dsThem().forEach(function (h) { ds.push({ loai: "lenh", ten: (h.lenh ? "" : "Thêm: ") + h.ten, phu: h.phu, tu: h.tu, uu: h.uu, icon: h.icon, chay: h.chay, href: h.href }); });
        // 15/12/2026: lệnh tới thẳng màn — chỉ hiện khi menu của người dùng có màn đó (DUOC = quyền Xem); «Chính sách thưởng» (uu 10) máy chủ xét quyền riêng → chỉ gợi ý cho người có Dashboard tài chính
        [["dashboardtaichinh", "Quỹ thưởng dự án — chi thưởng, phân bổ", "/DashBoardTaiChinh#tai-chinh-du-an", "fa-award", ["quy thuong", "chi thuong"], 8],
         ["thongtinnhansu/diemdanhgia", "Chính sách thưởng & tổng hợp thưởng", "/ThongTinNhanSu/DiemDanhGia?tab=cs", "fa-gift", ["quy thuong", "chinh sach thuong", "thuong du an"], 10],
         ["thongtinnhansu/diemdanhgia", "Hiệu suất của tôi và nhân viên", "/ThongTinNhanSu/DiemDanhGia?tab=tg", "fa-chart-line", ["hieu suat", "danh gia nhan vien", "xu huong", "khen", "nhac nhan vien", "du bao"], 7]
        ].forEach(function (m) { if (DUOC[m[0]] && (m[0] !== "thongtinnhansu/diemdanhgia" || m[5] !== 10 || DUOC.dashboardtaichinh)) ds.push({ loai: "lenh", ten: m[1], phu: "Đi tới màn", icon: m[3], href: m[2], tu: m[4], uu: m[5] }); });
        ds.push({ loai: "lenh", ten: "Mật độ: " + (matDo() === "gon" ? "chuyển sang Thoáng" : "chuyển sang Gọn"), icon: "fa-compress-alt", chay: function () { datMatDo(matDo() === "gon" ? "thoang" : "gon"); } });
        if (CAY.length) ds.push({ loai: "lenh", ten: menuMoiBat ? "Dùng menu cũ" : "Dùng menu mới", icon: "fa-bars", chay: function () { datMenu(menuMoiBat ? "cu" : "moi"); } });
        ds.push({ loai: "lenh", ten: "Giao diện: " + (giaoDien() === "toi" ? "chuyển sang Sáng" : "chuyển sang Tối"), icon: "fa-adjust", chay: function () { datGiaoDien(giaoDien() === "toi" ? "sang" : "toi"); } });
        if (w.SBAi) ds.push({ loai: "lenh", ten: "Mở Trợ lý AI (bên phải)", phu: (MAC ? "⌘" : "Ctrl") + "+J", icon: "fa-magic", chay: moTroLy });
        ds.push({ loai: "lenh", ten: "Lọc menu trái", icon: "fa-filter", chay: function () { var i = d.getElementById("sbmLoc"); if (i) { if (thuGon()) { var b = d.querySelector("nav.main-header [data-widget=pushmenu]"); if (b) b.click(); } setTimeout(function () { i.focus(); }, 250); } } });
        ds.push({ loai: "lenh", ten: "Thu gọn / mở rộng menu trái", icon: "fa-outdent", chay: function () { var b = d.querySelector("nav.main-header [data-widget=pushmenu]"); if (b) b.click(); } });
        ds.push({ loai: "lenh", ten: "Thông báo", icon: "fa-bell", chay: function () { var b = d.getElementById("sbkChuongNut"); if (b) moHop("chuong", b); } });
        ds.push({ loai: "lenh", ten: "Hướng dẫn sử dụng", icon: "fa-question-circle", href: "/Home/HuongDan" });
        if (w.SBTbNhanh && w.SBTbNhanh.lenh) { try { w.SBTbNhanh.lenh(ds); } catch (e) { } }   // 06/12: «Gửi thông báo nhanh», «Thông báo nhanh của tôi»
        if (w.SBXinQuyen && w.SBXinQuyen.lenh) { try { w.SBXinQuyen.lenh(ds); } catch (e) { } }   // 07/12: «Xin cấp quyền» / «Yêu cầu cấp quyền»
        if (w.SBDanhGia && w.SBDanhGia.lenh) { try { w.SBDanhGia.lenh(ds); } catch (e) { } }   // 12/12: «Đánh giá / Góp ý màn này», «Góp ý của tôi», «Quản lý góp ý»
        return ds;
    }
    function diemKhop(q, ten, phu) {
        if (!q) return 1;
        var t = chuan(ten), p = chuan(phu || ""), tt = t + " " + p;
        if (t.indexOf(q) === 0) return 100;
        if (t.indexOf(" " + q) >= 0) return 80;
        if (t.indexOf(q) >= 0) return 60;
        var tu = q.split(" "); if (tu.every(function (x) { return tt.indexOf(x) >= 0; })) return 40;
        var vt = t.split(/[\s\-–&/,()]+/).filter(Boolean).map(function (x) { return x[0]; }).join("");
        if (q.replace(/\s/g, "").length >= 2 && vt.indexOf(q.replace(/\s/g, "")) === 0) return 50;
        return 0;
    }
    function diemLenh(q, m) {   // 15/12: tên / từ đồng nghĩa — «> tao task», «> giao viec», «> xin phep»…
        var s = diemKhop(q, m.ten, m.phu); if (!q) return s;
        (m.tu || []).forEach(function (t) { s = Math.max(s, t === q ? 110 : t.indexOf(q) === 0 || q.indexOf(t + " ") === 0 ? 95 : 0); });
        return s;
    }
    function ganDay() { try { return JSON.parse(doc("lenhGanDay", "[]")) || []; } catch (e) { return []; } }
    function luuGanDay(m) {
        if (!m.href) return; var ds = ganDay().filter(function (x) { return x.href !== m.href; });
        ds.unshift({ ten: m.ten, href: m.href, icon: m.icon, ph: m.ph || m.phu || "" }); ghi("lenhGanDay", JSON.stringify(ds.slice(0, 5)));
    }
    /* ---- TÌM BẢN GHI trong bảng lệnh (06/12/2026) — Dự án / Nhân sự / Phiếu chi qua endpoint FE SẴN CÓ (cùng nguồn với màn danh sách).
       Chỉ nhóm có link màn trong menu cũ #smartbee-left-tree (DUOC = quyền xem) mới gọi. Gõ ≥2 ký tự → chờ 250ms → gọi song song,
       huỷ yêu cầu cũ; mỗi nhóm ≤5. Lỗi mạng / 401 / hết phiên → im lặng bỏ nhóm. Chức năng hiện ngay, bản ghi nạp sau («Đang tìm…»).
       Enter: mở màn + «#sbxem=<Id>» → sb-khung tự gọi hàm xem chi tiết SẴN CÓ của màn (popup Xem); đang ở đúng màn thì gọi luôn.
       15/12/2026 TÌM KIẾM TOÀN CỤC: Dự án & Hợp đồng · Công việc · Nhân sự · Tệp lấy bằng MỘT yêu cầu POST /Home/TimToanCuc (BE tính quyền + phạm vi
       từng nhóm theo màn gốc, không dấu, sai chính tả nhẹ vẫn ra); Phiếu chi giữ endpoint cũ. Máy chủ chưa có đường tìm mới → tự quay về
       cách cũ cho Dự án / Nhân sự (goi + doc). Trạng thái hôm nay của người: bảng công khai «Ai có mặt hôm nay» (một nguồn, chỉ trạng thái). */
    function bgTien(v) { var n = Number(v); return isFinite(n) && n ? n.toLocaleString("vi-VN") + " đ" : ""; }
    function bgNgay(v) { var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(v || ""); return m ? m[3] + "/" + m[2] + "/" + m[1] : ""; }
    var BG_NGUON = [
        {   // POST /QuanLyDuAn/DanhSach (GetListQuanLyDuAnRequest: TextSearch khớp mã / tên / giai đoạn / CĐT; TrangThaiId null → tất cả)
            ma: "duan", gop: "DuAn", k: "quanlyduan", nhom: "Dự án & Hợp đồng", icon: "fa-folder-open", ham: "xemThongTinNew",
            goi: function (q) { return { url: "/QuanLyDuAn/DanhSach", data: { TextSearch: q, trang: 1, so: 5 } }; },
            doc: function (r) { return r && r.IsSuccess ? r.Data : null; },
            muc: function (x) { return { ten: [x.MaDuAn, x.TenDuAn].filter(Boolean).join(" — ") || "(dự án)", phu: [
                x.SoHopDong ? "HĐ " + x.SoHopDong : "", x.TienDo != null ? "Tiến độ " + soVn(x.TienDo) + "%" : "", x.DaDong ? "Đã đóng" : "",
                x.QuyThuong ? "Quỹ thưởng " + bgTien(x.QuyThuong) + (x.QuyTamTinh ? " (tạm tính)" : "") : "", x.ChuDauTu || ""].filter(Boolean).join(" · ") }; },
            href: function (x) { return "/QuanLyDuAn#sbxem=" + x.Id; }
        },
        {   // 15/12: việc trong phạm vi Phân việc (tôi làm / kiểm tra / giao / quản lý / chủ trì dự án) — mở đúng việc bằng ?moViec= sẵn có
            ma: "cv", gop: "CongViec", k: "quanlycongviec", nhom: "Công việc", icon: "fa-tasks", ham: "xemThongTinNew",
            muc: function (x) { return { ten: x.Ten || "(chưa đặt tên)", do: x.QuaHan, phu: [x.Nguoi || "Chưa giao", x.Xong ? "Đã xong" : x.Han ? (x.QuaHan ? "Quá hạn " : "Hạn ") + bgNgay(x.Han) : "Chưa có hạn",
                x.Sao ? "Điểm " + x.Sao + "/5 sao" : "", x.MaDuAn || x.TenDuAn || ""].filter(Boolean).join(" · ") }; },
            href: function (x) { return "/QuanLyCongViec/Index?moViec=" + x.Id; }
        },
        {   // POST /ThongTinNhanSu/GetList (Kendo DataSourceRequest page/pageSize; TextSearch khớp họ tên / mã / CCCD; TrangThaiLamViec null → cả đã nghỉ)
            ma: "ns", gop: "NhanSu", k: "thongtinnhansu", nhom: "Nhân sự", icon: "fa-user", ham: "xemThongTin",
            goi: function (q) { return { url: "/ThongTinNhanSu/GetList", data: { page: 1, pageSize: 5, TextSearch: q } }; },
            doc: function (r) { return r && !r.Errors ? r.Data : null; },
            muc: function (x) { return { ten: [x.MaNhanSu, x.HoTen].filter(Boolean).join(" — ") || "(nhân sự)", phu: [x.ChucVu, x.PhongBan || x.PhongBanHienThi || x.TenPhongBanHT || x.VTVL, x.IsActived === false ? "Đã nghỉ việc" : ""].filter(Boolean).join(" · "), tt: x.IsActived === false ? null : ttHomNay(x) }; },
            href: function (x) { return "/ThongTinNhanSu?" + (x.IsActived === false ? "nghi=1&" : "") + "q=" + encodeURIComponent(x.MaNhanSu || x.HoTen || "") + "#sbxem=" + x.Id; }
        },
        {   // 15/12: tên tệp đính kèm — chỉ tệp của việc / hồ sơ / văn bản người dùng được thấy; mở ngay bằng trình xem tệp chung
            ma: "tep", gop: "Tep", nhom: "Tài liệu / Chứng từ", icon: "fa-paperclip",
            muc: function (x) { return { ten: x.TenFile || "(tệp)", phu: [x.Nguon, x.Noi, bgNgay(x.Ngay)].filter(Boolean).join(" · ") }; },
            mo: function (x) {
                var ds = (bgMoTep || []).map(function (t) { return { Url: t.Url, Ten: t.TenFile, MoRong: t.TenMoRong, DoLon: t.DoLon, Id: t.Id }; }), i = (bgMoTep || []).indexOf(x);
                if (w.sbXemTepDs) w.sbXemTepDs(ds, Math.max(0, i), { nguon: x.Noi || "" });
            }
        },
        {   // POST /QuanLyChi/GetList (page/pageSize; TextSearch khớp SỐ PHIẾU / người tạo — SP gốc không tìm theo nội dung)
            ma: "chi", k: "quanlychi", nhom: "Phiếu chi", icon: "fa-arrow-up", ham: "xemThongTinNew",
            goi: function (q) { return { url: "/QuanLyChi/GetList", data: { page: 1, pageSize: 5, TextSearch: q } }; },
            doc: function (r) { return r && !r.Errors ? r.Data : null; },
            muc: function (x) { return { ten: [x.SoPhieu || "(chưa có số)", x.NoiDungChi || x.MoTaChiTiet || ""].filter(Boolean).join(" — "), phu: [bgTien(x.TongTien), bgNgay(x.NgayChungTu)].filter(Boolean).join(" · ") }; },
            href: function (x) { return "/QuanLyChi#sbxem=" + x.Id; }
        }
    ];
    var bgQ = "", bgHen = null, bgXhr = [], bgKq = {}, bgCho = 0, bgCache = {}, bgMoTep = null, bgKqMo = null, bgCu = false;   // bgCu: máy chủ chưa có /Home/TimToanCuc
    function soVn(v) { return (Math.round(Number(v) * 10) / 10).toLocaleString("vi-VN"); }
    function nguonBg() { return BG_NGUON.filter(function (n) { return n.k ? !!DUOC[n.k] : !bgCu; }); }
    /* Trạng thái hôm nay (Có mặt / Công tác / Làm tại nhà / Nghỉ phép) — bảng công khai mọi nhân viên đều xem được ở «Công của tôi» (ctytd-congkhai), nhớ 2 phút.
       Không có màn «Thông tin nhân sự» vẫn tìm được đồng nghiệp trong bảng này (tên + phòng ban + trạng thái, không hồ sơ). */
    var hnDs = null, hnLuc = 0, hnDang = false;
    function napHomNay() {
        if (hnDang || (hnDs && Date.now() - hnLuc < 120000) || !w.SBChamNhanh || !w.SBChamNhanh.congKhaiHomNay) return;
        hnDang = true;
        w.SBChamNhanh.congKhaiHomNay().then(function (r) { hnDs = (r && r.Ds) || []; hnLuc = Date.now(); }, function () { hnDs = hnDs || []; hnLuc = Date.now(); })
            .always(function () { hnDang = false; if (lenhMo() && bgQ) tinhKq(true); });
    }
    function ttCua(x) {
        var t = x.TrangThai, n = x.Noi;
        return n === "CT" ? ["wfh", "Công tác"] : t === "WFH" || n === "WFH" ? ["wfh", "Làm tại nhà"] : t === "VAO" || t === "DU" ? ["ok", "Có mặt"] :
               t === "NGHI" ? ["nghi", "Nghỉ phép"] : t === "XINNGHI" ? ["nghi", "Xin nghỉ"] : t === "CHUA" ? ["chua", "Chưa ghi nhận"] : null;
    }
    function ttHomNay(x) { var id = String(x.Id).toLowerCase(), o = (hnDs || []).filter(function (y) { return String(y.NsId || "").toLowerCase() === id; })[0]; return o ? ttCua(o) : null; }
    function dongNghiep(q) {
        if (DUOC.thongtinnhansu || !hnDs || !q) return [];
        var tu = chuan(q).split(" ");
        return hnDs.filter(function (x) { var t = chuan(x.HoTen); return tu.every(function (k) { return t.indexOf(k) >= 0; }); }).slice(0, 5).map(function (x) {
            return { loai: "bg", nhom: "Nhân sự", ten: x.HoTen, phu: x.PhongBan || "", tt: ttCua(x), icon: "fa-user", khoa: "dn:" + (x.TkId || x.NsId || x.HoTen), href: "/Home/Index?tab=congtoi" };
        });
    }
    function huyBg(qMoi) {   // đặt bgQ TRƯỚC khi abort → callback của yêu cầu cũ tự bỏ qua
        bgQ = qMoi; clearTimeout(bgHen); bgCho = 0;
        var cu = bgXhr; bgXhr = []; cu.forEach(function (x) { try { x.abort(); } catch (e) { } });
    }
    function henBanGhi(q) {
        if (q === bgQ) return;
        huyBg(q); bgKq = {};
        var ds = nguonBg();
        if (!q || q.length < 2 || !ds.length || !w.jQuery) return;
        if (bgCache[q]) { bgKq = bgCache[q]; return; }
        napHomNay();
        bgCho = 1;
        bgHen = setTimeout(function () {
            var kq = {}, con = 0;
            function xong() { if (q !== bgQ) return; bgCho = --con; bgKq = kq; if (con <= 0) { bgCache[q] = kq; bgXhr = []; } if (lenhMo()) tinhKq(true); }
            function nhan(n, a) { if (Array.isArray(a)) kq[n.ma] = a.slice(0, 5).filter(function (r2) { return r2 && r2.Id; }).map(function (r2) { return { rec: r2 }; }); }
            function goiRieng(n) {
                var g = n.goi(q), x; con++;
                try { x = w.jQuery.ajax({ url: g.url, type: "POST", dataType: "json", data: g.data, global: false, timeout: 15000 }); } catch (e) { xong(); return; }
                bgXhr.push(x); x.done(function (r) { if (q === bgQ) nhan(n, n.doc(r)); }).always(xong);
            }
            function goiCu() { ds.forEach(function (n) { if (n.gop && n.goi) goiRieng(n); }); }
            con++;   // giữ chỗ tới khi mọi yêu cầu đã gửi
            if (bgCu) goiCu();
            else {
                con++;
                var t = w.jQuery.ajax({ url: "/Home/TimToanCuc", type: "POST", dataType: "json", data: { chu: q }, global: false, timeout: 15000 });
                bgXhr.push(t);
                t.done(function (r) {
                    if (q !== bgQ) return;
                    if (!r || !r.IsSuccess || !r.Data) { if (r && /404|not found/i.test(r.Message || "")) bgCu = true; goiCu(); return; }
                    BG_NGUON.forEach(function (n) { if (n.gop) nhan(n, r.Data[n.gop]); });
                    kq.gan = { duan: r.Data.GanDungDuAn, ns: r.Data.GanDungNhanSu };
                }).fail(function (x) { if (q !== bgQ || x.statusText === "abort") return; if (x.status === 404) bgCu = true; goiCu(); }).always(xong);
            }
            ds.forEach(function (n) { if (!n.gop) goiRieng(n); });
            xong();
        }, 120);
    }
    function kqBanGhi() {
        var ds = [];
        BG_NGUON.forEach(function (n) {
            var gan = bgKq.gan && bgKq.gan[n.ma], nhom = n.nhom + (gan ? " — gần giống chữ đã gõ" : "");
            (bgKq[n.ma] || []).forEach(function (m0) {
                var m = n.muc(m0.rec); m.rec = m0.rec;   // tính lúc vẽ: trạng thái hôm nay về sau vẫn cập nhật
                // 07/12: QR dự án / thẻ QR người luôn hiện cạnh kết quả (sb-chamnhanh.js; không quyền / chưa có mã → tự ẩn)
                var CN = window.SBChamNhanh, qr = !CN ? "" : n.ma === "duan" && CN.qrNho ? CN.qrNho(m.rec.Id) : n.ma === "ns" && CN.qrNguoi ? CN.qrNguoi(m.rec.Id) : "";
                if (qr) qr = qr.replace("<button ", "<button data-sbk='" + esc(n.ma + ":" + m.rec.Id) + "' ");   // giữ ô đã vẽ qua mỗi lần vẽ lại danh sách (rê chuột)
                if (n.ma === "cv" && window.RenderTaskBadges) qr = RenderTaskBadges(m.rec, { cho: "dau" }) + RenderTaskBadges(m.rec, { cho: "cuoi" });   // 15/12: ưu tiên + độ khó · điểm
                if (n.ma === "duan" && window.SBDuAnAnh) qr = SBDuAnAnh.html(m.rec.Id, m.rec.MaDuAn, { kieu: "phu", ten: m.rec.TenDuAn }) + qr;   // 13/12: ảnh đại diện dự án (chỉ xem)
                ds.push({ loai: "bg", nhom: nhom, ten: m.ten, phu: m.phu, tt: m.tt, do: m.do, icon: n.icon, qr: qr, khoa: n.ma + ":" + m.rec.Id, chay: function () { moBanGhi(n, m.rec); } });
            });
            if (n.ma === "ns") dongNghiep(bgQ).forEach(function (m) { ds.push(m); });
        });
        return ds;
    }
    function moBanGhi(n, x) {
        if (n.mo) { bgMoTep = (bgKqMo || {})[n.ma] ? bgKqMo[n.ma].map(function (y) { return y.rec; }) : [x]; n.mo(x); return; }
        var href = n.href(x), mg = n.muc(x);
        luuGanDay({ ten: mg.ten, href: href, icon: n.icon, ph: n.nhom });   // 15/12: bản ghi vừa mở cũng vào «Gần đây»
        if (khoaUrl(href) === khoaUrl(location.href) && typeof w[n.ham] === "function") { try { w[n.ham](x.Id); return; } catch (e) { } }
        location.href = href;
    }
    // Đến màn bằng «#sbxem=<Id>» (từ bảng lệnh) → gọi hàm xem chi tiết sẵn có của màn (một lần), bỏ hash khỏi địa chỉ
    // 06/12 khuya: «#sbxem=<Id>&tab=<tab>» → nhớ tab cần mở (sessionStorage sbDaXemTab, popup Xem dự án đọc; vd lời nhắc «Lập báo cáo tuần» mở thẳng tab Báo cáo)
    var XEM_ID = (function () { var m = /^#sbxem=([0-9a-f-]{36})(?:&tab=([a-z]+))?$/i.exec(location.hash || ""); if (m && m[2]) { try { sessionStorage.setItem("sbDaXemTab", m[2].toLowerCase() + "|" + m[1].toLowerCase()); } catch (e) { } } return m ? m[1] : null; })();
    function thuMoXem() {
        if (!XEM_ID) return;
        var id = XEM_ID; XEM_ID = null;
        if (/^#sbxem=/i.test(location.hash || "")) { try { history.replaceState(history.state, "", location.pathname + location.search); } catch (e) { } }
        var cur = khoaUrl(location.href), n = BG_NGUON.filter(function (x) { return x.k === cur; })[0]; if (!n) return;
        var lan = 0;
        (function thu() {
            if (typeof w[n.ham] === "function" && typeof w.showModal === "function") { try { w[n.ham](id); } catch (e) { } return; }
            if (++lan < 25) setTimeout(thu, 400);
        })();
    }
    function khoaKq(m) { return m ? (m.khoa || (m.loai + "|" + m.ten + "|" + (m.href || ""))) : ""; }

    function tinhKq(giu) {
        var cu = giu === true && lenhChon > 0 && lenhKq[lenhChon] ? khoaKq(lenhKq[lenhChon]) : null;   // chưa di chuyển (mục đầu) → mục đầu mới
        var raw = lenhIn.value, nhom = lenhNhom, q = raw.trim();
        if (q[0] === "?") { nhom = "ai"; q = q.slice(1).trim(); }
        else if (q[0] === ">") { nhom = "lenh"; q = q.slice(1).trim(); }
        else if (q[0] === "/") { nhom = "tim"; q = q.slice(1).trim(); }
        var qn = chuan(q), kq = [];
        henBanGhi(nhom === "tat" ? q : "");
        if (nhom === "ai") {
            kq.push({ loai: "ai", ten: q ? "Hỏi AI: " + q : "Hỏi trợ lý AI…", icon: "fa-magic", chay: function () { hoiAI(q); } });
        } else if (nhom === "tim") {
            kq.push({ loai: "tim", ten: q ? "Tìm trong trang: " + q : "Mở thanh tìm trong trang", icon: "fa-search", chay: function () { timTrang(q); } });
        } else {
            var lk = [];
            if (nhom !== "chucnang") dsLenh().forEach(function (m) { var s = diemLenh(qn, m); if (s) lk.push(Object.assign({}, m, { phu: m.phu || "Lệnh", _d: qn ? s - 5 : 500 - (m.uu || 50) })); });
            if (!qn && nhom === "tat") {
                // 15/12 chưa gõ gì: 5 mục gần nhất + lệnh nhanh theo quyền (danh sách chức năng đầy đủ ở tab «Chức năng»)
                ganDay().slice(0, 5).forEach(function (m) { kq.push({ loai: "gan", nhom: "Gần đây", ten: m.ten, phu: m.ph || "", icon: m.icon || "fa-history", href: m.href }); });
                lk.sort(function (a, b) { return b._d - a._d; });
                lk.slice(0, 8).forEach(function (m) { m.nhom = "Lệnh nhanh"; kq.push(m); });
            } else {
                TAT_CA.forEach(function (m) {
                    if (nhom === "lenh" && qn.length < 2) return;
                    var s = diemKhop(qn, m.ten, m.ph + " " + (m.phu || ""));
                    if (s) kq.push({ loai: "chucnang", ten: m.ten, phu: m.ph, icon: m.icon, href: m.href, ph: m.ph, _d: nhom === "lenh" ? s - 20 : s });   // «> kho luu tru» tới thẳng màn
                });
                kq = kq.concat(lk); kq.sort(function (a, b) { return b._d - a._d; });
                if (nhom === "tat") { var daCoHref = {}; kq = kq.filter(function (m) { if (m.href && daCoHref[m.href]) return false; if (m.href) daCoHref[m.href] = 1; return true; }).slice(0, 5); }   // nhường chỗ cho dữ liệu; xem đủ ở tab «Chức năng» / «Lệnh»
                else if (!qn) kq = kq.slice(0, 40);
            }
            if (nhom === "tat" && aiKq && q === aiQ) {   // 14/12: chức năng AI gợi ý lên đầu
                var daCo = {}; aiKq.cn.forEach(function (m) { daCo[m.href] = 1; });
                kq = aiKq.cn.map(function (m) { return { loai: "chucnang", ten: m.ten, phu: "✨ AI gợi ý · " + (m.ph || ""), icon: m.icon, href: m.href, ph: m.ph, khoa: "ai|" + m.href }; })
                    .concat(kq.filter(function (m) { return !(m.loai === "chucnang" && daCo[m.href]); }));
            }
            if (nhom === "tat" && q === bgQ) kqBanGhi().forEach(function (m) { kq.push(m); });   // bản ghi: dưới phần chức năng
            if (q && nhom === "tat") {
                kq.push({ loai: "tim", cuoi: 1, ten: "Tìm trong trang: " + q, icon: "fa-search", phu: "Tiền tố /", chay: function () { timTrang(q); } });
                if (!(aiKq && q === aiQ)) kq.push({ loai: "aitim", ten: aiDang ? "Đang tìm bằng AI…" : "Tìm bằng AI: " + q, icon: aiDang ? "fa-circle-notch fa-spin" : "fa-magic", phu: "Ctrl+Enter · hiểu câu nói tự nhiên", giuMo: 1, chay: function () { timAI(q); } });
                else if (aiKq.giai) kq.push({ loai: "aitim", ten: "AI hiểu: " + aiKq.giai, icon: "fa-magic", phu: aiKq.ai || "", giuMo: 1, chay: function () { } });
                kq.push({ loai: "ai", ten: "Hỏi AI: " + q, icon: "fa-magic", phu: "Tiền tố ?", chay: function () { hoiAI(q); } });
            }
        }
        lenhKq = kq; lenhChon = 0;
        if (cu) { for (var i = 0; i < kq.length; i++) { if (khoaKq(kq[i]) === cu) { lenhChon = i; break; } } }
        veKq(giu === true);
    }
    function veKq(khongCuon) {
        var dangTim = bgCho > 0 ? "<div class='sbk-pl__dangtim' role='status'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tìm " +
            "dữ liệu…</div>" : "";
        if (!lenhKq.length) { lenhDs.innerHTML = dangTim || "<div class='sbk-pl__trong'>Không có dữ liệu phù hợp. Gõ «?» để hỏi AI, «/» để tìm trong trang.</div>"; return; }
        var truoc = "", daDat = false, qrCu = {};
        Array.prototype.forEach.call(lenhDs.querySelectorAll(".sbqr-nho[data-sbk]"), function (b) { qrCu[b.getAttribute("data-sbk")] = b; });   // 07/12
        lenhDs.innerHTML = lenhKq.map(function (m, i) {
            var dau = "";
            if (m.nhom && m.nhom !== truoc) dau = "<div class='sbk-pl__nhan' aria-hidden='true'>" + esc(m.nhom) + "</div>";
            truoc = m.nhom || "";
            if (m.cuoi && !daDat) { dau = dangTim + dau; daDat = true; }
            return dau + "<div class='sbk-pl__muc" + (m.loai === "bg" ? " sbk-pl__muc--bg" : "") + (i === lenhChon ? " on" : "") + "' role='option' id='sbkPl" + i + "' data-i='" + i + "' aria-selected='" + (i === lenhChon) + "'>" +
                "<i class='fas " + esc(m.icon || "fa-angle-right") + "' aria-hidden='true'></i>" + (m.loai === "bg" ? "<span class='sbk-pl__hai'>" : "") + "<span class='sbk-pl__ten'>" + esc(m.ten) + "</span>" +
                (m.phu ? "<span class='sbk-pl__phu" + (m.do ? " do" : "") + "'>" + esc(m.phu) + "</span>" : "") + (m.loai === "bg" ? "</span>" : "") +
                (m.tt ? "<span class='sb-tt sb-tt--" + m.tt[0] + " sbk-pl__tt'>" + esc(m.tt[1]) + "</span>" : "") + (m.qr || "") + "</div>";
        }).join("") + (daDat ? "" : dangTim);
        Array.prototype.forEach.call(lenhDs.querySelectorAll(".sbqr-nho[data-sbk]"), function (b) { var o = qrCu[b.getAttribute("data-sbk")]; if (o && o !== b) b.parentNode.replaceChild(o, b); });
        lenhIn.setAttribute("aria-activedescendant", "sbkPl" + lenhChon);
        if (khongCuon) return;
        var on = lenhDs.querySelector(".on"); if (on && on.scrollIntoView) on.scrollIntoView({ block: "nearest" });
    }
    function chonKq(i) {
        var m = lenhKq[i]; if (!m) return;
        if (m.giuMo) { try { m.chay(); } catch (e) { } return; }   // 14/12: «Tìm bằng AI» chạy ngay trong bảng
        dongLenh();
        if (m.chay) { setTimeout(function () { try { m.chay(); } catch (e) { } }, 30); return; }
        if (m.href) { luuGanDay(m); nhoChon(m.href); location.href = m.href; }
    }
    function moTroLy() {
        if (!w.SBAi) return;
        var p = d.getElementById("sbAiPanel");
        if (p && p.classList.contains("show")) { var x = d.getElementById("sbAiClose"); if (x) x.click(); return; }
        w.SBAi.open();
    }
    function hoiAI(q) { if (w.SBAi) { w.SBAi.open(); if (q) w.SBAi.ask(q); } }

    /* 14/12/2026 — «Tìm bằng AI»: câu tìm tự nhiên (gõ / nói) → AI theo «Thứ tự gọi» ở Cấu hình chung (Claude → Google → ChatGPT) chọn chức năng
       trong danh sách người dùng ĐƯỢC THẤY + rút từ khoá → bảng tìm bản ghi như thường (endpoint có kiểm quyền). AI không dùng được → báo, vẫn tìm theo chữ. */
    var aiQ = null, aiKq = null, aiDang = false, aiYc = null;
    var AI_NHOM = { quanlyduan: "duan", thongtinnhansu: "nhansu", quanlychi: "phieuchi" };
    function timAI(q) {
        q = String(q || "").trim(); if (q.length < 2 || aiDang) return;
        aiDang = true; aiKq = null; tinhKq(true);
        var ds = TAT_CA.slice(0, 400);
        aiYc = w.jQuery.ajax({
            url: "/Home/TroLyTim", type: "POST", contentType: "application/json", dataType: "json", global: false, timeout: 30000,
            data: JSON.stringify({ CauTim: q, ChucNang: ds.map(function (m, i) { return { ma: String(i), ten: m.ten, nhom: m.ph || "" }; }), Nhom: nguonBg().map(function (n) { return AI_NHOM[n.k]; }).filter(Boolean) })
        }).done(function (r) {
            if (!lenhMo()) return;
            if (!r || !r.IsSuccess || !r.Data) {
                aiKq = { cn: [], giai: r && r.Message === "CHUA_BAT" ? "AI chưa bật hoặc đã hết lượt — đang tìm theo chữ" : ((r && r.Message) || "AI không trả lời — đang tìm theo chữ"), ai: "" };
                aiQ = lenhIn.value.trim(); return;
            }
            var x = r.Data, cn = (x.ChucNang || []).map(function (ma) { return ds[+ma]; }).filter(Boolean);
            var tk = String(x.TuKhoa || "").trim();
            aiKq = { cn: cn, giai: x.GiaiThich || "", ai: x.Ai ? "Bằng " + x.Ai : "" };
            if (tk && tk !== lenhIn.value.trim()) lenhIn.value = tk;
            aiQ = lenhIn.value.trim();
        }).fail(function () { if (lenhMo()) { aiKq = { cn: [], giai: "Không gọi được AI — đang tìm theo chữ", ai: "" }; aiQ = lenhIn.value.trim(); } })
          .always(function () { aiDang = false; aiYc = null; if (lenhMo()) tinhKq(); });
    }
    function timTrang(q) {
        if (w.SBTimHeader) w.SBTimHeader.mo(false);
        var inp = d.getElementById("sbAiQuick"); if (!inp) return;
        if (w.SBTimChung && w.SBTimChung.datCheDo) w.SBTimChung.datCheDo("tim");
        setTimeout(function () { inp.focus(); if (q) { inp.value = q; inp.dispatchEvent(new Event("input", { bubbles: true })); } }, 40);
    }
    function taoLenh() {
        lenh = el("div", "sbk-pl"); lenh.hidden = true; lenh.setAttribute("role", "dialog"); lenh.setAttribute("aria-modal", "true"); lenh.setAttribute("aria-label", "Bảng lệnh");
        lenh.innerHTML = "<div class='sbk-pl__nen'></div><div class='sbk-pl__hop'>" +
            "<div class='sbk-pl__dau'><i class='fas fa-search' aria-hidden='true'></i><input type='text' class='sbk-pl__o' placeholder='Tìm chức năng, gõ lệnh…  (? hỏi AI · / tìm trong trang · > lệnh)' aria-label='Tìm chức năng hoặc gõ lệnh' role='combobox' aria-controls='sbkPlDs' aria-expanded='true' autocomplete='off' spellcheck='false' />" +
            "<button type='button' class='sbk-pl__dong' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='sbk-pl__nhom' role='tablist'>" + NHOM.map(function (n) { return "<button type='button' role='tab' data-nh='" + n[0] + "'>" + n[1] + "</button>"; }).join("") + "</div>" +
            "<div class='sbk-pl__ds' id='sbkPlDs' role='listbox'></div><div class='sbk-pl__goiy'>↑↓ chọn · Enter mở · Tab đổi nhóm · Esc đóng</div></div>";
        d.body.appendChild(lenh);
        lenhIn = lenh.querySelector(".sbk-pl__o"); lenhDs = lenh.querySelector(".sbk-pl__ds");
        lenh.querySelector(".sbk-pl__nen").addEventListener("click", dongLenh);
        lenh.querySelector(".sbk-pl__dong").addEventListener("click", dongLenh);
        lenh.querySelector(".sbk-pl__nhom").addEventListener("click", function (e) { var b = e.target.closest("[data-nh]"); if (!b) return; datNhom(b.getAttribute("data-nh")); lenhIn.focus(); });
        lenhIn.addEventListener("input", tinhKq);
        lenhIn.addEventListener("keydown", function (e) {
            if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); if (!lenhKq.length) return; lenhChon = (lenhChon + (e.key === "ArrowDown" ? 1 : lenhKq.length - 1)) % lenhKq.length; veKq(); }
            else if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) { e.preventDefault(); timAI(lenhIn.value); }   // 14/12
            else if (e.key === "Enter") { e.preventDefault(); chonKq(lenhChon); }
            else if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); dongLenh(); }
            else if (e.key === "Tab") { e.preventDefault(); var i = NHOM.map(function (n) { return n[0]; }).indexOf(lenhNhom); datNhom(NHOM[(i + (e.shiftKey ? NHOM.length - 1 : 1)) % NHOM.length][0]); }
        });
        lenhDs.addEventListener("mousemove", function (e) { var it = e.target.closest(".sbk-pl__muc"); if (!it) return; var i = +it.getAttribute("data-i"); if (i !== lenhChon) { lenhChon = i; veKq(); } });
        lenhDs.addEventListener("click", function (e) { var it = e.target.closest(".sbk-pl__muc"); if (it) chonKq(+it.getAttribute("data-i")); });
    }
    function datNhom(n) {
        lenhNhom = n; lenh.querySelectorAll("[data-nh]").forEach(function (b) { var on = b.getAttribute("data-nh") === n; b.classList.toggle("on", on); b.setAttribute("aria-selected", on); });
        tinhKq();
    }
    var truocLenh = null;
    function moLenh(q) {
        if (!lenh) taoLenh();
        truocLenh = d.activeElement;
        lenh.hidden = false; H.classList.add("sbk-pl-mo");
        bgCache = {}; huyBg("");   // 06/12: bản ghi luôn mới mỗi lần mở bảng lệnh
        lenhIn.placeholder = w.innerWidth < 768 ? "Tìm hoặc gõ > để ra lệnh" : "Tìm dự án, công việc, người, tài liệu, chức năng…   > lệnh · ? hỏi AI · / trong trang";
        lenhIn.value = q || ""; datNhom("tat");
        try { lenhIn.focus({ preventScroll: true }); } catch (e) { lenhIn.focus(); }
        setTimeout(function () { if (d.activeElement !== lenhIn) lenhIn.focus(); }, 0);
    }
    function dongLenh() {
        if (!lenh || lenh.hidden) return;
        bgKqMo = bgKq;   // danh sách tệp vừa tìm — mở xong vẫn lật sang tệp kế bên
        lenh.hidden = true; H.classList.remove("sbk-pl-mo"); huyBg("");
        if (aiYc) { try { aiYc.abort(); } catch (e) { } } aiDang = false; aiKq = null; aiQ = null;
        if (truocLenh && truocLenh.focus && d.contains(truocLenh)) { try { truocLenh.focus({ preventScroll: true }); } catch (e) { } }
    }
    function lenhMo() { return lenh && !lenh.hidden; }

    // Ctrl/⌘+K — bắt ở window (pha capture) TRƯỚC sb-timchung.js / sb-ai.js (đăng ký ở document).
    // Ngoại lệ: con trỏ đang ở ô Tìm/AI cũ (#sbAiQuick) → để thanh cũ đổi chế độ Tìm ⇄ AI như trước.
    function phimTat(e) {
        if (!(e.ctrlKey || e.metaKey) || e.altKey || !(e.key === "k" || e.key === "K")) return;
        var t = e.target;
        if (!lenhMo() && t && t.id === "sbAiQuick") return;
        e.preventDefault(); e.stopPropagation(); e.stopImmediatePropagation();
        if (lenhMo()) dongLenh(); else moLenh("");
    }

    /* ---------------- NGĂN KÉO TRƯỢT PHẢI (dùng chung) ---------------- */
    var nk = null, nkTruoc = null, nkTruocDong = null, nkKhiDong = null, nkDoi = 0;
    var SBNganKeo = {
        mo: function (o) {
            o = o || {};
            if (!nk) {
                nk = el("div", "sbk-nk"); nk.hidden = true;
                nk.innerHTML = "<div class='sbk-nk__nen'></div><aside class='sbk-nk__khung' role='dialog' aria-modal='true'><div class='sbk-nk__dau'><strong class='sbk-nk__tieude'></strong><div class='sbk-nk__nutdau'></div>" +
                    "<button type='button' class='sbk-nk__dong' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div><div class='sbk-nk__than'></div></aside>";
                d.body.appendChild(nk);
                nk.querySelector(".sbk-nk__nen").addEventListener("click", function () { SBNganKeo.dong(); });
                nk.querySelector(".sbk-nk__dong").addEventListener("click", function () { SBNganKeo.dong(); });
                d.addEventListener("keydown", function (e) { if (e.key === "Escape" && nk && !nk.hidden && !d.querySelector(".k-window:not([style*='display: none']) .k-window-content:focus-within")) { e.preventDefault(); SBNganKeo.dong(); } });
            }
            nkTruoc = d.activeElement;
            // 08/12: o.truocDong = hàm chạy trước khi đóng, trả false thì HOÃN đóng (hỏi «chưa lưu»); o.khiDong = chạy sau khi đóng (dọn module)
            nkTruocDong = typeof o.truocDong === "function" ? o.truocDong : null;
            nkKhiDong = typeof o.khiDong === "function" ? o.khiDong : null;
            var khung = nk.querySelector(".sbk-nk__khung"), than = nk.querySelector(".sbk-nk__than");
            khung.style.width = o.rong ? (typeof o.rong === "number" ? o.rong + "px" : o.rong) : "";
            nk.querySelector(".sbk-nk__tieude").textContent = o.tieuDe || "";
            khung.setAttribute("aria-label", o.tieuDe || "Chi tiết");
            // 07/12: o.nutDau = nút đặt TRÊN THANH TIÊU ĐỀ cạnh ✕ (vd In / Sửa của ngăn xem hồ sơ) — đỡ tốn một hàng nút
            var nd = nk.querySelector(".sbk-nk__nutdau"); nd.innerHTML = "";
            if (o.nutDau) { if (typeof o.nutDau === "string") nd.innerHTML = o.nutDau; else [].concat(o.nutDau).forEach(function (x) { nd.appendChild(x); }); }
            than.innerHTML = ""; than.classList.toggle("co-iframe", !!o.url);
            if (o.url) {
                var u = o.url; if (o.nhung !== false && !/[?&]sbembed=1/.test(u)) u += (u.indexOf("?") >= 0 ? "&" : "?") + "sbembed=1";
                var f = el("iframe", "sbk-nk__iframe"); f.src = u; f.title = o.tieuDe || "Chi tiết"; than.appendChild(f);
            } else if (o.html != null) { if (typeof o.html === "string") than.innerHTML = o.html; else than.appendChild(o.html); }
            // 06/12 (ngăn xem): mở TỪ trong cửa sổ Kendo / hộp nổi z cao (vd .pcld-nen 10050) → nâng ngăn kéo lên trên cùng; o.z ép tay
            var zMax = 0;
            if (o.z) zMax = +o.z - 2; else d.querySelectorAll(".k-window, .k-overlay, .modal.show, .pcld-nen").forEach(function (x) {
                if (!(x.offsetWidth || x.offsetHeight)) return; var z = parseInt(getComputedStyle(x).zIndex, 10) || 0; if (z > zMax) zMax = z;
            });
            nk.style.zIndex = zMax >= 1068 ? String(zMax + 2) : "";
            nkDoi++;   // 08/12: token chống mở lại khi ngăn cũ đang đóng (hẹn giờ ẩn cũ sẽ không xoá nội dung ngăn mới)
            nk.hidden = false; H.classList.add("sbk-nk-mo");
            requestAnimationFrame(function () { nk.classList.add("hien"); });
            setTimeout(function () { var b = nk.querySelector(".sbk-nk__dong"); if (b) b.focus(); }, 0);
            return than;
        },
        dong: function (ep) {
            if (!nk || nk.hidden) return;
            if (!ep && nkTruocDong && nkTruocDong() === false) return;   // 08/12: beforeClose trả false → hoãn (chưa lưu)
            var khi = nkKhiDong; nkTruocDong = null; nkKhiDong = null;
            nk.classList.remove("hien"); H.classList.remove("sbk-nk-mo");
            var dt = ++nkDoi;   // 08/12: chỉ ẩn/dọn nếu CHƯA mở lại ngăn khác trong lúc chờ
            setTimeout(function () { if (nkDoi !== dt) return; nk.hidden = true; nk.querySelector(".sbk-nk__than").innerHTML = ""; nk.querySelector(".sbk-nk__nutdau").innerHTML = ""; }, 200);
            if (nkTruoc && nkTruoc.focus && d.contains(nkTruoc)) { try { nkTruoc.focus({ preventScroll: true }); } catch (e) { } }
            if (khi) try { khi(); } catch (e) { }
        },
        dangMo: function () { return !!nk && !nk.hidden; }
    };
    w.SBNganKeo = SBNganKeo;
    /* 15/12/2026: nút 📈 hiệu suất cạnh tên người — màn vẽ ô chờ <span data-sb-hs="TaiKhoanId" data-sb-hs-ten="Tên"></span> rồi gọi sbHieuSuatGan(khung) */
    var hsNap = null;
    w.sbHieuSuatGan = function (root) {
        root = root && root.jquery ? root[0] : root || d;
        if (!root || !(root.querySelector && (root.querySelector("[data-sb-hs]") || root.matches && root.matches("[data-sb-hs]")))) return;
        hsNap = hsNap || new Promise(function (ok, loi) { if (w.SBHieuSuat && w.SBHieuSuat.gan) return ok(); var s = d.createElement("script"); s.src = "/js/sb-hieusuat.js?v=1515hs5"; s.onload = ok; s.onerror = function () { hsNap = null; loi(); }; d.head.appendChild(s); });
        hsNap.then(function () { w.SBHieuSuat.gan(root); }, function () { });
    };

    /* ---------------- KHỞI ĐỘNG ---------------- */
    function batDau() {
        if (NHUNG) return;
        if (!batKhung) {
            H.classList.remove("sbk-on", "sb-menu-moi");
            var mn = d.querySelector("nav.main-header .sb-user-menu"), dv = mn && mn.querySelector(".dropdown-divider");
            if (mn && dv) { var a = el("a", "dropdown-item sb-dropdown-item", "<i class='fad fa-magic mr-2'></i> Bật giao diện khung mới"); a.href = "javascript:void(0)"; a.addEventListener("click", function () { w.SBKhung.bat(); }); mn.insertBefore(a, dv.nextSibling); }
            return;
        }
        H.classList.add("sbk-on");
        apTrangDau();
        napDonVi();
        var coMenu = docMenuCu() && dungCay();
        if (coMenu) { timHienTai(); veMenu(); try { veLoiVao(); } catch (e) { } }
        apMenu();
        nutHeader();
        veBreadcrumb();
        setTimeout(veBreadcrumb, 1500);   // tên trang có thể do site.js đặt muộn
        thuBamThem();
        thuMoXem();   // 06/12: «#sbxem=<Id>» từ bảng lệnh → mở popup Xem của bản ghi
        w.addEventListener("resize", function () { if (!thuGon()) dongBay(); });
        if (w.jQuery) jQuery(d).on("collapsed.lte.pushmenu shown.lte.pushmenu", dongBay);
    }
    w.addEventListener("keydown", function (e) { if (batKhung && !NHUNG) phimTat(e); }, true);
    w.addEventListener("keydown", function (e) {   // 06/12 GĐ1b: Ctrl/⌘+B thu gọn / mở menu trái (không khi đang gõ chữ)
        if (!batKhung || NHUNG || !(e.ctrlKey || e.metaKey) || e.altKey || e.shiftKey || (e.key !== "b" && e.key !== "B")) return;
        var t = e.target; if (t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName))) return;
        var b = d.querySelector("nav.main-header [data-widget=pushmenu]"); if (!b) return;
        e.preventDefault(); b.click();
    }, true);
    w.addEventListener("keydown", function (e) {   // 06/12 GĐ1b: Ctrl/⌘+J bật/tắt Trợ lý AI
        if (!batKhung || NHUNG || !(e.ctrlKey || e.metaKey) || e.altKey || e.shiftKey || (e.key !== "j" && e.key !== "J")) return;
        e.preventDefault(); e.stopPropagation(); moTroLy();
    }, true);
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", batDau); else batDau();

    w.SBKhung = {
        moLenh: moLenh, dongLenh: dongLenh,
        timAI: function (q) { moLenh(q); timAI(q); },   // 14/12: ô tìm nói bằng giọng (sb-giongnoi.js) → mở bảng + tìm bằng AI
        datMatDo: datMatDo, matDo: matDo, datMenu: datMenu,
        giaoDien: giaoDien, datGiaoDien: datGiaoDien, moTroLy: moTroLy, trangDau: trangDau,
        menuMoi: function () { return menuMoiBat; }, cay: function () { return CAY; }, hienTai: function () { return HIEN_TAI; },
        tat: function () { ghi("khung", "tat"); location.reload(); }, bat: function () { ghi("khung", "bat"); location.reload(); }
    };
})(window, document);
