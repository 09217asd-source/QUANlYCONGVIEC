using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostQuanLyHopDongRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [Required(ErrorMessage = "Số hợp đồng không được để trống")]
        public string? SoHopDong { get; set; }

        [UIHint("ClientLoaiHopDongLaoDong")]
        public MODELCombobox? ClientLoaiHopDong { get; set; } = new MODELCombobox();

        public Guid? LoaiHopDongId { get; set; }

        public string? LoaiHopDong { get; set; }

        [UIHint("Date")]
        public DateTime? NgayHopDong { get; set; } = DateTime.Now;

        [UIHint("Date")]
        public DateTime? HD_TuNgay { get; set; } = DateTime.Now;

        [UIHint("Date")]
        public DateTime? HD_DenNgay { get; set; }

        [UIHint("Number")]
        public double? LuongHopDong { get; set; }
    }
}
