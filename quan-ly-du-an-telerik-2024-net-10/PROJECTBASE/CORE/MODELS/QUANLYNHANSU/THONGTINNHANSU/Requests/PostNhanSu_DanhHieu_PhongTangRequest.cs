using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostNhanSu_DanhHieu_PhongTangRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        public int LoaiDanhHieuId { get; set; }

        [UIHint("ClientLoaiDanhHieu")]
        public MODELCombobox? ClientLoaiDanhHieu { get; set; } = new MODELCombobox();

        [UIHint("TextBox")]
        public string? TenDanhHieu { get; set; }

        [UIHint("Integer")]
        public int? NamPhongTang { get; set; }

        [UIHint("TextBox")]
        public string? CoQuanQuyetDinh { get; set; }

        [UIHint("TextArea")]
        public string? MoTa { get; set; }

        [UIHint("TextArea")]
        public string? GhiChu { get; set; }
    }
}
