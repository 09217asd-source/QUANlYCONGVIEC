using FluentValidation;
using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.CHUCDANH.Requests
{
    public class PostChucDanhRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public string? Ma { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên chức danh bắt buộc nhập")]
        public string TenGoi { get; set; } = string.Empty;

        public Guid? NhomChucDanhId { get; set; }

        public double? HeSo { get; set; } = 1;

        public bool IsThoiVu { get; set; } = false;

        public string? GhiChu { get; set; }
    }

    public class PostChucDanhRequestValidator : AbstractValidator<PostChucDanhRequest>
    {
        public PostChucDanhRequestValidator()
        {
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên chức danh không được rỗng");
        }
    }
}
