using FluentValidation;
using MODELS.BASE;
using MODELS.DANHMUC.BAOCAOCONGTAC.Requests;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYXE.Requests
{
    public class PostQuanLyXeRequest:BaseRequest
    {
        public Guid Id { get; set; }

   

        
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên xe không được để trống")]
        public string? TenXe { get; set; }

       
        [Required(AllowEmptyStrings = false, ErrorMessage = "Biển số xe không được để trống")]
        public string? BienSoXe { get; set; }

    
        [Required(AllowEmptyStrings = false, ErrorMessage = "Hạn đăng kiểm không được để trống")]
        public DateTime? HanDangKiem { get; set; }

      
        [Required(AllowEmptyStrings = false, ErrorMessage = "Hạn bảo dưỡng không được để trống")]
        public DateTime? HanBaoDuong { get; set; }

     
 
        public DateTime? ThoiGianDi { get; set; }

        public string? ThongTinXe { get; set; }
        public Guid QuanLyId { get; set; }
        //tệp đính kèm 

        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; } = "[]";
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public bool IsTepDinhKem { get; set; } = false;
        public List<PostBaoCaoCongTacRequest>? BaoCaoCongTac { get; set; } = new List<PostBaoCaoCongTacRequest>();
        public bool? IsThuyetTrinh { get; set; } = true;
    }
    public class PostQuanLyXeRequestValidator : AbstractValidator<PostQuanLyXeRequest>
    {
        public PostQuanLyXeRequestValidator()
        {
            RuleFor(r => r.ThongTinXe).NotEmpty().WithMessage("Thông tin xe không được để trống")
                .MinimumLength(5).WithMessage("Thông tin xe phải có ít nhất 5 kí tự");
            RuleFor(r => r.TenXe).NotEmpty().WithMessage("Tên xe không được để trống")
               .MinimumLength(5).WithMessage("Tên xe phải có ít nhất 5 kí tự");
            RuleFor(r => r.BienSoXe).NotEmpty().WithMessage("Biển số xe không được để trống")
                .MinimumLength(5).WithMessage("Biển số xe phải có ít nhất 5 kí tự");

            RuleFor(r => r.HanDangKiem).NotEmpty().WithMessage("Hạn đăng kiểm không được để trống")
                .Must(BeAValidTime).WithMessage("Hạn đăng kiểm phải có định dạng hợp lệ");

            RuleFor(r => r.HanBaoDuong).NotEmpty().WithMessage("Hạn bảo dưỡng không được để trống")
                .Must(BeAValidTime).WithMessage("Hạn bảo dưỡng phải có định dạng hợp lệ");
     






        }
        private bool BeAValidTime(DateTime? time)
        {
            return time.HasValue;
        }

    }

}
