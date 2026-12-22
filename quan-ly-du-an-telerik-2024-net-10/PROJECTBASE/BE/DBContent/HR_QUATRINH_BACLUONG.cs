using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_QUATRINH_BACLUONG
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public DateOnly TuNgay { get; set; }

    public DateOnly? DenNgay { get; set; }

    public int BacLuong { get; set; }

    public decimal HeSoLuong { get; set; }

    public decimal? MucLuongCoSo { get; set; }

    public decimal? MucLuongApDung { get; set; }

    public int LoaiDieuChinh { get; set; }

    public string? LyDo { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? CongThucLuongId { get; set; }

    public int? LoaiCongThuc { get; set; }

    public string? TenCongThuc { get; set; }

    public string? BacLuongText { get; set; }

    public int? BacSo { get; set; }

    public int? TongBac { get; set; }

    public Guid? BacLuongId { get; set; }

    public Guid? NgachLuongId { get; set; }

    public Guid? ThangBangLuongVTVLId { get; set; }

    public DateOnly? NgayDuKienTangBac { get; set; }

    public bool TuDongTang { get; set; }

    public int TrangThai { get; set; }

    public Guid? ChucVuId { get; set; }

    public virtual DM_CHUCVU? ChucVu { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
