/* 06/12/2026 (tối) — THÔI dùng làm bố cục: menu mới dựng đúng theo /NhomQuyen + /Menu (+ quyền /VaiTro), sắp xếp ở /Menu › «Bố cục menu».
   Tệp này chỉ còn cung cấp ICON cho từng mục (SYS_MENU chưa có cột icon) — phanHe / danhMuc / an không còn quyết định vị trí. */
/* =====================================================================================================
   BẢN ĐỒ BỐ CỤC MENU TRÁI MỚI (06/12/2026 — Giai đoạn 1, kế hoạch DOCUMENTS/KeHoach_NangCap_ERP_06-12.md mục 3)
   - CHỈ là bố cục hiển thị. Quyền vẫn do menu cũ quyết định: sb-khung.js chỉ hiện mục có đường dẫn nằm trong
     menu cũ (#smartbee-left-tree — BE TAIKHOAN_GETLISTMENU đã lọc theo quyền). KHÔNG đọc / ghi SYS_MENU, PHANQUYEN.
   - Cây ≤ 2 cấp: cấp 1 = phân hệ, cấp 2 = mục. «nhan» chỉ là nhãn phân đoạn trong danh sách (không phải một cấp).
   - Mỗi mục:
       k   : khoá mục SYS_MENU = đường dẫn của menu cũ, chữ thường, bỏ «/index» (vd "quanlychi", "quanlyduan/cohoi").
             Mục chỉ hiện khi menu cũ có đúng đường dẫn này (người dùng có quyền).
       url : màn bọc / màn phân hệ không có trong SYS_MENU; hiện khi người dùng có quyền ở mục «q»
             (q = khoá SYS_MENU của màn gốc cùng controller → cùng quyền), q:"*" = mọi tài khoản đăng nhập.
       ten, icon (Font Awesome 5, không nền).
   - Mục được phép trong menu cũ mà KHÔNG có ở đây → tự dồn vào nhóm «Khác» (không mất lối vào).
   - danhMuc: các mục danh mục — không liệt kê trong cây (đã gom ở «Tất cả danh mục» /Home/DanhMuc) nhưng vẫn tìm được bằng Ctrl+K.
   - an: mục trùng / thừa theo kế hoạch mục 3.3 — chỉ ẩn khỏi bố cục mới (menu cũ, dữ liệu, quyền giữ nguyên); vẫn tìm được bằng Ctrl+K.
   - (Phần mô tả trên là thiết kế cũ; từ 06/12 tối đổi bố cục ở /Menu › «Bố cục menu» — tệp này chỉ còn icon.)
   ===================================================================================================== */
