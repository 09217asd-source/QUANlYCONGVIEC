using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostQuaTrinhDaoTaoRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [UIHint("TextBox")]
        public string? TruongDaoTao { get; set; }

        [UIHint("TextBox")]
        public string? ChuyenNganhDaoTao { get; set; }

        [UIHint("Date")]
        public DateTime? TuNgay { get; set; } = DateTime.Now;

        [UIHint("Date")]
        public DateTime? DenNgay { get; set; }

        [UIHint("ClientHinhThuc")]
        public MODELCombobox? ClientHinhThuc { get; set; } = new MODELCombobox();

        public Guid? HinhThucId { get; set; }

        public string? HinhThuc { get; set; }

        [UIHint("TextBox")]
        public string? VanBangChungChi { get; set; }

        [UIHint("Date")]
        public DateTime? NgayCapBangTotNghiep { get; set; }
    }
}
