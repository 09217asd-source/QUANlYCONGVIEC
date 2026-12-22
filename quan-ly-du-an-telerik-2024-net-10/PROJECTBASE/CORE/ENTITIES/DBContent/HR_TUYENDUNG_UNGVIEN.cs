using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_TUYENDUNG_UNGVIEN
{
    public Guid Id { get; set; }

    public Guid DotId { get; set; }

    public string HoTen { get; set; } = null!;

    public string? DienThoai { get; set; }

    public string? Email { get; set; }

    public DateOnly? NgaySinh { get; set; }

    public string? NguonUngTuyen { get; set; }

    public double? KinhNghiemNam { get; set; }

    public decimal? LuongMongMuon { get; set; }

    public string? CvUrl { get; set; }

    public byte Buoc { get; set; }

    public DateTime? LichPhongVan { get; set; }

    public Guid? NguoiPhongVanId { get; set; }

    public byte? DiemPhongVan { get; set; }

    public string? NhanXet { get; set; }

    public string? LyDoLoai { get; set; }

    public DateOnly? NgayNhanViec { get; set; }

    public Guid? NhanSuId { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsDeleted { get; set; }

    public virtual HR_TUYENDUNG_DOT Dot { get; set; } = null!;

    public virtual ICollection<HR_TUYENDUNG_LICHSU> HR_TUYENDUNG_LICHSUs { get; set; } = new List<HR_TUYENDUNG_LICHSU>();
}
