using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class HR_KHAUTRU_GIACANH
{
    public Guid Id { get; set; }

    public Guid NhanSuId { get; set; }

    public int Nam { get; set; }

    public int Thang { get; set; }

    public decimal GiamTruBanThan { get; set; }

    public int SoNguoiPhuThuoc { get; set; }

    public decimal GiamTruNguoiPhuThuoc { get; set; }

    public decimal GiamTruKhac { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public virtual THONGTINNHANSU NhanSu { get; set; } = null!;
}
