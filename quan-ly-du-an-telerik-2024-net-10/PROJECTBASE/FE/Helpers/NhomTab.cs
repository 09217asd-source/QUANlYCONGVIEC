using System;
using System.Collections.Generic;
using System.Linq;

namespace FE.Helpers
{
    // 07/12/2026 — «Chức năng nào cùng tính chất thì cho vào cùng một view theo tab và cho phân quyền từng tab» (chủ dự án).
    // Mỗi nhóm = các màn cùng nghiệp vụ; màn đầu là view chính. Mỗi tab = MỘT màn gốc giữ nguyên quyền riêng của nó
    // (SYS_MENU / PHANQUYEN theo ControllerName — phân quyền từng tab ngay ở ma trận /VaiTro, KHÔNG tạo quyền mới).
    //  - FE: site.js (SB_NHOM_TK + sbTabNhom) vẽ thanh tab, chỉ hiện tab người dùng có quyền Xem (/Home/QuyenXem); BE vẫn kiểm từng màn.
    //  - Menu trái (LeftMenuViewComponent): trong cùng một nhóm menu, các mục thuộc một nhóm tab gộp thành MỘT mục (màn đầu tiên được phép, tên nhóm).
    // Moi = true: nhóm mới, phát sang JS (window.SB_NHOM_TK_THEM). Moi = false: nhóm đã khai trong site.js, ở đây chỉ để gộp menu.
    public static class NhomTab
    {
        public record Tab(string Ma, string Ten, string Icon, string Url, string[] Quyen);
        public record Nhom(string Ma, string Ten, bool Moi, Tab[] Tabs);

        static Tab T(string ma, string ten, string icon, string url, params string[] quyen) => new(ma, ten, icon, url, quyen);

