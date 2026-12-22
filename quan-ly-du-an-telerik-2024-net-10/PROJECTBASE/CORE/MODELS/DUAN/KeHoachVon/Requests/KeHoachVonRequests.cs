using MODELS.BASE;
using System;

namespace MODELS.DUAN.KeHoachVon.Requests
{
    // Lấy danh sách con theo cha: ParentId = DuAnId (kế hoạch vốn / giải ngân)
    public class GetKeHoachVonByParentRequest : BaseRequest
    {
        public Guid ParentId { get; set; }
    }

    // Xóa 1 bản ghi (soft-delete)
    public class DeleteKeHoachVonRequest : BaseRequest
    {
        public Guid Id { get; set; }
    }

    public class KeHoachVonRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public int? Nam { get; set; }
        public string? NguonVon { get; set; }
        public double? SoVonKeHoach { get; set; }
        public double? SoVonDaBoTri { get; set; }
        public string? GhiChu { get; set; }
    }

    public class GiaiNganRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public Guid? KeHoachVonId { get; set; }
        public Guid? HopDongId { get; set; }
        public Guid? DotThanhToanId { get; set; }
        public DateTime? NgayGiaiNgan { get; set; }
        public double? SoTien { get; set; }
        public string? NguonVon { get; set; }
        public string? ChungTu { get; set; }
        public string? GhiChu { get; set; }
    }
}
