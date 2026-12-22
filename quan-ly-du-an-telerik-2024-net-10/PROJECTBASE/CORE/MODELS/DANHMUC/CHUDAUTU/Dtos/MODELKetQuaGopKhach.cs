namespace MODELS.DANHMUC.CHUDAUTU.Dtos
{
    // Phase 21 (30/11/2026): kết quả sp_KH_GopKhachHang
    public class MODELKetQuaGopKhach { public int SoThamChieu { get; set; } }
    // Phase 21b: logo / tên đơn vị hiển thị (DM_CHUDAUTU_LOGO, sp_KH_Logo_*)
    public class MODELKhachLogo { public Guid Id { get; set; } public string? TenToChuc { get; set; } public string? Logo { get; set; } public string? TenVietTat { get; set; } }
    public class MODELKhachLogoLuu { public int SoDong { get; set; } }
    public class KhachLogoListRequest { public string? Ids { get; set; } }
    // Phase 21b: khách + logo theo dự án (thẻ dự án)
    public class MODELKhachLogoDuAn { public Guid DuAnId { get; set; } public Guid ChuDauTuId { get; set; } public string? TenToChuc { get; set; } public string? Logo { get; set; } public string? TenVietTat { get; set; } }
    public class KhachLogoLuuRequest { public Guid Id { get; set; } public string? Logo { get; set; } public string? TenVietTat { get; set; } public bool XoaLogo { get; set; } }
}
