using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Dtos
{
    public class MODELQuanlyDuAn_ThanhPhanThamGia : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public int DaiDienDonViId { get; set; }
        public string DaiDienDonViText { get; set; } = null!;
        [UIHint("ClientQuanLyDuAn_DaiDienDonVi")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đại diện đơn vi bắt buộc chọn")]
        public MODELCombobox? ClientDaiDienDonVi { get; set; } = new MODELCombobox();

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên đơn vị không được để trống")]
        public string TenDonVi { get; set; } = null!;

        /// <summary>
        /// 0: Ông, 1: Bà
        /// </summary>
        public int CachGoi { get; set; }
        public string CachGoiText { get; set; } = null!;

        [UIHint("ClientCachGoi")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Cách gọi bắt buộc chọn")]
        public MODELCombobox? ClientCachGoi { get; set; } = new MODELCombobox();

        [Required(AllowEmptyStrings = false, ErrorMessage = "Họ và tên không được để trống")]
        public string HoVaTen { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Chức vụ không được để trống")]
        public string ChucVu { get; set; } = null!;

        [UIHint("Integer")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Sắp xếp bắt buộc nhập")]
        public int SapXep { get; set; }
    }
}
