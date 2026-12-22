using FE.Helpers;
using Microsoft.AspNetCore.Mvc;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    /// <summary>
    /// 12/12/2026 — «Danh mục dùng chung» (Quản trị hệ thống › 03): màn gốc gom mọi danh mục, mã định danh và dữ liệu chuẩn.
    /// Chủ dự án: tách khỏi HomeController (/Home/DanhMuc cũ chuyển hướng về đây), đặt trong FE/Controllers/DANHMUC cho đồng bộ.
    /// Quyền: SYS_MENU danhmucdungchungcontroller — mặc định chỉ vai trò admin (danhmuc_dungchung_controller_tochuc_12-12.sql); admin luôn vào được.
    /// Từng danh mục giữ màn gốc + quyền riêng: trang này chỉ liệt kê danh mục người dùng được quản lý (Xem + Thêm/Sửa/Xoá) và mở nhúng.
    /// </summary>
    public partial class DanhMucDungChungController : BaseController<DanhMucDungChungController>
    {
        private readonly ICacheService _cacheService = new InMemoryCache();

        public sealed record MucDanhMuc(string Nhom, string Ma, string Ten, string MoTa, string Url, string Icon, string? BoMay = null);   // BoMay: quyền «t s x» khi danh mục chạy bằng bộ máy chung

        // đợt 6: danh mục không có controller riêng → quyền theo màn nghiệp vụ (phải khớp BE DanhMucChungController.QUYEN_THEO); không có trang riêng
        public static readonly Dictionary<string, string> QUYEN_THEO = new(StringComparer.OrdinalIgnoreCase)
        {
            ["TrinhDoChuyenMon"] = "ThongTinNhanSu", ["TinhTrangHonNhan"] = "ThongTinNhanSu", ["QuanLyNhaNuoc"] = "ThongTinNhanSu",
            // đợt 7
            ["KyNang"] = "ThongTinNhanSu", ["LoaiVanBan"] = "QuanLyVanBan", ["LoaiXuLy"] = "TaiSanCanXuLy",
            ["GiaiDoanCoHoi"] = "QuanLyDuAn_CoHoi", ["TyGia"] = "QuanLyChi", ["NguonChi"] = "QuanLyChi",
            // đợt 8
            ["NgachLuong"] = "PayrollConfig", ["NgayNghiLe"] = "PayrollConfig",
            ["DoUuTienYeuCau"] = "DanhMucDungChung", ["TinhTrangYeuCau"] = "DanhMucDungChung", ["LoaiLuanChuyen"] = "DanhMucDungChung",
            // đợt 9
            ["DuAnVaiTro"] = "QuanLyDuAn", ["ChinhSachNgayCong"] = "PayrollConfig",
            ["TrangThaiDuAn"] = "DanhMucDungChung", ["TrangThaiCongViec"] = "DanhMucDungChung", ["LoaiPhieuTaiChinh"] = "DanhMucDungChung",
            ["VaiTroDuyetPhieu"] = "DanhMucDungChung", ["LoaiChungTu"] = "DanhMucDungChung",
            ["MucLuongCoSo"] = "PayrollConfig",   // đợt 10
            ["LyDoVuotGio"] = "KeToan_DinhMucChiPhi"   // 13/12 quản trị chi phí Đợt 3
        };

        // Nhóm hiển thị theo thứ tự này; biểu tượng FA5
        public static readonly (string Ten, string Icon)[] NHOM =
        {
            ("Cơ cấu tổ chức", "sitemap"), ("Nhân sự", "user-friends"), ("Địa giới – hành chính", "map-marked-alt"),
            ("Dự án, công việc", "project-diagram"), ("Tài chính", "coins"), ("Hàng hoá, tài sản", "boxes"),
            ("Mã định danh – dữ liệu chuẩn", "barcode")
        };

        // (Nhóm, Controller, Tên mặc định, Mô tả ngắn, Biểu tượng) — tên lấy theo menu người dùng nếu có
        private static readonly (string Nhom, string Controller, string Ten, string MoTa, string Icon)[] DANH_MUC =
        {
            // 12/12/2026: 5 danh mục tổ chức ẩn khỏi menu trái — quản lý tại đây
            ("Cơ cấu tổ chức", "DonVi", "Đơn vị", "Công ty, chi nhánh, đơn vị trực thuộc", "building"),
            ("Cơ cấu tổ chức", "PhongBan", "Phòng ban", "Phòng ban, bộ phận theo đơn vị", "sitemap"),
            ("Cơ cấu tổ chức", "ChucVu", "Chức vụ", "Chức vụ quản lý, thang bảng lương gắn kèm", "user-tie"),
            ("Cơ cấu tổ chức", "ChucDanh", "Chức danh", "Chức danh nghề nghiệp", "id-badge"),
            ("Cơ cấu tổ chức", "NhomChucDanh", "Nhóm chức danh", "Gom chức danh theo nhóm", "users"),
            ("Cơ cấu tổ chức", "LoaiTaiKhoan", "Loại tài khoản", "Phân loại tài khoản người dùng", "user-shield"),
            ("Nhân sự", "LoaiHopDong", "Loại hợp đồng", "Loại hợp đồng dùng chung", "file-signature"),
            ("Nhân sự", "LoaiHopDongLaoDong", "Loại hợp đồng lao động", "Thời hạn, thử việc, cộng tác…", "file-contract"),
            ("Nhân sự", "LoaiPhep", "Loại phép", "Phép năm, nghỉ bù, nghỉ việc riêng…", "umbrella-beach"),
            ("Nhân sự", "LyDo", "Lý do", "Lý do nghỉ, điều chỉnh, biến động", "comment-dots"),
            ("Nhân sự", "HeSoLuong", "Hệ số lương", "Hệ số theo bậc, ngạch", "percentage"),
            // đợt 6: danh mục hệ thống không có màn riêng — quyền theo Thông tin nhân sự (QUYEN_THEO)
            ("Nhân sự", "TrinhDoChuyenMon", "Trình độ chuyên môn", "Sơ cấp, đại học, thạc sỹ…", "user-graduate"),
            ("Nhân sự", "TinhTrangHonNhan", "Tình trạng hôn nhân", "Hồ sơ nhân sự", "ring"),
            ("Nhân sự", "QuanLyNhaNuoc", "Quản lý nhà nước", "Ngạch chuyên viên, cán sự…", "landmark"),
            ("Nhân sự", "KyNang", "Kỹ năng", "Ma trận kỹ năng nhân sự", "tools"),   // đợt 7
            // đợt 8
            ("Nhân sự", "PayrollAllowance", "Phụ cấp", "Cơm trưa, độc hại… (định mức ở màn riêng)", "hand-holding-usd"),
            ("Nhân sự", "NgachLuong", "Ngạch lương", "Khối quản lý, dự án, lập trình…", "layer-group"),
            ("Nhân sự", "NgayNghiLe", "Ngày nghỉ lễ", "Lễ, Tết theo năm — tháng đã chi khoá", "calendar-day"),
            ("Nhân sự", "LoaiLuanChuyen", "Loại luân chuyển", "Chuyển công ty, nội bộ… (chỉ sửa tên)", "exchange-alt"),
            ("Nhân sự", "ChinhSachNgayCong", "Chính sách ngày công", "Hệ số công từng thứ (chỉ sửa)", "calendar-week"),   // đợt 9
            ("Nhân sự", "MucLuongCoSo", "Mức lương cơ sở", "Theo khoảng ngày — tháng lương đã chi khoá", "money-bill-wave"),   // đợt 10
            ("Nhân sự", "CaLamViec", "Ca làm việc", "Giờ vào – ra, ca qua đêm", "clock"),
            ("Nhân sự", "HinhThucDaoTao", "Hình thức đào tạo", "Chính quy, tại chức, ngắn hạn…", "graduation-cap"),
            ("Nhân sự", "HinhThucKhenThuong", "Hình thức khen thưởng", "Bằng khen, giấy khen, tiền thưởng…", "award"),
            ("Nhân sự", "DanhHieuKhenThuong", "Danh hiệu khen thưởng", "Danh hiệu thi đua", "medal"),
            ("Nhân sự", "MoiQuanHe", "Mối quan hệ gia đình", "Cha, mẹ, vợ/chồng, con…", "user-friends"),
            ("Địa giới – hành chính", "TinhThanh", "Địa giới hành chính", "Tỉnh/Thành · Quận/Huyện · Phường/Xã", "map"),
            ("Địa giới – hành chính", "DanToc", "Dân tộc", "Danh sách dân tộc", "users"),
            ("Địa giới – hành chính", "TonGiao", "Tôn giáo", "Danh sách tôn giáo", "place-of-worship"),
            ("Địa giới – hành chính", "QuocTich", "Quốc tịch", "Danh sách quốc tịch", "flag"),
            ("Dự án, công việc", "ChuDauTu", "Khách hàng, chủ đầu tư", "Khách hàng dùng chung, chống trùng", "handshake"),
            ("Dự án, công việc", "LoaiDuAn", "Loại dự án", "Phân loại dự án", "project-diagram"),
            ("Dự án, công việc", "GiaiDoanDuAn", "Giai đoạn dự án", "Các giai đoạn thực hiện", "stream"),
            ("Dự án, công việc", "CongViecTrongGiaiDoan", "Công việc trong giai đoạn", "Đầu việc mẫu theo giai đoạn", "tasks"),
            ("Dự án, công việc", "CongViec", "Danh mục công việc", "Đơn vị đo sản lượng, cách quy đổi", "clipboard-list"),
            ("Dự án, công việc", "LoaiCongViec", "Loại công việc", "Phân loại công việc", "tags"),
            ("Dự án, công việc", "LoaiHoSo", "Loại hồ sơ", "Loại hồ sơ, tài liệu dự án", "folder-open"),
            ("Dự án, công việc", "HoSoMau", "Hồ sơ mẫu", "Bộ hồ sơ mẫu theo loại dự án", "copy"),
            ("Dự án, công việc", "KEHOACHMAU", "Kế hoạch mẫu", "Kế hoạch dựng sẵn để chép", "calendar-alt"),
            // đợt 7
            ("Dự án, công việc", "NoiLamViecChinhLy", "Nơi làm việc dự án", "Nơi chấm công, địa điểm làm việc", "map-marker-alt"),
            ("Dự án, công việc", "GiaiDoanCoHoi", "Giai đoạn cơ hội", "Các bước theo đuổi cơ hội, xác suất", "funnel-dollar"),
            ("Dự án, công việc", "LoaiVanBan", "Loại văn bản", "Văn bản đến, văn bản đi…", "envelope-open-text"),
            ("Dự án, công việc", "DoUuTienYeuCau", "Độ ưu tiên yêu cầu", "Giờ phản hồi / xử lý (chỉ sửa)", "flag"),   // đợt 8
            ("Dự án, công việc", "TinhTrangYeuCau", "Tình trạng yêu cầu", "Tên tình trạng (chỉ sửa)", "tasks"),
            ("Dự án, công việc", "DuAnVaiTro", "Vai trò dự án", "Tester, phối hợp, triển khai…", "user-tag"),   // đợt 9
            ("Dự án, công việc", "TrangThaiDuAn", "Trạng thái dự án", "Tên trạng thái (chỉ sửa)", "traffic-light"),
            ("Dự án, công việc", "TrangThaiCongViec", "Trạng thái công việc", "Tên trạng thái (chỉ sửa)", "clipboard-check"),
            ("Dự án, công việc", "LyDoVuotGio", "Lý do vượt giờ dự án", "Mã nguyên nhân khi ghi giờ vượt quỹ", "hourglass-end"),   // 13/12 quản trị chi phí Đợt 3
            ("Dự án, công việc", "DangKyLichCongTac", "Lịch công tác", "Đăng ký lịch công tác", "route"),
            ("Tài chính", "LoaiTaiChinh", "Loại tài chính", "Nhóm khoản thu – chi", "coins"),
            ("Tài chính", "LoaiChiPhi", "Loại chi phí", "Khoản mục chi phí", "receipt"),
            ("Tài chính", "PHANLOAITHUCHI", "Phân loại thu chi", "Phân loại phiếu thu – chi", "exchange-alt"),
            ("Tài chính", "QuyTrinhXuLyPhieuTaiChinh", "Quy trình xử lý phiếu tài chính", "Các bước duyệt phiếu", "random"),
            ("Tài chính", "NganHang", "Ngân hàng", "Danh sách ngân hàng", "university"),
            ("Tài chính", "TAIKHOANCHUYEN", "Tài khoản chuyển", "Tài khoản chuyển khoản công ty", "credit-card"),
            ("Tài chính", "QuanLyChungTu", "Chứng từ", "Loại chứng từ", "file-invoice"),
            ("Tài chính", "QuanLyTamUng", "Tạm ứng", "Danh mục tạm ứng", "hand-holding-usd"),
            ("Tài chính", "QuanLyThanhToanTamUng", "Thanh toán tạm ứng", "Danh mục thanh toán tạm ứng", "money-check-alt"),
            ("Tài chính", "QuanLyDeNghiThanhToan", "Đề nghị thanh toán", "Danh mục đề nghị thanh toán", "file-invoice-dollar"),
            ("Tài chính", "TaiKhoanKeToan", "Tài khoản kế toán", "Hệ thống tài khoản cha – con", "book"),   // đợt 7
            ("Tài chính", "TyGia", "Tỷ giá", "Tỷ giá ngoại tệ theo ngày", "exchange-alt"),
            ("Tài chính", "NguonChi", "Nguồn chi", "Nguồn của khoản chi", "hand-holding-usd"),
            ("Tài chính", "LoaiPhieuTaiChinh", "Loại phiếu tài chính", "Tạm ứng, đề nghị thanh toán… (chỉ sửa tên)", "file-invoice-dollar"),   // đợt 9
            ("Tài chính", "VaiTroDuyetPhieu", "Vai trò duyệt phiếu", "Trưởng phòng, kế toán, CEO… (chỉ sửa tên)", "user-check"),
            ("Tài chính", "LoaiChungTu", "Loại chứng từ", "Kế toán, thu chi nội bộ… (chỉ sửa tên)", "file-alt"),
            ("Hàng hoá, tài sản", "HangHoa", "Hàng hoá", "Hàng hoá, vật tư", "box"),
            ("Hàng hoá, tài sản", "LoaiHangHoa", "Loại hàng hoá", "Nhóm hàng hoá", "boxes"),
            ("Hàng hoá, tài sản", "DonViTinh", "Đơn vị tính", "Cái, bộ, mét, giờ…", "ruler"),
            ("Hàng hoá, tài sản", "HangSanXuat", "Hãng sản xuất", "Nhà sản xuất, thương hiệu", "industry"),
            ("Hàng hoá, tài sản", "NhaCungCap", "Nhà cung cấp", "Nhà cung cấp hàng hoá, dịch vụ", "truck"),
            ("Hàng hoá, tài sản", "LoaiTaiSan", "Loại tài sản", "Phân loại tài sản", "archive"),
            ("Hàng hoá, tài sản", "ChungLoaiTaiSan", "Chủng loại tài sản", "Chủng loại theo loại tài sản", "layer-group"),
            ("Hàng hoá, tài sản", "TrangThaiTaiSan", "Trạng thái tài sản", "Bình thường, hỏng, thanh lý…", "heartbeat"),
            ("Hàng hoá, tài sản", "QuanLyXe", "Xe", "Phương tiện của công ty", "car"),
            ("Hàng hoá, tài sản", "LoaiXuLy", "Loại xử lý tài sản", "Hỏng, thanh lý, sửa chữa…", "tools")   // đợt 7
        };

        // Mã định danh & dữ liệu chuẩn: link sâu tới màn gốc sẵn có — hiện khi có quyền màn gốc (CanGhi: cần quyền Sửa)
        private static readonly (string Controller, string Ma, string Url, string Ten, string MoTa, string Icon, bool CanGhi)[] MA_DINH_DANH =
        {
            ("ThongTinNhanSu", "MaNhanSu", "/ThongTinNhanSu#machamcong", "Mã nhân sự ↔ mã chấm công", "Quy cách mã nhân sự, mã máy chấm công", "barcode", true),
            ("ThongTinNhanSu", "ThuVienCongViec", "/ThongTinNhanSu/QuyCheKPI?tab=thuvien", "Thư viện công việc chuẩn", "Mẫu việc, giờ chuẩn, hệ số", "book", false),
            ("ViTriViecLam", "ViTriViecLam", "/ViTriViecLam", "Vị trí việc làm ↔ thang lương", "Vị trí, thang bảng lương", "briefcase", false)
        };

        public IActionResult Index()
        {
            var user = User.Identity?.Name?.Trim().ToLower() ?? "";
            var laAdmin = Common.LaToanQuyen(user);
            var quyen = GetPhanQuyen();   // nạp quyền + menu vào bộ nhớ tạm nếu chưa có
            if (!laAdmin && !quyen.IsXem) return Redirect("/Home/NoPermission");

            List<T> Doc<T>(string khoa)
            {
                var s = _cacheService.Get<string>(khoa);
                return string.IsNullOrWhiteSpace(s) ? new List<T>() : JsonConvert.DeserializeObject<List<T>>(s) ?? new List<T>();
            }
            var role = Doc<MODELPhanQuyen>(user + "_role").Where(x => x.ControllerName != null)
                .GroupBy(x => x.ControllerName, StringComparer.OrdinalIgnoreCase).ToDictionary(g => g.Key, g => g.First(), StringComparer.OrdinalIgnoreCase);
            var menu = Doc<MODELMenu>(user + "_menu").Where(x => x?.Controller != null)
                .GroupBy(x => x.Controller, StringComparer.OrdinalIgnoreCase).ToDictionary(g => g.Key, g => g.First(), StringComparer.OrdinalIgnoreCase);
            bool Co(string ctl, Func<MODELPhanQuyen, bool> dk) => laAdmin || (role.TryGetValue((QUYEN_THEO.TryGetValue(ctl, out var qt) ? qt : ctl) + "controller", out var q) && dk(q));

            var ds = new List<MucDanhMuc>();
            // như menu trái: danh mục chỉ Xem (giữ cho ô chọn) không hiện — cần thêm Thêm / Sửa / Xoá
            foreach (var x in DANH_MUC.Where(x => Co(x.Controller, q => q.IsXem && (q.IsThem || q.IsCapNhat || q.IsXoa))))
                ds.Add(new MucDanhMuc(x.Nhom, x.Controller,
                    menu.TryGetValue(x.Controller, out var m) && !string.IsNullOrWhiteSpace(m.TenGoi) ? m.TenGoi.Trim() : x.Ten,
                    x.MoTa, QUYEN_THEO.ContainsKey(x.Controller) ? "" : Url.Action("Index", TenControllerMoi.Doi(x.Controller)) ?? "/" + x.Controller, x.Icon,
                    BO_MAY.Contains(x.Controller)
                        ? (Co(x.Controller, q => q.IsThem) ? "t" : "") + (Co(x.Controller, q => q.IsCapNhat) ? "s" : "") + (Co(x.Controller, q => q.IsXoa) ? "x" : "")
                        : null));
            // Vị trí bản đồ (toạ độ mặc định công ty/khách hàng/dự án/nhà) — chỉ cần Xem Đơn vị / Khách hàng / Quản lý công việc
            if (Co("DonVi", q => q.IsXem) || Co("ChuDauTu", q => q.IsXem) || Co("QuanLyCongViec", q => q.IsXem))
                ds.Add(new MucDanhMuc("Cơ cấu tổ chức", "ViTriBanDo", "Vị trí bản đồ", "Toạ độ công ty, khách hàng, dự án", "/QuanLyCongViec/ViTriBanDo", "map-marker-alt"));
            foreach (var x in MA_DINH_DANH.Where(x => Co(x.Controller, q => q.IsXem && (!x.CanGhi || q.IsCapNhat))))
                ds.Add(new MucDanhMuc("Mã định danh – dữ liệu chuẩn", x.Ma, x.Ten, x.MoTa, x.Url, x.Icon));

            var thuTu = NHOM.Select((n, i) => (n.Ten, i)).ToDictionary(t => t.Ten, t => t.i);
            ViewBag.DanhMuc = ds.OrderBy(x => thuTu.TryGetValue(x.Nhom, out var i) ? i : 99).ToList();
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản trị hệ thống", Url = "#" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Danh mục dùng chung", Url = "#", IsActive = true }
            };
            return View("~/Views/DanhMuc/DanhMucDungChung/Index.cshtml", quyen);
        }
    }
}
