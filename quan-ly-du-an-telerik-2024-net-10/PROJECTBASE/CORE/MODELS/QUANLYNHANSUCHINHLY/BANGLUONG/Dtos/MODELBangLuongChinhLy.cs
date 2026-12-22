using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos
{
    public class MODELBangLuongChinhLy: MODELBase
    {
        public Guid? NhanSuId { get; set; }
        public string? MaNhanSu { get; set; }
        public string? STT { get; set; }
        public string? HoTen { get; set; }
        public string? MaNoiLamViec { get; set; }
        public string? TongGioCongThuong { get; set; }
        public string? TongGioCongOT { get; set; }
        public string? TongGioCong { get; set; }
        public string? DonGiaTrungBinh { get; set; }
        public double? ThanhTien { get; set; }
        public string? GhiChu { get; set; }
        public bool IsDieuChinh { get; set; } = true;
        // 06/12: tháng đã chốt → ThanhTien = số đã lưu; kèm số tính lại theo công hiện tại + cờ lệch (sp_BANGLUONGCHINHLY_GetListPaging)
        public double? ThanhTienTinhLai { get; set; }
        public bool? DaChot { get; set; }
        public bool? LechTinhLai { get; set; }
        public string? LyDoChot { get; set; }
        // 07/12: dòng «Chưa gán nơi làm việc» của dự án · tháng đã chi theo danh sách chi trả thời vụ (HR_THOIVU_CHITRA) → chỉ đối chiếu, không vào chuyển khoản
        public bool? DaChiDanhSach { get; set; }
    }

    public class LuongDieuChinhRequest
    {
        // 09/12: điều chỉnh tay Thành tiền trên Bảng tiền công dự án — khoá theo DuAn + NoiLamViec + NhanSu + Nam + Thang
        public Guid? DuAnId { get; set; }
        public Guid? NoiLamViecId { get; set; }
        public Guid? NhanSuId { get; set; }
        public int Nam { get; set; }
        public int Thang { get; set; }
        public string TenChiTieu { get; set; } = "ThanhTien";
        public decimal? GiaTriGoc { get; set; }
        public decimal? GiaTriDieuChinh { get; set; }
        public string LyDo { get; set; }
    }

    // 09/12: import Excel điều chỉnh Thành tiền (FE parse Aspose → gửi danh sách dòng)
    public class LuongDieuChinhImportRequest
    {
        public Guid? DuAnId { get; set; }
        public Guid? NoiLamViecId { get; set; }
        public DateTime? Thang { get; set; }
        public List<LuongDieuChinhImportRow> Rows { get; set; } = new List<LuongDieuChinhImportRow>();
    }

    public class LuongDieuChinhImportRow
    {
        public string MaNhanSu { get; set; }
        public double? GiaTri { get; set; }
        public string LyDo { get; set; }
    }

    // Kết quả chung cho các SP điều chỉnh (map theo cột có trong resultset của từng SP)
    public class MODELLuongDieuChinh
    {
        public Guid? Id { get; set; }
        public int? SoDong { get; set; }
        public Guid? NhanSuId { get; set; }
        public decimal? GiaTriGoc { get; set; }
        public decimal? GiaTriMoi { get; set; }
        public string? LyDo { get; set; }
        public string? NguoiSua { get; set; }
        public DateTime? NgaySua { get; set; }
        public int? SoLan { get; set; }
    }
}
