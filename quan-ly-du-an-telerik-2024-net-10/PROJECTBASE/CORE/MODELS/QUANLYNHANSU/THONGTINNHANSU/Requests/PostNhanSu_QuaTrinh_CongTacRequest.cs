using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostNhanSu_QuaTrinh_CongTacRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [UIHint("Date")]
        public DateTime? TuNgay { get; set; }

        [UIHint("Date")]
        public DateTime? DenNgay { get; set; }

        [UIHint("TextBox")]
        public string? ChucDanh { get; set; }

        [UIHint("TextBox")]
        public string? DonVi { get; set; }

        [UIHint("TextArea")]
        public string? MoTa { get; set; }

        [UIHint("TextArea")]
        public string? GhiChu { get; set; }
    }
}
