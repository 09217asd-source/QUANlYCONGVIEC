namespace MODELS.TAICHINH.QUANLYTHU.Dtos;

public class MODELThongKeThuDuAn
{
    public Guid DuAnId { get; set; }
    public Guid? PhieuThuId { get; set; }
    public double GiaTriHopDong { get; set; }
    public double DaThuLuyKe { get; set; }
}

public class GetThongKeThuDuAnRequest
{
    public Guid DuAnId { get; set; }
    public Guid? PhieuThuId { get; set; }
}

/// <summary>Hợp đồng để chọn khi lập phiếu thu</summary>
public class MODELHopDongThu
{
    public Guid DuAnId { get; set; }
    public string SoHopDong { get; set; } = "";
    public string TenDuAn { get; set; } = "";
    public double ConPhaiThu { get; set; }
}

/// <summary>Số dư một tài khoản theo định khoản phiếu thu, chi đã duyệt</summary>
public class MODELSoDuTaiKhoan
{
    public string Ma { get; set; } = "";
    public string Ten { get; set; } = "";
    public decimal CuoiNgay { get; set; }
    public decimal CuoiThang { get; set; }
}

public class SoDuTaiKhoanRequest
{
    public Guid TaiKhoanId { get; set; }
    public DateTime? Ngay { get; set; }
}
