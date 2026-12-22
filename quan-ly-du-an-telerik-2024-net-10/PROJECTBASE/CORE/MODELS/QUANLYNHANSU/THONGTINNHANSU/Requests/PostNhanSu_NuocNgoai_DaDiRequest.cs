using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostNhanSu_NuocNgoai_DaDiRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [UIHint("TextBox")]
        public string? SoQuyetDinh { get; set; }

        [UIHint("Date")]
        public DateTime? NgayQuyetDinh { get; set; }

        public int? QuocGiaId { get; set; }

        [UIHint("ClientQuocGia")]
        public MODELCombobox? ClientQuocGia { get; set; } = new MODELCombobox();

        [UIHint("Date")]
        public DateTime? NgayDi { get; set; }

        [UIHint("Date")]
        public DateTime? NgayVe { get; set; }

        [UIHint("Integer")]
        public int? TongSoNgay { get; set; }

        public int? MucDichId { get; set; }

        [UIHint("ClientMucDichChuyenDi")]
        public MODELCombobox? ClientMucDich { get; set; } = new MODELCombobox();

        public Guid? NhomChucDanhId { get; set; }

        [UIHint("ClientNhomChucDanh")]
        public MODELCombobox? ClientNhomChucDanh { get; set; } = new MODELCombobox();

        [UIHint("Boolean")]
        public bool IsViecRieng { get; set; }

        [UIHint("TextArea")]
        public string? MoTa { get; set; }

        [UIHint("TextArea")]
        public string? GhiChu { get; set; }
    }
}
