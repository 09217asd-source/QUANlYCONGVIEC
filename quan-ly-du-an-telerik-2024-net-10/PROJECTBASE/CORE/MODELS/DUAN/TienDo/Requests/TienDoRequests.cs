using MODELS.BASE;
using System;

namespace MODELS.DUAN.TienDo.Requests
{
    // ParentId = DuAnId (công tác tiến độ) / TienDoId (phụ thuộc theo công tác sau)
    public class GetTienDoByParentRequest : BaseRequest
    {
        public Guid ParentId { get; set; }
    }

    public class DeleteTienDoRequest : BaseRequest
    {
        public Guid Id { get; set; }
    }

    public class TienDoRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? GoiThauId { get; set; }
        public Guid? ParentId { get; set; }
        public Guid? DuToanHangMucId { get; set; }
        public string? STT { get; set; }
        public string? MaWBS { get; set; }
        public string TenCongViec { get; set; } = null!;
        public bool IsNhom { get; set; }
        public bool IsMoc { get; set; }
        public DateTime? KeHoach_TuNgay { get; set; }
        public DateTime? KeHoach_DenNgay { get; set; }
        public DateTime? ThucTe_TuNgay { get; set; }
        public DateTime? ThucTe_DenNgay { get; set; }
        public DateTime? Baseline_TuNgay { get; set; }
        public DateTime? Baseline_DenNgay { get; set; }
        public double? SoNgay { get; set; }
        public double? PhanTramHoanThanh { get; set; }
        public double? TrongSo { get; set; }
        public Guid? NguoiThucHienId { get; set; }
        public int? TrangThai { get; set; }
        public string? GhiChu { get; set; }
    }

    public class TienDoPhuThuocRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public Guid TienDoId { get; set; }
        public Guid TienDoTruocId { get; set; }
        public int LoaiPhuThuoc { get; set; }
        public double? DoTreNgay { get; set; }
    }
}
