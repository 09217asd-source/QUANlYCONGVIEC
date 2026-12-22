using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostNhanSu_LichSu_PhapLuatRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [UIHint("Date")]
        public DateTime? ThoiGian { get; set; }

        [UIHint("TextBox")]
        public string? CoQuanXuLy { get; set; }

        [UIHint("TextBox")]
        public string? HinhThucXuLy { get; set; }

        [UIHint("TextBox")]
        public string? NoiThiHanhAn { get; set; }

        [UIHint("TextArea")]
        public string? MoTa { get; set; }

        [UIHint("TextArea")]
        public string? GhiChu { get; set; }
    }
}
