using System;

namespace ENTITIES.DBContent;

// QLDA - thực thể keyless map VIEW vw_DUAN_TAICHINH (tổng hợp tài chính/tiến độ/rủi ro theo dự án).
// Khớp DOCUMENTS/DuAn/phase6_dashboard_view.sql. Chỉ đọc (view), cấu hình HasNoKey().ToView(...).
public partial class VW_DUAN_TAICHINH
{
    public Guid DuAnId { get; set; }

    public string? MaDuAn { get; set; }

    public string? TenDuAn { get; set; }

    public string? ChuDauTu { get; set; }

    public double? GiaTriHD { get; set; }

    public double? TongDuToan { get; set; }

    public double? TienDoDuAn { get; set; }

    public double? TongGiaTriHopDong { get; set; }

    public int? SoGoiThau { get; set; }

    public double? TongDuToanChiTiet { get; set; }

    public double? TongNghiemThuKL { get; set; }

    public double? TongVonKeHoach { get; set; }

    public double? TongDaGiaiNgan { get; set; }

    public double? TongKeHoachThanhToan { get; set; }

    public double? TongDaThanhToan { get; set; }

    public double? TienDoTrungBinh { get; set; }

    public int? SoRuiRoMo { get; set; }

    public int? SoHoSoChuaDu { get; set; }
}
