using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYCONGVIEC.Requests
{
    public class PostChiTietCongViecRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên công việc bắt buộc nhập")]
        public string? TenCongViec { get; set; }
        public DateTime? NgayHoanThanh { get; set; }
        public Double? SoGioCong { get; set; }
        public int? TrangThaiId { get; set; }
        [UIHint("ClientTrangThaiCongViec")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Trạng thái bắt buộc chọn")]
        public MODELCombobox? ClientTrangThaiCongViec { get; set; } = new MODELCombobox();
        public Guid? ParentId { get; set; }
    }
    public class PostChiTietCongViecRequestValidator : AbstractValidator<PostChiTietCongViecRequest>
    {
        public PostChiTietCongViecRequestValidator()
        {
            RuleFor(r => r.TenCongViec).NotEmpty().WithMessage("Tên công việc không được rỗng");
            RuleFor(r => r.ParentId).NotEmpty().WithMessage("Công việc chính không được rỗng");
        }
    }
    public class PostChuyenNguoiPopupRequest
    {
        public Guid? Id { get; set; }
        public int? NextTrangThaiId { get; set; }
        public string? Mode { get; set; }
        public string? ItemType { get; set; }
        public Guid? ChiTietId { get; set; }
        public Guid? LoiId { get; set; }
        public Guid? DuAnId { get; set; }
        public Guid? AssignTo { get; set; }
    }
    public class MoveStatusLoiRequest
    {
        public Guid? LoiId { get; set; }
        public Guid? CongViecId { get; set; }
        public Guid? ChiTietCongViecId { get; set; }
        public int? TrangThaiId { get; set; }
        public Guid? AssignTo { get; set; }
        public string? Mode { get; set; }
        public string? ItemType { get; set; }
    }
    public class FixInfoDto
    {
        public string? NoiDungFix { get; set; }
        public double? SoGioFix { get; set; }
    }
}
