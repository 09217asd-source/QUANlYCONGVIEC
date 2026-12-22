using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostNhanSu_LuongCoBanRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [UIHint("Number")]
        public double? LuongCoBan { get; set; }

        [UIHint("Date")]
        public DateTime? NgayApDung { get; set; } = DateTime.Now;

        public string? GhiChu { get; set; }
    }
}
