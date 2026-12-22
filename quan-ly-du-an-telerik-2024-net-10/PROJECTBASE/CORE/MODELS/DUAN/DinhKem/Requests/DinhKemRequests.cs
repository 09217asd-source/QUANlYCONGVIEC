using MODELS.BASE;
using System;

namespace MODELS.DUAN.DinhKem.Requests
{
    // Lấy đính kèm theo bản ghi cha
    public class GetDinhKemRequest : BaseRequest
    {
        public Guid RefId { get; set; }
        public string RefType { get; set; } = null!;
    }

    // Thêm 1 tệp đính kèm (metadata) cho bản ghi cha
    public class SaveDinhKemRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid RefId { get; set; }
        public string RefType { get; set; } = null!;
        public string TenFile { get; set; } = null!;
        public string? TenMoRong { get; set; }
        public double? DoLon { get; set; }
        public string Url { get; set; } = null!;
        public string? TenTapTinFull { get; set; }
        public string? GhiChu { get; set; }
    }

    public class DeleteDinhKemRequest : BaseRequest
    {
        public Guid Id { get; set; }
    }
}
