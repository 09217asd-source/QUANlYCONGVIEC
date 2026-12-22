using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUANLYCHI.Dtos
{
    public class MODELQuanLyChiDinhKhoan
    {
        public Guid Id { get; set; }
        public Guid PhieuChiId { get; set; }
        public int STT { get; set; }

        public Guid TaiKhoanNoId { get; set; }
        public string? TaiKhoanNo { get; set; }
        public string? TenTaiKhoanNo { get; set; }
        [UIHint("ClientTaiKhoanKeToan")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "TK nợ không được để trống")]
        public MODELCombobox? ClientTaiKhoanNo { get; set; }

        public Guid TaiKhoanCoId { get; set; }
        public string? TaiKhoanCo { get; set; }

        [UIHint("ClientTaiKhoanKeToan")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "TK có không được để trống")]
        public MODELCombobox? ClientTaiKhoanCo { get; set; }

        public string? TenTaiKhoanCo { get; set; }
        public double SoTien { get; set; }
        public string? DienGiai { get; set; }
    }
}
