using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DUAN_CONGVIEC_DANHGIum
{
    public Guid CongViecId { get; set; }

    public decimal? KKho { get; set; }

    public bool? IsBaoVuong { get; set; }

    public DateTime? NgayBaoVuong { get; set; }

    public DateTime? NgayNop { get; set; }

    public decimal? DieuChinhQL { get; set; }

    public string? LyDoDieuChinh { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? TaiKhoanId { get; set; }

    public DateTime? NgayNopTinh { get; set; }

    public DateTime? NgayHoanThanhDG { get; set; }

    public double? Hdm { get; set; }

    public double? Htt { get; set; }

    public double? HttTinh { get; set; }

    public double? W1 { get; set; }

    public double? W2 { get; set; }

    public double? Base { get; set; }

    public int? SoLoiNang { get; set; }

    public int? SoLoiTB { get; set; }

    public int? SoLoiNhe { get; set; }

    public int? SoLanTraVe { get; set; }

    public int? SoNgayTre { get; set; }

    public bool? IsSom { get; set; }

    public decimal? KTienDo { get; set; }

    public decimal? KChatLuong { get; set; }

    public double? Hhq { get; set; }

    public Guid? CauHinhId { get; set; }

    public bool IsKhoa { get; set; }

    public DateTime? NgayKhoa { get; set; }

    public DateTime? NgayTinh { get; set; }

    public string? NguoiTinh { get; set; }

    public Guid? NguoiDuyetHTId { get; set; }

    public string? NguonDuyetHT { get; set; }

    public bool? IsSaiThamQuyen { get; set; }

    public bool? IsXacNhanThamQuyen { get; set; }

    public string? NguoiXacNhanTQ { get; set; }

    public DateTime? NgayXacNhanTQ { get; set; }

    public decimal? KKhoDeXuat { get; set; }

    public string? LyDoDeXuatKKho { get; set; }

    public DateTime? NgayDeXuatKKho { get; set; }

    public Guid? NguoiChotKKho { get; set; }

    public DateTime? NgayChotKKho { get; set; }

    public string? NoiDungBaoVuong { get; set; }

    public Guid? NguoiDieuChinhQL { get; set; }

    public DateTime? NgayDieuChinhQL { get; set; }
}
