using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostDienBienBacLuongRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid NhanSuId { get; set; }

        [UIHint("ClientChucDanhForLuong")]
        public MODELCombobox? ClientChucDanhId { get; set; } = new MODELCombobox();

        public Guid? ChucDanhId { get; set; }

        [UIHint("ClientHeSoLuong")]
        public MODELCombobox? ClientHeSoLuongId { get; set; } = new MODELCombobox();

        public Guid? HeSoLuongId { get; set; }

        [UIHint("Date")]
        public DateTime? NgayApDung { get; set; } = DateTime.Now;

        #region GetList
        public string? ChucDanh { get; set; }

        public string? HeSoLuong { get; set; }
        #endregion
    }
}
