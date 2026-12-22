namespace MODELS.LIENTHONG.Dtos;
public class MODELDataTramCan
{
    public Guid PhieuId { get; set; } = Guid.Empty;
    public Guid? KhoGiaoId { get; set; }
    public Guid? KhoNhanId { get; set; }
    public Guid? DiemChatTaiId { get; set; }
    public Guid? DiemDoTaiId { get; set; }
    public Guid? LoaiThanId { get; set; }

    public string? MaLenh { get; set; }
    public string? ThongBaoGiaoThanSo { get; set; }
    public string? BienSoXe { get; set; }
    public string? MaTramCan { get; set; }
    public double? DauNguon_KhoiLuongTong { get; set; } = 0;
    public double? DauNguon_KhoiLuongBi { get; set; } = 0;
    public double? DauNguon_KhoiLuongThan { get; set; } = 0;
    public double? CuoiNguon_KhoiLuongBi { get; set; } = 0;
    public double? CuoiNguon_KhoiLuongTong { get; set; } = 0;
    public double? CuoiNguon_KhoiLuongThan { get; set; } = 0;
}
