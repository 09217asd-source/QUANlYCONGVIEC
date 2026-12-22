using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid? DonViGiamSat_DonViId { get; set; }

    public int? DonViGiamSat_CachGoi { get; set; }

    public string? DonViGiamSat_HoVaTen { get; set; }

    public Guid? DonViGiamSat_ChucVuId { get; set; }

    public Guid? DonViNhaThau_DonViId { get; set; }

    public int? DonViNhaThau_CachGoi { get; set; }

    public string? DonViNhaThau_HoVaTen { get; set; }

    public Guid? DonViNhaThau_ChucVuId { get; set; }

    public DateTime? ThoiGianBatDau { get; set; }

    public DateTime? ThoiGianKetThuc { get; set; }

    public string? Tai { get; set; }

    public string? DiaChi { get; set; }

    public string? NoiDung { get; set; }

    public string? YKienKienNghi { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime NgaySua { get; set; }

    public string NguoiSua { get; set; } = null!;

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }
}
