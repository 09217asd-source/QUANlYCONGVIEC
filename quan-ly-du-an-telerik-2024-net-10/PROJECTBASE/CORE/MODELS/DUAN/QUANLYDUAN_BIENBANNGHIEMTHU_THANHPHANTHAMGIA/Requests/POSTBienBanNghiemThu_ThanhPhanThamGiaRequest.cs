using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA.Requests
{
    public class POSTBienBanNghiemThu_ThanhPhanThamGiaRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Vai trò không được để trống")]
        public string VaiTro { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid DonViId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Cách gọi không được để trống")]
        public int CachGoi { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Họ và tên không được để trống")]
        public string HoVaTen { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Chức vụ không được để trống")]
        public Guid ChucVuId { get; set; }

        public int? SapXep { get; set; }
    }
}
