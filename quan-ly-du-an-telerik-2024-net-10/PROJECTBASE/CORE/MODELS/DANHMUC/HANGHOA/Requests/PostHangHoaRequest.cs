using FluentValidation;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.HANGHOA.Requests
{
    public class PostHangHoaRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã hàng hóa bắt buộc nhập")]
        public string? Ma { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên hàng hóa bắt buộc nhập")]
        public string? TenGoi { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị tính bắt buộc nhập")]
        public string? DonViTinh { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá bán bắt buộc nhập")]
        public double? DonGiaBan { get; set; }
        public string? GhiChu { get; set; } = null;

        public Guid? LoaiHangHoaId { get; set; }
        public Guid? NhaCungCapId { get; set; }
        public Guid? HangSanXuatId { get; set; }
        public int? NuocSanXuatId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị không được để trống")]
        public Guid? DonViId { get; set; }
        public string? MaHangKhoa { get; set; }
        public string? CauHinh { get; set; }
    }

    public class PostHangHoaRequestValidator : AbstractValidator<PostHangHoaRequest>
    {
        public PostHangHoaRequestValidator()
        {
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên gọi không được rỗng");
            RuleFor(r => r.Ma).NotEmpty().WithMessage("Mã hàng hóa không đượcc rỗng");
            RuleFor(r => r.DonViTinh).NotEmpty().WithMessage("Đơn vị tính không được rỗng");
            RuleFor(r => r.DonGiaBan).NotEmpty().WithMessage("Đơn giá bán không được rỗng");
            RuleFor(r => r.DonViId).NotEmpty().WithMessage("Đơn vị không được để trống");
        }
    }
}
