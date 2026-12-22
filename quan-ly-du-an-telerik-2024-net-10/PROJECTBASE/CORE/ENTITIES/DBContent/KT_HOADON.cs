using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class KT_HOADON
{
    public Guid Id { get; set; }

    public string Loai { get; set; } = null!;

    public string? MauSo { get; set; }

    public string? KyHieu { get; set; }

    public string? SoHoaDon { get; set; }

    public DateOnly? NgayLap { get; set; }

    public DateOnly? NgayKy { get; set; }

    public string? DoiTac { get; set; }

    public string? MST { get; set; }

    public Guid? DuAnId { get; set; }

    public Guid? ChuDauTuId { get; set; }

    public Guid? NhaCungCapId { get; set; }

    public string? NoiDung { get; set; }

    public decimal TienTruocThue { get; set; }

    public decimal ThueSuat { get; set; }

    public decimal TienThue { get; set; }

    public decimal TongThanhToan { get; set; }

    public string TrangThai { get; set; } = null!;

    public string? MaCQT { get; set; }

    public Guid? ChungTuGocId { get; set; }

    public string? ChungTuGocType { get; set; }

    // Kỳ dịch vụ của hóa đơn (thuê bao) → phân bổ doanh thu chưa thực hiện 3387 → 511 theo tháng (phase 11)
    public DateOnly? KyTu { get; set; }

    public DateOnly? KyDen { get; set; }

    // phase 14: nhóm doanh thu (5111/5113), TK chi phí đầu vào, không chịu thuế GTGT
    public string? NhomDoanhThu { get; set; }

    public string? TaiKhoanChiPhi { get; set; }

    public bool? KhongChiuThue { get; set; }

    public Guid? ButToanId { get; set; }

    public string? CheDo { get; set; }

    public bool IsDeleted { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime NgayTao { get; set; }

    public virtual DM_CHUDAUTU? ChuDauTu { get; set; }

    public virtual ICollection<KT_SAOKE_GIAODICH> KT_SAOKE_GIAODICHes { get; set; } = new List<KT_SAOKE_GIAODICH>();

    public virtual KT_NHOMDOANHTHU? NhomDoanhThuNavigation { get; set; }
}
