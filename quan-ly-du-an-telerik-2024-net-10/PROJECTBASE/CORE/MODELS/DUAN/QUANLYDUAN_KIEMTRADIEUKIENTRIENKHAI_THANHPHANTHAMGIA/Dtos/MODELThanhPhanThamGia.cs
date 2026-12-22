using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA.Dtos
{
    public class MODELThanhPhanThamGia : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đại diện đơn vị không được để trống")]
        public string DaiDienDonVi { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên đơn vị không được để trống")]
        public string TenDonVi { get; set; } = null!;

        /// <summary>
        /// 1: Ông, 2: Bà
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
        public int SapXep { get; set; } = 0;
    }
}
