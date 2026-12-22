using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Dtos
{
    public class MODELDeNghiThanhToanChiTiet : MODELBase
    {
        public Guid Id { get; set; }

        public Guid? QuanLyDeNghiThanhToanId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị tính bắt buộc nhập")]
        public string? DonViTinh { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Số lượng bắt buộc nhập")]
        [UIHint("PositiveNumber")]
        public int? SoLuong { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá bắt buộc nhập")]
        public double? DonGia { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Thành tiền bắt buộc nhập")]
        public double? ThanhTien { get; set; }

        public string? GhiChu { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Nội dung bắt buộc nhập")]
        public string? NoiDung { get; set; }

        public string FolderUpload { get; set; } = Guid.NewGuid().ToString();

        [UIHint("ClientUploadFile")]
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
    }
}
