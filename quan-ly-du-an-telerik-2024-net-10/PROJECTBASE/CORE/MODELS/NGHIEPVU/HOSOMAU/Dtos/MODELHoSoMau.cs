namespace MODELS.NGHIEPVU.HOSOMAU.Dtos;
public class MODELHoSoMau : MODELBase
{
    public Guid Id { get; set; }
    public Guid LoaiHoSoId { get; set; }
    public string? LoaiHoSo { get; set; } = string.Empty;
    public int SoLuongBieuMau { get; set; }

    public List<MODELHoSoMau_BieuMau> ListTepDinhKem { get; set; } = [];
}

/// <summary>Hồ sơ mẫu: tự định nghĩa hoặc trích từ hồ sơ của dự án</summary>
public class MODELMauHoSo
{
    public Guid? Id { get; set; }
    public Guid LoaiHoSoId { get; set; }
    public string Ten { get; set; } = "";
    public int SoDuAn { get; set; }
    public List<MODELMauGiayTo> GiayTo { get; set; } = new();
}

public class MODELMauGiayTo
{
    public Guid? Id { get; set; }
    public string Ten { get; set; } = "";
    public string? TenTep { get; set; }
    public string? Url { get; set; }
    /// <summary>Thư mục tạm của tệp mẫu mới tải lên (chỉ khi lưu)</summary>
    public string? FolderUpload { get; set; }
    /// <summary>Lấy tệp này của hồ sơ dự án làm tệp mẫu (chỉ khi lưu)</summary>
    public Guid? TuTepId { get; set; }
    /// <summary>Bỏ tệp mẫu đang có (chỉ khi lưu)</summary>
    public bool BoTep { get; set; }
    /// <summary>05/12/2026: phiên bản tệp hiện tại (= số bản cũ + 1; 0 khi chưa có tệp) và số bản cũ đã lưu (phase33c)</summary>
    public int PhienBan { get; set; }
    public int SoBanCu { get; set; }
    /// <summary>05/12/2026: ghi chú cho lần thay/bỏ tệp (vd «cập nhật theo TT mới») — lưu vào lý do của phiên bản cũ (chỉ khi lưu)</summary>
    public string? GhiChuPhienBan { get; set; }
}

/// <summary>05/12/2026: một phiên bản tệp của giấy tờ trong hồ sơ mẫu (bản hiện tại hoặc bản cũ)</summary>
public class MODELBmPhienBan
{
    public int PhienBan { get; set; }
    public bool HienTai { get; set; }
    public string? TenTep { get; set; }
    public string? Url { get; set; }
    public double? DoLon { get; set; }
    public string? TenGiayTo { get; set; }
    /// <summary>Bản cũ: lý do bị thay («Thay tệp», «Bỏ tệp», «Khôi phục v2»)</summary>
    public string? LyDo { get; set; }
    /// <summary>Bản cũ: lúc bị thay / người thay. Bản hiện tại: lần sửa hồ sơ mẫu gần nhất</summary>
    public DateTime? Ngay { get; set; }
    public string? Nguoi { get; set; }
}

public class KhoiPhucPhienBanRequest
{
    public Guid BieuMauId { get; set; }
    public int PhienBan { get; set; }
}

public class MODELDsMauHoSo
{
    public bool Sua { get; set; }
    public List<MODELMauHoSo> Mau { get; set; } = new();
    /// <summary>Mẫu gợi ý của hệ thống chưa có trong danh mục</summary>
    public List<MODELMauHoSo> GoiY { get; set; } = new();
}

public class TaoMauGoiYRequest
{
    public List<string> Ten { get; set; } = new();
}
