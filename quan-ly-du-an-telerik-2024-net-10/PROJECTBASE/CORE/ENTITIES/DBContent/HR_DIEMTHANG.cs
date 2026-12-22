using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class HR_DIEMTHANG
{
    public Guid Id { get; set; }

    public Guid TaiKhoanId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public Guid? CauHinhId { get; set; }

    public int? PhienBan { get; set; }

    public decimal DiemGoc { get; set; }

    public decimal DiemCong { get; set; }

    public decimal DiemTru { get; set; }

    public decimal DiemPhuLuc { get; set; }

    public decimal Diem { get; set; }

    public string? XepLoai { get; set; }

    public bool DiemLiet { get; set; }

    public int SoViecHT { get; set; }

    public decimal GioCong { get; set; }

    public decimal HeSo { get; set; }

    public decimal DiemTichLuy { get; set; }

    public string? ChiTietJson { get; set; }

    public byte TrangThai { get; set; }

    public DateOnly? HanKhieuNai { get; set; }

    public DateTime? NgayTinh { get; set; }

    public string? NguoiChot { get; set; }

    public DateTime? NgayChot { get; set; }

    public virtual ICollection<HR_DIEMTHANG_DUAN> HR_DIEMTHANG_DUANs { get; set; } = new List<HR_DIEMTHANG_DUAN>();

    public virtual ICollection<HR_DIEMTHANG_KHIEUNAI> HR_DIEMTHANG_KHIEUNAIs { get; set; } = new List<HR_DIEMTHANG_KHIEUNAI>();
}
