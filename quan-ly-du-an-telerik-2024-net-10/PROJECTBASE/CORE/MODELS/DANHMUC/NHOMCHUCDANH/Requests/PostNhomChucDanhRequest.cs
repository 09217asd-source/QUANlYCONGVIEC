using FluentValidation;
using MODELS.BASE;
using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.NHOMCHUCDANH.Requests
{
    public class PostNhomChucDanhRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public string? Ma { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên nhóm chức danh bắt buộc nhập")]
        public string TenGoi { get; set; } = string.Empty;

        public string? GhiChu { get; set; }

        public bool IsQuanLy { get; set; }
    }

    public class PostNhomChucDanhRequestValidator : AbstractValidator<PostNhomChucDanhRequest>
    {
        public PostNhomChucDanhRequestValidator()
        {
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên nhóm chức danh không được rỗng");
        }
    }
}
