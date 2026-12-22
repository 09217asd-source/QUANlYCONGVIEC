using MODELS;
using System;

namespace MODELS.QUANLYNHANSU.PCKHAC.Requests
{
    public class GetListPhuCapKhacRequest : GetListPagingRequest
    {
        public Guid? LoaiPhuCapId { get; set; }
        public long? IsDinhKy { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public bool? IsActived { get; set; }
    }
}
