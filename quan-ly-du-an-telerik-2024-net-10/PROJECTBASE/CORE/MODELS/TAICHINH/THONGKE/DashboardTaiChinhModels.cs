namespace MODELS.TAICHINH.Requests
{
    public class DashboardFilterRequest
    {
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public Guid? DuAnId { get; set; }
        public Guid? GiaiDoanDuAnId { get; set; }
        public Guid? NguoiDuyetId { get; set; }
        public Guid? NguoiXacNhanId { get; set; }
        public int? TrangThaiDuyet { get; set; }
        public int? LoaiPhieuChiId { get; set; }
        public int Top { get; set; } = 10;
    }
}
namespace MODELS.TAICHINH.Dtos
{

    public class DashboardKpiDto
    {
        public int TongSoDuAn { get; set; }
        public decimal TongGiaTriHopDong { get; set; }
        public decimal TongDuToan { get; set; }
        public decimal TongChiPhiDuKien { get; set; }
        public decimal TongThu { get; set; }
        public decimal TongChi { get; set; }
        public decimal ChenhLechThuChi { get; set; }
        public int SoPhieuChiChuaDuyet { get; set; }
        public int SoPhieuThuChuaDuyet { get; set; }
        public int SoDuAnVuotDuToan { get; set; }
        public int SoDuAnQuaHan { get; set; }

        public string NguoiTamUngNhieuNhat { get; set; } = "";
        public decimal SoTienTamUngNhieuNhat { get; set; }

        public string NguoiThuHoiItNhat { get; set; } = "";
        public decimal SoTienThuHoiItNhat { get; set; }
    }

    public class ThuChiTheoThangDto
    {
        public int Nam { get; set; }
        public int Thang { get; set; }
        public decimal TongThu { get; set; }
        public decimal TongChi { get; set; }
        public decimal ChenhLech { get; set; }
    }

    public class CoCauChiPhiDto
    {
        public int LoaiPhieuChiId { get; set; }
        public string TenLoaiPhieu { get; set; } = "";
        public int SoLuongPhieu { get; set; }
        public decimal TongTien { get; set; }
    }

    public class PhuongThucThanhToanDto
    {
        public string Nhom { get; set; } = "";
        public decimal TienMat { get; set; }
        public decimal ChuyenKhoan { get; set; }
        public decimal TongTien { get; set; }
    }

    public class PortfolioDuAnDto
    {
        public Guid Id { get; set; }
        public string MaDuAn { get; set; } = "";
        public string TenDuAn { get; set; } = "";
        public string ChuDauTu { get; set; } = "";
        public string TenGiaiDoan { get; set; } = "";
        public DateTime? ThoiGianBatDau { get; set; }
        public DateTime? ThoiGianKetThuc { get; set; }
        public decimal TienDo { get; set; }
        public decimal GiaTriHD { get; set; }
        public decimal TongDuToan { get; set; }
        public decimal ChiPhiHoSoDuKien { get; set; }
        public decimal ChiPhiTrienKhaiDuKien { get; set; }
        public decimal ChiPhiCodeDuKien { get; set; }
        public decimal TongThuThucTe { get; set; }
        public decimal TongChiThucTe { get; set; }
        public decimal LoiNhuanTamTinh { get; set; }
        public decimal TyLeChiTrenDuToan { get; set; }
        public string MucDoCanhBao { get; set; } = "";
    }

    public class PhieuChoDuyetDto
    {
        public string LoaiBang { get; set; } = "";
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public string MaDuAn { get; set; } = "";
        public string TenDuAn { get; set; } = "";
        public string SoPhieu { get; set; } = "";
        public DateTime? NgayPhieu { get; set; }
        public decimal SoTien { get; set; }
        public string NoiDung { get; set; } = "";
        public Guid? NguoiLienQuanId { get; set; }
        public string TenNguoiLienQuan { get; set; } = "";
        public bool IsDuyet { get; set; }
    }

    public class NhanSuTaiChinhDto
    {
        public Guid? Id { get; set; }
        public string UserName { get; set; } = "";
        public string HoLot { get; set; } = "";
        public string Ten { get; set; } = "";
        public string VaiTro { get; set; } = "";
        public int SoPhieu { get; set; }
        public decimal TongTien { get; set; }
    }

    public class CanhBaoDto
    {
        public Guid DuAnId { get; set; }
        public string MaDuAn { get; set; } = "";
        public string TenDuAn { get; set; } = "";
        public string TenGiaiDoan { get; set; } = "";
        public decimal TongDuToan { get; set; }
        public decimal TongThu { get; set; }
        public decimal TongChi { get; set; }
        public decimal TienDo { get; set; }
        public DateTime? ThoiGianKetThuc { get; set; }
        public string NoiDungCanhBao { get; set; } = "";
    }

    public class LookupItemDto
    {
        public Guid Id { get; set; }
        public string Text { get; set; } = "";
    }

}