using FluentValidation;
using MODELS.DANHMUC.GIAIDOANDUAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.LOAIHOSO.Requests
{
	public class PostLoaiHoSoRequest : BaseRequest
	{
		public Guid Id { get; set; }

		public string MaLoaiHoSo { get; set; } = null!;

		public string TenGoi { get; set; } = null!;
	}
    public class PostLoaiHoSoRequestValidator : AbstractValidator<PostLoaiHoSoRequest>
    {
        public PostLoaiHoSoRequestValidator()
        {
            RuleFor(r => r.MaLoaiHoSo).NotEmpty().WithMessage("Mã không được rỗng");
            RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên gọi không được rỗng");
        }
    }
}
