namespace MODELS.DUAN.QUYTRINHDONG.Dtos;

public class MODELQuyTrinhDong
{
    public Guid Id { get; set; }
    public Guid DuAnId { get; set; }
    public Guid? LoaiCongViecId { get; set; }
    public string Ma { get; set; } = "";
    public string Ten { get; set; } = "";
    public int PhienBan { get; set; }
    public string TrangThai { get; set; } = "";
    public DateTime HieuLuc { get; set; }
    public bool Khoa { get; set; }
    public bool TuChot { get; set; }
    public string CapJson { get; set; } = "[]";
    public Guid? GocId { get; set; }
    public Guid NguoiTao { get; set; }
    public DateTime NgayTao { get; set; }
    public Guid? NguoiDuyet { get; set; }
    public DateTime? NgayDuyet { get; set; }
    public string? LyDo { get; set; }
    public int DangXuLy { get; set; }
    public int DaDong { get; set; }
}

public class MODELQuyTrinhDongNhatKy
{
    public Guid PhienBanId { get; set; }
    public Guid NguoiId { get; set; }
    public string Lenh { get; set; } = "";
    public DateTime ThoiDiem { get; set; }
    public string ChiTiet { get; set; } = "";
}

public class MODELQuyTrinhDongLuaChon
{
    public Guid Id { get; set; }
    public string Ten { get; set; } = "";
}