window.SB_MENU_BOCUC = window.SB_MENU_BOCUC || {
    phienBan: "2026-12-09.1",
    phanHe: [
        // 09/12/2026: gộp trùng — nhóm Dashboard chỉ còn «Trang chủ». «Tổng quan điều hành» vốn là tab trong Trang chủ (#sbHeroTabs tab Điều hành, sb-bento.js), không để 2 mục menu cùng mở 1 view
        {
            ma: "home", ten: "Dashboard", icon: "fa-home", muc: [
                { url: "/", q: "*", ten: "Trang chủ", icon: "fa-home" }
            ]
        },
        {
            ma: "nhansu", ten: "Nhân sự", icon: "fa-users", muc: [
                { nhan: "01 Tổng quan nhân sự" },
                { k: "dashboardnhansu", ten: "Tổng quan nhân sự", icon: "fa-chart-area" },   // 06/12 so menu cũ/mới: trước rơi vào «Khác»
                { url: "/ThongTinNhanSu/TongQuan", q: "thongtinnhansu", ten: "Dashboard nhân sự", icon: "fa-chart-pie" },
                { url: "/ThongTinNhanSu/TongQuanNhanSu", q: "thongtinnhansu", ten: "Tổng quan nguồn lực", icon: "fa-users" },
                { url: "/ThongTinNhanSu/KhaiBaoToChuc", q: "thongtinnhansu", ten: "Cơ cấu tổ chức", icon: "fa-sitemap" },
                { k: "vitrivieclam", ten: "Vị trí việc làm", icon: "fa-briefcase" },
                { url: "/Luong/SoLuong?sheet=biendong", q: "phieuinluong", ten: "Biến động nhân sự", icon: "fa-exchange-alt" },
                { nhan: "02 Thông tin nhân sự" },
                { k: "thongtinnhansu", ten: "Hồ sơ nhân sự", icon: "fa-id-card" },
                { url: "/ThongTinNhanSu/PhuLucHopDong", q: "thongtinnhansu", ten: "Hợp đồng – phụ lục", icon: "fa-file-contract" },
                { url: "/Luong/PBaoHiem", q: "phieuinluong", ten: "Bảo hiểm", icon: "fa-shield-alt" },
                { nhan: "03 Chấm công – Thu nhập" },
                { k: "luong_tongthunhap", ten: "Chấm công – Thu nhập", icon: "fa-wallet" },   // 11/12 (chủ dự án «Chức năng chấm công – thu nhập đưa lên nhóm Quản lý Nhân sự»): màn gốc thành phần 03
                // 13/12/2026 — «Chấm công – Thu nhập» 6 chức năng như hình (sb-khung.js NHOM_CON hienMuc «03»)
                { k: "chamcongnhanvien/chamcongtuan", ten: "Chấm công", icon: "fa-calendar-check" },
                { k: "luong/thunhap", ten: "Tổng thu nhập", icon: "fa-wallet" },
                { k: "luong/tienluong", ten: "Tiền lương", icon: "fa-money-bill-wave" },
                // 14/12 chủ dự án «6 màn hình là sáu chức năng gắn vào menu, chứ không phải tab»: quy trình tiền công = 6 chức năng SYS_MENU (tiencong_6chucnang_14-12.sql)
                { k: "chamcongnhanvien/tiencongchamcong", ten: "Tổng hợp chấm công", icon: "fa-calendar-check" },
                { k: "chamcongnhanvien/tiencongsanluong", ten: "Chấm sản lượng", icon: "fa-tasks" },
                { k: "chamcongnhanvien/tiencongkehoach", ten: "So sánh kế hoạch – thực tế", icon: "fa-balance-scale" },
                { k: "chamcongnhanvien/tiencongtinh", ten: "Tính tiền công", icon: "fa-calculator" },
                { k: "chamcongnhanvien/tiencongbangke", ten: "Bảng kê chi tiền công", icon: "fa-file-signature" },
                { k: "chamcongnhanvien/tiencongchuyenkhoan", ten: "Chuyển khoản MB", icon: "fa-university" },
                { k: "luong/pbaohiem", ten: "Bảo hiểm", icon: "fa-shield-alt" },
                { k: "chamcongnhanvien/dangkyot", ten: "Duyệt OT", icon: "fa-user-clock" },
                { k: "quanlychamcong", ten: "Quản lý chấm công", icon: "fa-calendar-check" },
                { k: "nhansungaylamviec", ten: "Quản lý ngày công", icon: "fa-calendar-day" },
                { k: "dulieuchamcong", ten: "Dữ liệu chấm công", icon: "fa-fingerprint" },
                { k: "chamcongtaihientruong", ten: "Chấm công tại hiện trường", icon: "fa-map-marker-alt" },
                { k: "lamviectainha", ten: "Làm việc tại nhà", icon: "fa-laptop-house" },
                { k: "nghiphep", ten: "Nghỉ phép", icon: "fa-umbrella-beach" },
                { url: "/Luong/SoLuong", q: "phieuinluong", ten: "Sổ lương (phân hệ Lương)", icon: "fa-book-open" },
                { k: "phieuinluong", ten: "Phiếu lương", icon: "fa-receipt" },
                // 06/12: gộp 3 màn phụ cấp thành một mục — màn có thanh tab (_PhuCapTabs.cshtml); k là mảng → mở màn đầu tiên được phép, cả 3 đường dẫn đều sáng mục này
                { k: ["pccomtrua", "pcxangxe", "pckhac"], ten: "Phụ cấp", icon: "fa-hand-holding-usd" },
                { nhan: "04 Khen thưởng – Kỷ luật" },
                { k: "khenthuongkyluat", ten: "Khen thưởng, kỷ luật", icon: "fa-award" },
                { k: "quyetdinhdaotaoboiduong", ten: "QĐ đào tạo bồi dưỡng", icon: "fa-graduation-cap" },
                { url: "/ThongTinNhanSu/DiemDanhGia", q: "thongtinnhansu", ten: "Đánh giá điểm / KPI", icon: "fa-medal" },
                { nhan: "05 Báo cáo – Thống kê" },
                { k: "bangchamcongtheogio", ten: "Bảng chấm công theo giờ", icon: "fa-table" },
                { k: "thongkesogiocong", ten: "Giờ công nhân viên", icon: "fa-user-clock" },
                { k: "thongkecongviecot", ten: "Giờ OT", icon: "fa-business-time" },
                { k: "sogiocongnhanviensovoiduan", ten: "Giờ công nhân viên so với dự án", icon: "fa-balance-scale" },
                { k: "baocaonhansucongviec", ten: "Báo cáo công việc nhân sự", icon: "fa-clipboard-list" }
            ]
        },
        {
            ma: "chinhly", ten: "Chấm công – Sản lượng dự án", icon: "fa-layer-group", muc: [
                { k: "congviec", ten: "Công việc dự án & quy đổi", icon: "fa-tasks" },
                { k: "congviec/theonhom", ten: "Đầu việc theo nhóm", icon: "fa-layer-group" },   // 16/12: 3 màn trình bày lại (phanviec_theonhom_16-12.sql)
                { k: "nhansuduan", ten: "Nhân lực dự án & phân bổ", icon: "fa-user-cog" },
                { k: "nhansuduan/nhansumoi", ten: "Nhân sự (New)", icon: "fa-user-plus" },
                { k: "nhansuduan/phanbomoi", ten: "Phân bổ (New)", icon: "fa-user-check" },
                { k: "chamcongnhansuduan/sanluongmoi", ten: "Chấm công sản lượng (New)", icon: "fa-calendar-check" },   // 16/12: chạy song song màn cũ (chamcong_sanluong_moi_16-12.sql)
                { k: "chamcongnhansuduan/lienthongsanluong", ten: "Đồng bộ sản lượng", icon: "fa-sync" },   // 16/12: số từ hệ thống số hoá khác (lienthong_sanluong_16-12.sql)
                { k: "chamcongnhansuduan", ten: "Chấm công sản lượng", icon: "fa-calendar-plus" },   // 09/12: đường chính /ChamCongNhanSuDuAn
                { k: "chamcongnhansuduan/thongkebaocao", ten: "Thống kê báo cáo chấm công", icon: "fa-chart-bar" },   // 09/12: Tổng quan + Nhật ký tách từ màn Chấm công sản lượng
                { k: "chamcongchinhly", ten: "Dữ liệu chấm công lao động", icon: "fa-database" },
                { k: "chamcongnhanvien", ten: "Dữ liệu chấm công lao động", icon: "fa-database" },   // 10/12: đổi tên ChamCongChinhLy → ChamCongNhanVien
                { k: "bangcong", ten: "Bảng công dự án", icon: "fa-th" },
                { k: "bangluongchinhly", ten: "Bảng tiền công sản lượng", icon: "fa-money-check-alt" },
                { k: "chamcongnhanvien/sanluongthunhap", ten: "Tiền công", icon: "fa-coins" },   // 14/12: lối cũ — chuyển sang «Tính tiền công»; dòng SYS_MENU ẩn (IsShowMenu 0)   // 13/12 tối: chuyển sang nhóm «03. Chấm công – Thu nhập» tên «Tiền công» (SQL menu_chamcong_thunhap_6muc_13-12.sql) · 13/12: SYS_MENU chamcongnhanvien_sanluongthunhapcontroller (sb-sanluong-thunhap.js)
                { k: "home/menudiemdanhhomnay", ten: "Điểm danh hôm nay", icon: "fa-clipboard-user" }   // 12/12: SYS_MENU home_menudiemdanhhomnaycontroller (sb-ddhn.js mở tại chỗ)
            ]
        },
        {
            ma: "duan", ten: "Quản lý dự án", icon: "fa-project-diagram", muc: [
                { k: "dashboardduan", ten: "Tổng quan dự án", icon: "fa-chart-area" },
                { k: "quanlyduan", ten: "Dự án", icon: "fa-folder-open" },
                { k: "cayduan", ten: "Cây dự án", icon: "fa-sitemap" },
                { k: "quanlyduan_quahan", ten: "Dự án quá hạn", icon: "fa-calendar-times" },
                { k: "quanlyduan/cohoi", ten: "Cơ hội & báo giá", icon: "fa-handshake" },
                { url: "/QuanLyDuAn/QuanLyGoiThau", q: "quanlyduan", ten: "Gói thầu", icon: "fa-gavel" },
                { url: "/QuanLyDuAn/QuanLyHopDong", q: "quanlyduan", ten: "Hợp đồng dự án", icon: "fa-file-signature" },
                { k: "phancongduan", ten: "Phân công dự án", icon: "fa-user-friends" },
                { k: "kehoach", ten: "Lập kế hoạch dự án", icon: "fa-calendar-alt" },
                { nhan: "Công việc" },
                { k: "dashboardcongviec", ten: "Tổng quan công việc", icon: "fa-chart-area" },
                { k: "quanlycongviec", ten: "Quản lý công việc", icon: "fa-tasks" },
                { url: "/XuLyCongViec", q: "*", ten: "Việc của tôi", icon: "fa-inbox" },
                { k: "lichsucongviec", ten: "Lịch sử công việc", icon: "fa-history" },
                { k: "tiendoduan", ten: "Tiến độ dự án", icon: "fa-stream" },
                { k: "noidungyeucau", ten: "Nội dung yêu cầu", icon: "fa-clipboard" },
                { nhan: "Hồ sơ" },
                { k: "hosoduan", ten: "Hồ sơ dự án", icon: "fa-folder" },
                { k: "hosokythuat", ten: "Hồ sơ kỹ thuật", icon: "fa-drafting-compass" },
                { nhan: "Thống kê" },
                { k: "thongkeviec", ten: "Thống kê việc", icon: "fa-chart-bar" },
                { k: "thongkesogiocongtheoduan", ten: "Giờ công theo dự án", icon: "fa-clock" },
                { k: ["thongkebaocaocongvieccanhan", "thongkebaocaocongvieccanhancontroller"], ten: "Thống kê cá nhân", icon: "fa-user-chart" }
            ]
        },
        {
            ma: "taichinh", ten: "Tài chính – Chi phí", icon: "fa-coins", muc: [
                { k: "chiphiduan/indexnew", ten: "Chi phí dự án", icon: "fa-file-invoice-dollar" },
                { k: "kehoachchiphi", ten: "Kế hoạch chi phí", icon: "fa-clipboard-list" },
                { k: "ghinhanchiphithucteduan", ten: "Ghi nhận chi phí thực tế", icon: "fa-receipt" },
                { nhan: "Thu – chi" },
                { k: "quanlythu", ten: "Quản lý thu", icon: "fa-arrow-down" },
                { k: "quanlychi", ten: "Quản lý chi", icon: "fa-arrow-up" },
                { k: "quanlytamung", ten: "Tạm ứng", icon: "fa-hand-holding-usd" },
                { k: "quanlythanhtoantamung", ten: "Thanh toán tạm ứng", icon: "fa-money-bill-wave" },
                { k: "quanlydenghithanhtoan", ten: "Đề nghị thanh toán", icon: "fa-file-invoice" },
                { k: "quanlychungtu", ten: "Chứng từ", icon: "fa-file-check" },
                { url: "/KeToan/DeXuatMuaHang", q: "quanlychi", ten: "Đề xuất mua hàng", icon: "fa-shopping-cart" },
                { k: "quytrinhxulyphieutaichinh", ten: "Quy trình xử lý phiếu", icon: "fa-random" },
                { nhan: "Báo cáo" },
                { url: "/DashBoardTaiChinh", q: "quanlythu", ten: "Dashboard tài chính / Lãi lỗ", icon: "fa-chart-line" },
                { k: "thongkequanlychi", ten: "Thống kê quản lý chi", icon: "fa-chart-pie" },
                { nhan: "Bán hàng" },
                { k: "hanghoa", ten: "Hàng hoá", icon: "fa-box" },
                { k: "banhang", ten: "Bán hàng", icon: "fa-cash-register" },
                { k: "phieunhap", ten: "Phiếu nhập", icon: "fa-file-import" },
                { k: "xuatnhaptonkho", ten: "Xuất nhập tồn kho", icon: "fa-warehouse" },
                { k: "thongkeloinhuanbanhang", ten: "Lợi nhuận bán hàng", icon: "fa-cash-register" }
            ]
        },
        {
            ma: "taisan", ten: "Tài sản", icon: "fa-boxes", muc: [
                { k: "thongtintaisan", ten: "Thông tin tài sản", icon: "fa-boxes" },
                { k: "taisandangquanly", ten: "Đang quản lý", icon: "fa-clipboard-check" },
                { k: "taisancanxuly", ten: "Cần xử lý", icon: "fa-exclamation-triangle" },
                { url: "/ThongTinTaiSan/BaoTri", q: "thongtintaisan", ten: "Bảo trì", icon: "fa-tools" },
                { url: "/ThongTinTaiSan/MuaGiao", q: "thongtintaisan", ten: "Mua & giao thiết bị", icon: "fa-dolly" },
                { url: "/ThongTinTaiSan/GiaoNhanXe", q: "thongtintaisan", ten: "Giao nhận xe", icon: "fa-car-side" },
                { k: "quanlyxe", ten: "Xe công ty", icon: "fa-car" },
                { url: "/ThongTinTaiSan/TaiSanKeToan", q: "thongtintaisan", ten: "Kế toán tài sản", icon: "fa-landmark" }
            ]
        },
        {
            ma: "hanhchinh", ten: "Hành chính", icon: "fa-building", muc: [
                { k: "quanlyvanbanden", ten: "Văn bản đến", icon: "fa-inbox" },
                { k: "quanlyvanbandi", ten: "Văn bản đi", icon: "fa-paper-plane" },
                { url: "/QuanLyCongViec/LichCongTac", q: "quanlycongviec", ten: "Lịch công tác", icon: "fa-calendar-alt" },
                { url: "/HoSoDuAn/HoSoChung?tab=tep", q: "*", ten: "Hồ sơ chung", icon: "fa-folder-open" },
                { url: "/QuanLyCongViec/ViecCuoiThang", q: "quanlycongviec", ten: "Việc cuối tháng", icon: "fa-clipboard-list-check" },
                { url: "/Home/HuongDan", q: "*", ten: "Hướng dẫn sử dụng", icon: "fa-question-circle" }
            ]
        },
        {
            ma: "hethong", ten: "Hệ thống", icon: "fa-cogs", muc: [
                { k: "taikhoan", ten: "Tài khoản", icon: "fa-user" },
                { k: "vaitro", ten: "Vai trò", icon: "fa-user-tag" },
                { url: "/TaiKhoan/UyQuyen", q: "*", ten: "Uỷ quyền", icon: "fa-user-shield" },
                { k: "nhatky", ten: "Nhật ký", icon: "fa-history" },
                { url: "/NhatKy/TheoDoiSuDung", q: "nhatky", ten: "Theo dõi sử dụng", icon: "fa-chart-bar" },
                { k: "cauhinhhethong", ten: "Cấu hình (gồm Cấu hình chung)", icon: "fa-sliders-h" },
                { k: "caidatbaomat", ten: "Bảo mật", icon: "fa-lock" },
                { k: "thongbao", ten: "Cảnh báo & Nhắc việc", icon: "fa-bell" },
                { k: "menu", ten: "Menu", icon: "fa-bars" },
                { k: "nhomquyen", ten: "Nhóm quyền", icon: "fa-layer-group" },
                { k: "danhmucdungchung", ten: "Danh mục dùng chung", icon: "fa-th-list" }
            ]
        },
        {
            // 13/12/2026 chủ dự án «rà icon của tất cả chức năng menu trái: chưa có thì thêm đúng ý nghĩa tên, có mà chưa đúng thì cập nhật» —
            // chỉ BỔ SUNG ICON cho dòng SYS_MENU đang hiện menu (PROD) mà bản đồ trên chưa có (trước hiện chấm tròn fa-circle). Không phải nhóm menu.
            ma: "iconbosung", ten: "Bổ sung icon", icon: "fa-icons", muc: [
                { k: "calamviec", ten: "Ca làm việc", icon: "fa-calendar-week" },
                { k: "cauhinhhethong/capnhathethong", ten: "Cập nhật & Phục hồi hệ thống", icon: "fa-cloud-upload-alt" },
                { k: "cauhinhhethong/kholuutru", ten: "Kho lưu trữ & Hiệu năng máy chủ", icon: "fa-server" },   // 15/12/2026 Đợt 1 chỉ đọc
                { k: "cauhinhhethong/moitruongnet", ten: "Môi trường .NET", icon: "fa-microchip" },   // 17/12/2026 chuẩn bị nâng cấp .NET 10, chỉ đọc
                { k: "cauhinhhethong/donvisudung", ten: "Sử dụng theo đơn vị", icon: "fa-chart-pie" },   // 15/12/2026 đo sử dụng để kiểm soát cho thuê dịch vụ dùng chung
                { k: "cauhinhhethong/donvicuatoi", ten: "Sử dụng & phí của đơn vị", icon: "fa-building" },   // 15/12/2026 Đợt 3: CEO đơn vị xem đơn vị mình
                { k: "cauhinhhethong/danhgiachucnang", ten: "Đánh giá & góp ý chức năng", icon: "fa-star-half-alt" },
                { k: "chamcongnhansuchinhly", ten: "Chấm công sản lượng", icon: "fa-calendar-plus" },
                { k: "nhansuchinhly", ten: "Nhân lực dự án & phân bổ", icon: "fa-user-cog" },
                { k: "luong/tongthunhap", ten: "Chấm công – Thu nhập", icon: "fa-wallet" },
                { k: "chiphiduan/congno", ten: "Công nợ", icon: "fa-balance-scale-left" },
                { k: "chiphiduan/kehoachtaichinh", ten: "Kế hoạch chi phí năm", icon: "fa-file-chart-line" },
                { k: "chiphiduan/kehoachcanhan", ten: "Kế hoạch cá nhân", icon: "fa-user-chart" },   // 13/12 Kế hoạch tài chính Đợt C
                { k: "chiphiduan/loinhuanphanphoi", ten: "Lợi nhuận – Phân phối", icon: "fa-sack-dollar" },
                { k: "chiphiduan/phanbochiphi", ten: "Phân bổ chi phí", icon: "fa-th" },
                { k: "chiphiduan/tonghoptaichinh", ten: "Tổng hợp – Đối chiếu – Quyết toán", icon: "fa-calculator" },
                { k: "ketoan/dinhmucchiphi", ten: "Định mức chi phí dự án", icon: "fa-ruler-combined" },
                { k: "quanlyduan/dashboardtaichinh", ten: "Lãi lỗ – Phân phối dự án", icon: "fa-chart-line" },
                { k: "quanlythu/theodoithu", ten: "Theo dõi thu", icon: "fa-search-dollar" },
                { k: "hosoduan/khohoso", ten: "Hồ sơ dự án", icon: "fa-folder" },
                { k: "hosoduan/khohosoduan", ten: "Kho hồ sơ dự án", icon: "fa-archive" },
                { k: "hosomau", ten: "Hồ sơ mẫu", icon: "fa-copy" },
                { k: "kehoach/lapmoi", ten: "Lập kế hoạch dự án", icon: "fa-drafting-compass" },
                { k: "quanlyduan/baocaotonghop", ten: "Báo cáo & Thống kê", icon: "fa-chart-line" },
                { k: "thongkeketquacongviec", ten: "Kết quả công việc", icon: "fa-check-double" },
                { k: "thongkeketquacongviecduan", ten: "Kết quả dự án", icon: "fa-flag-checkered" },
                { k: "thongtinnhansu/quychekpi", ten: "Quy chế lương – thưởng & KPI", icon: "fa-book" },
                { k: "thongtintaisan/baocao", ten: "Báo cáo – Thống kê tài sản", icon: "fa-chart-bar" },
                { k: "thongtintaisan/khauhao", ten: "Khấu hao tài sản", icon: "fa-chart-line-down" },
                { k: "chudautu", ten: "Khách hàng / Chủ đầu tư", icon: "fa-user-tie" },
                { k: "chungloaitaisan", ten: "Chủng loại tài sản", icon: "fa-cubes" },
                { k: "congviectronggiaidoan", ten: "Công việc trong giai đoạn", icon: "fa-list-ol" },
                { k: "danhhieukhenthuong", ten: "Danh hiệu khen thưởng", icon: "fa-trophy" },
                { k: "dantoc", ten: "Dân tộc", icon: "fa-users" },
                { k: "donvitinh", ten: "Đơn vị tính", icon: "fa-ruler" },
                { k: "giaidoanduan", ten: "Giai đoạn dự án", icon: "fa-stream" },
                { k: "hangsanxuat", ten: "Hãng sản xuất", icon: "fa-industry" },
                { k: "hesoluong", ten: "Hệ số lương", icon: "fa-percentage" },
                { k: "hinhthucdaotao", ten: "Hình thức đào tạo", icon: "fa-chalkboard-teacher" },
                { k: "hinhthuckhenthuong", ten: "Hình thức khen thưởng", icon: "fa-gift" },
                { k: "kehoachmau", ten: "Kế hoạch mẫu", icon: "fa-clone" },
                { k: "kehoachmau_chitiet", ten: "Chi tiết kế hoạch mẫu", icon: "fa-list-ul" },
                { k: "loaichiphi", ten: "Loại chi phí", icon: "fa-tags" },
                { k: "loaicongviec", ten: "Loại công việc", icon: "fa-list-alt" },
                { k: "loaiduan", ten: "Loại dự án", icon: "fa-shapes" },
                { k: "loaihanghoa", ten: "Loại hàng hóa", icon: "fa-box-open" },
                { k: "loaihopdong", ten: "Loại hợp đồng", icon: "fa-file-signature" },
                { k: "loaihopdonglaodong", ten: "Loại hợp đồng lao động", icon: "fa-file-contract" },
                { k: "loaihoso", ten: "Loại hồ sơ", icon: "fa-folders" },
                { k: "loaiphep", ten: "Loại phép", icon: "fa-calendar-minus" },
                { k: "loaitaichinh", ten: "Loại tài chính", icon: "fa-money-check-alt" },
                { k: "loaitaisan", ten: "Loại tài sản", icon: "fa-cube" },
                { k: "lydo", ten: "Lý do", icon: "fa-comment-alt" },
                { k: "moiquanhe", ten: "Mối quan hệ gia đình", icon: "fa-people-arrows" },
                { k: "nganhang", ten: "Ngân hàng", icon: "fa-university" },
                { k: "nhacungcap", ten: "Nhà cung cấp", icon: "fa-truck" },
                { k: "phanloaithuchi", ten: "Phân loại thu chi", icon: "fa-exchange-alt" },
                { k: "quoctich", ten: "Quốc tịch", icon: "fa-flag" },
                { k: "taikhoanchuyen", ten: "Tài khoản chuyển", icon: "fa-credit-card" },
                { k: "tinhthanh", ten: "Địa giới hành chính", icon: "fa-map-marked-alt" },
                { k: "tongiao", ten: "Tôn giáo", icon: "fa-praying-hands" },
                { k: "trangthaitaisan", ten: "Trạng thái tài sản", icon: "fa-toggle-on" }
            ]
        }
    ],
    // Danh mục: gom ở «Tất cả danh mục» (không liệt kê trong cây; vẫn tìm được bằng Ctrl+K)
    danhMuc: ["hangsanxuat", "loaichiphi", "loaihopdong", "nhacungcap", "chudautu", "loaihanghoa", "loaiphep", "loaitaisan", "donvi",
        "phongban", "chucvu", "nganhang", "loaiduan", "loaihoso", "hosomau", "lydo", "loaitaichinh", "phanloaithuchi", "taikhoanchuyen",
        "giaidoanduan", "congviectronggiaidoan", "kehoachmau", "kehoachmau_chitiet", "chucdanh", "loaihopdonglaodong", "danhhieukhenthuong",
        "hesoluong", "hinhthucdaotao", "hinhthuckhenthuong", "nhomchucdanh", "payrollallowance", "loaicongviec", "loaitaikhoan"],   // 12/12: Loại tài khoản quản lý ở Danh mục dùng chung
    // Trùng / thừa (kế hoạch mục 3.3): ẩn khỏi bố cục mới, vẫn tìm được bằng Ctrl+K
    an: ["home"]   // 06/12: /Home «Tổng quan» trùng Trang chủ «/»; «thongkebaocaocongvieccanhan» thôi ẩn (là mục có quyền thật trên PROD)
};
