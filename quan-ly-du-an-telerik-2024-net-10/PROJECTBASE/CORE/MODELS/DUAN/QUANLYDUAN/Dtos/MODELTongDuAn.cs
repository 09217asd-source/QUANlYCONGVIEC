namespace MODELS.DUAN.QUANLYDUAN.Dtos;

public class MODELTongDuAn
{
    public Guid? KeHoachMauId { get; set; }
    public string? GiaiDoan { get; set; }
    public int SoLuong { get; set; }
    public Guid? GiaiDoanId { get; set; }
}
public class MODELTrangThaiBuocDuAn
{
    public Guid Id { get; set; }

    public string TenGoi { get; set; }
    public string Ma { get; set; }
    public int? Count { get; set; } = 0;

}
public class MODELDuAn : MODELBase
{
    public Guid Id { get; set; }
    public Guid? KeHoachMauId { get; set; }
    public Guid GiaiDoanId { get; set; }
    
    public string? MaDuAn { get; set; } = string.Empty;
    public string? TenDuAn { get; set; } = string.Empty;
    public string? ChuDauTu { get; set; } = string.Empty;

    public string? TenTrangThai { get; set; } = string.Empty;
    public DateTime DuKienDenNgay { get; set; }
    public double? TongGioCongHoanThanh { get; set; }
    public double? TongGioCong { get; set; }
    public double? TyLeHoanThanh { get; set; }
    public int? CountUsers { get; set; } = 0;
    public int? CountViecHT { get; set; } = 0;
    public int? CountFiles { get; set; } = 0;




}