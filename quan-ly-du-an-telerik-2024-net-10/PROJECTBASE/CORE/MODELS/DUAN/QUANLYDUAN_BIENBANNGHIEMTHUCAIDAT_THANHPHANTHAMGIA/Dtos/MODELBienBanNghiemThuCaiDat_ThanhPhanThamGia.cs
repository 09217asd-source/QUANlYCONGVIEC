using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA.Dtos
{
    public class MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Vai trò không được để trống")]
        public string VaiTro { get; set; } = null!;

        public Guid DonViId { get; set; }

        public string DonVi { get; set; } = null!;

        [UIHint("ClientDonVi")]
        [Required(ErrorMessage = "Đơn vị không được để trống")]
        public MODELCombobox ClientDonVi { get; set; } = new MODELCombobox();

        public int CachGoi { get; set; }

        public string CachGoiText { get; set; } = null!;

        [UIHint("ClientCachGoi")]
        [Required(ErrorMessage = "Cách gọi không được để trống")]
        public MODELCombobox ClientCachGoi { get; set; } = new MODELCombobox();

        [Required(AllowEmptyStrings = false, ErrorMessage = "Họ và tên không được để trống")]
        public string HoVaTen { get; set; } = null!;

        public Guid ChucVuId { get; set; }

        public string ChucVu { get; set; } = null!;

        [UIHint("ClientChucVu")]
        [Required(ErrorMessage = "Chức vụ không được để trống")]
        public MODELCombobox ClientChucVu { get; set; } = new MODELCombobox();

        public int? SapXep { get; set; }
    }
}
