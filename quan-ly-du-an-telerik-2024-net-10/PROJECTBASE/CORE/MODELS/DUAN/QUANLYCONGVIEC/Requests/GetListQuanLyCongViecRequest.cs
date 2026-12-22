namespace MODELS.DUAN.QUANLYCONGVIEC.Requests;
public class GetListQuanLyCongViecRequest : GetListPagingRequest
{
    public Guid? CongViecId { get; set; }
    public Guid? DuAnId { get; set; }
    public Guid? KeHoachMauId { get; set; }
    public Guid? GiaiDoanId { get; set; }
    public Guid? CongViecTrongGiaiDoanId { get; set; }

    public int TrangThaiId { get; set; }
    public int? DoiTuongId { get; set; }
    public int ThoiGianId { get; set; }

    public Guid? NguoiThucHienId { get; set; }
    public Guid? PhongBanId { get; set; }
    public Guid? NguoiKiemTraId { get; set; }
    public Guid? AssignTo { get; set; }

    public bool? IsLanhDao { get; set; }
    public bool? IsXacNhan { get; set; }

    public string? TrangThai { get; set; }
    public string? ChuDauTu { get; set; } = string.Empty;
    public string? LoaiNhac { get; set; } = string.Empty;

    public int? SoPhut { get; set; } = 30;
    // 01/12/2026: tab "Chưa xác định" — null = như cũ; true = chỉ việc chưa có người thực hiện; false = bỏ việc chưa có người thực hiện
    public bool? ChuaXacDinh { get; set; }
    // 01/12/2026: tab màn Phân việc theo định nghĩa nghiệp vụ — viecden | choxacnhan | theodoi | tracuu | hoanthanh | canhan | chuaxacdinh (null = quy tắc cũ)
    public string? Tab { get; set; }
    // 03/12/2026: gom nhóm ở máy chủ — duan | nguoi | tt | han (null = không nhóm)
    public string? NhomTheo { get; set; }
    // 06/12/2026: lọc theo tỉnh/thành của dự án (DUAN_QUANLYDUAN.TinhThanhId) — null = như cũ
    public Guid? TinhThanhId { get; set; }
}