        public static readonly Nhom[] DanhSach =
        {
            new("tamung", "Tạm ứng – Thanh toán", true, new[] {
                T("tam-ung", "Tạm ứng", "hand-holding-usd", "/QuanLyTamUng/Index", "quanlytamungcontroller"),
                T("tt-tam-ung", "Thanh toán tạm ứng", "file-invoice-dollar", "/QuanLyThanhToanTamUng/Index", "quanlythanhtoantamungcontroller"),
                T("de-nghi-tt", "Đề nghị thanh toán", "file-signature", "/QuanLyDeNghiThanhToan/Index", "quanlydenghithanhtoancontroller") }),
            new("thuchi", "Thu – Chi – Chứng từ", true, new[] {
                T("thu", "Quản lý thu", "arrow-circle-down", "/QuanLyThu/Index", "quanlythucontroller"),
                // 16/12/2026 (chủ dự án «tab trùng thì bỏ»): bỏ tab nhóm «Theo dõi thu» — cùng sổ /QuanLyThu/TheoDoiThu đã nằm trong
                // Quản lý thu › «Công nợ phải thu» › «Sổ theo dõi thu & hồ sơ lưu» (dữ liệu cần quyền Quản lý thu). Mã tab trùng hash
                // #theo-doi-thu của tab con nên liên kết /QuanLyThu/Index#theo-doi-thu mở nhầm sổ cũ. Đường dẫn cũ vẫn tự chuyển về tab con.
                T("chi", "Quản lý chi", "arrow-circle-up", "/QuanLyChi/Index", "quanlychicontroller"),
                T("chung-tu", "Chứng từ", "file-invoice", "/QuanLyChungTu/Index", "quanlychungtucontroller") }),
            new("chamcongcn", "Chấm công cá nhân", true, new[] {
                T("du-lieu-cc", "Dữ liệu chấm công", "fingerprint", "/DuLieuChamCong/Index", "dulieuchamcongcontroller"),
                T("hien-truong", "Chấm công hiện trường", "map-marker-alt", "/ChamCongTaiHienTruong/Index", "chamcongtaihientruongcontroller"),
                T("tai-nha", "Làm việc tại nhà", "laptop-house", "/LamViecTaiNha/Index", "lamviectainhacontroller"),
                T("nghi-phep", "Nghỉ phép", "umbrella-beach", "/NghiPhep/Index", "nghiphepcontroller") }),
            new("qlchamcong", "Quản lý chấm công – ngày công", true, new[] {
                T("bang-cc", "Quản lý chấm công", "calendar-check", "/QuanLyChamCong/Index", "quanlychamcongcontroller"),
                T("ngay-cong", "Quản lý ngày công", "calendar-day", "/NhanSuNgayLamViec/Index", "nhansungaylamvieccontroller") }),
            new("khenthuong", "Khen thưởng – Đào tạo", true, new[] {
                T("ktkl", "Khen thưởng – Kỷ luật", "award", "/KhenThuongKyLuat/Index", "khenthuongkyluatcontroller"),
                T("dao-tao", "Đào tạo – bồi dưỡng", "graduation-cap", "/QuyetDinhDaoTaoBoiDuong/Index", "quyetdinhdaotaoboiduongcontroller") }),
            new("dsduan", "Theo dõi dự án", true, new[] {
                T("theo-doi", "Theo dõi dự án", "project-diagram", "/QuanLyDuAn/Index", "quanlyduancontroller"),
                T("qua-han", "Dự án quá hạn", "hourglass-end", "/QuanLyDuAn_QuaHan/Index", "quanlyduan_quahancontroller") }),
            new("hosoduan", "Hồ sơ dự án", true, new[] {
                T("ho-so", "Hồ sơ dự án", "folder-open", "/HoSoDuAn/Index", "hosoduancontroller"),
                T("ho-so-mau", "Hồ sơ mẫu", "copy", "/HoSoMau/Index", "hosomaucontroller") }),
            new("vanban", "Văn bản đến – đi", true, new[] {
                T("den", "Văn bản đến", "inbox", "/QuanLyVanBanDen/Index", "quanlyvanbandencontroller"),
                T("di", "Văn bản đi", "paper-plane", "/QuanLyVanBanDi/Index", "quanlyvanbandicontroller") }),
            new("taisan", "Tài sản", true, new[] {
                T("thong-tin", "Thông tin tài sản", "boxes", "/ThongTinTaiSan/Index", "thongtintaisancontroller"),
                T("dang-quan-ly", "Đang quản lý", "clipboard-check", "/TaiSanDangQuanLy/Index", "taisandangquanlycontroller"),
                T("can-xu-ly", "Cần xử lý", "tools", "/TaiSanCanXuLy/Index", "taisancanxulycontroller") }),
            new("banhang", "Bán hàng – Kho", true, new[] {
                T("ban-hang", "Bán hàng", "cash-register", "/BanHang/Index", "banhangcontroller"),
                T("phieu-nhap", "Phiếu nhập", "dolly", "/PhieuNhap/Index", "phieunhapcontroller"),
                T("ton-kho", "Xuất nhập tồn", "warehouse", "/XuatNhapTonKho/Index", "xuatnhaptonkhocontroller") }),
            new("hanghoa", "Hàng hoá – Nhà cung cấp", true, new[] {
                T("hang-hoa", "Hàng hoá", "box", "/HangHoa/Index", "hanghoacontroller"),
                T("ncc", "Nhà cung cấp", "truck", "/NhaCungCap/Index", "nhacungcapcontroller"),
                T("hang-sx", "Hãng sản xuất", "industry", "/HangSanXuat/Index", "hangsanxuatcontroller") }),
            // «Tài khoản – Vai trò» KHÔNG gom: màn Vai trò đã có thanh tab riêng (sbTabThem 5 tab) trên cùng khung section.content → hai thanh đè nhau
            new("nhatky", "Nhật ký – Theo dõi sử dụng", true, new[] {
                T("nhat-ky", "Nhật ký", "history", "/NhatKy/Index", "nhatkycontroller"),
                T("su-dung", "Theo dõi sử dụng", "chart-bar", "/NhatKy/TheoDoiSuDung", "nhatky_theodoisudungcontroller") }),
            // Nhóm thống kê đã khai trong site.js (SB_NHOM_TK) — ở đây chỉ để gộp mục menu cùng nhóm
            new("giocong", "Thống kê giờ công", false, new[] {
                T("gio-nv", "", "", "/ThongKeSoGioCong/Index"), T("theo-du-an", "", "", "/ThongKeSoGioCongTheoDuAn/Index"),
                T("nv-du-an", "", "", "/SoGioCongNhanVienSoVoiDuAn/Index"), T("so-sanh", "", "", "/ThongKeViec/Index"), T("ot", "", "", "/ThongKeCongViecOT/Index") }),
            new("ketqua", "Kết quả công việc", false, new[] {
                T("ca-nhan", "", "", "/ThongKeKetQuaCongViec/Index"), T("du-an", "", "", "/ThongKeKetQuaCongViecDuan/Index") }),
            new("baocaocv", "Báo cáo công việc", false, new[] {
                T("ca-nhan", "", "", "/ThongKeBaoCaoCongViecCaNhan/Index"), T("nhan-su", "", "", "/BaoCaoNhanSuCongViec/Index") }),
        };

        /// <summary>Đường dẫn chuẩn: chữ thường, bỏ «/index» cuối, bỏ query/hash (như sbDuongChuan ở site.js)</summary>
        public static string Chuan(string? url)
        {
            var u = (url ?? "").Split('?', '#')[0].Trim().ToLowerInvariant().TrimEnd('/');
            if (u.EndsWith("/index")) u = u[..^6];
            if (!u.StartsWith("/")) u = "/" + u;
            return u;
        }

        /// <summary>Nhóm mới cho JS: { ma: [[ma, ten, icon, url, [quyen]], ...] } — cùng dạng SB_NHOM_TK</summary>
        public static Dictionary<string, object[][]> ChoJs() => DanhSach.Where(n => n.Moi)
            .ToDictionary(n => n.Ma, n => n.Tabs.Select(t => new object[] { t.Ma, t.Ten, t.Icon, t.Url, t.Quyen }).ToArray());

        /// <summary>Tên nhóm cho thanh tab (tab đầu không đổi tên; dùng cho menu gộp)</summary>
        public static Dictionary<string, string> TenNhom() => DanhSach.ToDictionary(n => n.Ma, n => n.Ten);
    }
}
