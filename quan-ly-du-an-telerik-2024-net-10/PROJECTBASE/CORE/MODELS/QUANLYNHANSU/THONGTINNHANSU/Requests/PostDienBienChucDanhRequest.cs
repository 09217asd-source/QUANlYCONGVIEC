using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostDienBienChucDanhRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [UIHint("ClientChucDanh")]
        public MODELCombobox? ClientChucDanhId { get; set; } = new MODELCombobox();

        public Guid? ChucDanhId { get; set; }

        public string? ChucDanh { get; set; }

        [UIHint("Number")]
        public double HeSoDienBien { get; set; } = 1;

        [UIHint("Date")]
        public DateTime? NgayApDung { get; set; }

        [UIHint("Date")]
        public DateTime? NgayBatDau { get; set; } = DateTime.Now;

        [UIHint("Date")]
        public DateTime? NgayKetThuc { get; set; }

        public bool IsChucDanhChinh { get; set; }
    }
}
