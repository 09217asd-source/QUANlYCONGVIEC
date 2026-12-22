using FluentValidation;
using MODELS.DANHMUC.LOAIHOSO.Requests;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.LOAITAIKHOAN.Requests
{
    public class PostLoaiTaiKhoanRequest :BaseRequest
    {
        public Guid Id { get; set; }
        
        public string? Ma { get; set; }
        [Required(AllowEmptyStrings =false,ErrorMessage = "Tên gọi bắt buộc nhập")]
        public string? TenGoi { get; set; }
    }
    public class PostLoaiTaiKhoanRequestValidator : AbstractValidator<PostLoaiTaiKhoanRequest>
    {
        public PostLoaiTaiKhoanRequestValidator()
        {
            RuleFor(r => r.Ma).NotEmpty().WithMessage("Mã không được rỗng");
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên gọi không được rỗng");
        }
    }
}
