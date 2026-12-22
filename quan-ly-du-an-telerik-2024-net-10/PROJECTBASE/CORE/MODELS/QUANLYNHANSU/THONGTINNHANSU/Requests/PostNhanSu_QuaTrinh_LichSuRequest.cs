using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostNhanSu_QuaTrinh_LichSuRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [UIHint("Date")]
        public DateTime? TuNgay { get; set; }

        [UIHint("Date")]
        public DateTime? DenNgay { get; set; }

        [UIHint("TextArea")]
        public string? NoiDungSuKien { get; set; }

        [UIHint("TextArea")]
        public string? DiaDiemCoQuanLienQuan { get; set; }

        [UIHint("TextBox")]
        public string? ToChucLienQuan { get; set; }

        [UIHint("TextArea")]
        public string? MoTa { get; set; }

        [UIHint("TextArea")]
        public string? GhiChu { get; set; }
    }
}
