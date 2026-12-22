using MODELS.BASE;

namespace MODELS.DUAN.THONGKEKETQUACONGVIEC.Dtos;
public class MODELThongKeKetQuaCongViec : MODELBase
{
	public Guid Id { get; set; }
    public string NguoiThucHien { get; set; } = string.Empty;
    public double SoLuongNhanVien { get; set; } = 0;
    public double Thang1 { get; set; } = 0;
    public double Thang2 { get; set; } = 0;
    public double Thang3 { get; set; } = 0;
    public double Thang4 { get; set; } = 0;
    public double Thang5 { get; set; } = 0;
    public double Thang6 { get; set; } = 0;
    public double Thang7 { get; set; } = 0;
    public double Thang8 { get; set; } = 0;
    public double Thang9 { get; set; } = 0;
    public double Thang10 { get; set; } = 0;
    public double Thang11 { get; set; } = 0;
    public double Thang12 { get; set; } = 0;
    public double TongSoGioNam { get; set; } = 0;
}
public class MODELThongKeKetQuaCongViecDuAn : MODELBase
{
    public Guid Id { get; set; }
    public string NguoiThucHien { get; set; } = string.Empty;
    
    public string MaDuAn { get; set; } = string.Empty;
	public string TenDuAn { get; set; } = string.Empty;
	public string DanhsachNguoi { get; set; } = string.Empty;
	public double SoLuongNhanVien { get; set; } = 0;
	public double TongGioNguoiMax { get; set; } = 0;
	public double Thang1 { get; set; } = 0;
    public double Thang2 { get; set; } = 0;
    public double Thang3 { get; set; } = 0;
    public double Thang4 { get; set; } = 0;
    public double Thang5 { get; set; } = 0;
    public double Thang6 { get; set; } = 0;
    public double Thang7 { get; set; } = 0;
    public double Thang8 { get; set; } = 0;
    public double Thang9 { get; set; } = 0;
    public double Thang10 { get; set; } = 0;
    public double Thang11 { get; set; } = 0;
    public double Thang12 { get; set; } = 0;
    public double TongSoGioNam { get; set; } = 0;
    
}
public class MODELThongKeKetQuaCongViecTuan : MODELBase
{
    public Guid Id { get; set; }
    public string NguoiThucHien { get; set; } = string.Empty;
    public double SoLuongNhanVien { get; set; } = 0;
    public double Tuan1 { get; set; } = 0;
    public double Tuan2 { get; set; } = 0;
    public double Tuan3 { get; set; } = 0;
    public double Tuan4 { get; set; } = 0;
    
}

