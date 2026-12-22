namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos
{
    /// <summary>
    /// 04/12/2026 — dòng danh sách màn Nhân sự (sp_THONGTINNHANSU_GetListPaging): thêm phòng ban / nhóm «Thời vụ · Đã nghỉ» theo dự án.
    /// Lớp con riêng để không đổi MODELThongTinNhanSu (còn dùng cho sp_THONGTINNHANSUCHINHLY_GetListPaging không có các cột này).
    /// </summary>
    public class MODELThongTinNhanSuDs : MODELThongTinNhanSu
    {
        public string? TenPhongBanHT { get; set; }
        /// <summary>«Thời vụ» (không phòng ban, đang làm) · «Đã nghỉ» (không phòng ban, đã nghỉ) · null (có phòng ban).</summary>
        public string? NhomKhongPB { get; set; }
        /// <summary>Tên dự án hiển thị đầu tiên (đang tham gia; đã nghỉ thì dự án gần nhất).</summary>
        public string? DuAnHienThi { get; set; }
        public int SoDuAn { get; set; }
        /// <summary>Tên phòng ban, hoặc «Thời vụ · dự án (+n)» / «Đã nghỉ · dự án (+n)».</summary>
        public string? PhongBanHienThi { get; set; }
        /// <summary>08/12/2026 — tài khoản đăng nhập gắn với nhân sự (TAIKHOAN.UserName theo NhanSuId); null nếu chưa có. Hiện dưới mỗi tên.</summary>
        public string? TaiKhoan { get; set; }
    }
}
