using FluentValidation;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYCHUNGTU.Requests;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYVANBAN.Requests
{
    public class PostQuanLyVanBanRequests :BaseRequest
    {
        public Guid Id { get; set; }
        public Guid? LoaiVanBanId { get; set; }
        public Guid? DuAnId { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Số văn bản bắt buộc nhập")]
        public string? SoVanBan { get; set; }
        public DateTime? NgayPhatHanh { get; set; }
        public DateTime? NgayNhan { get; set; }
        public string? CoQuanPhatHanh { get; set; }
        public string?  NoiDung { get; set; }

        //TepDinhKem
        public string FolderUploadVanBan { get; set; } = Guid.NewGuid().ToString();
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public bool IsTepDinhKem { get; set; } = false;

    }
    public class PostQuanLyVanBanRequestsValidator : AbstractValidator<PostQuanLyVanBanRequests>
    {
        public PostQuanLyVanBanRequestsValidator()
        {
            RuleFor(r => r.LoaiVanBanId).NotEmpty().WithMessage("Vui lòng chọn loại văn bản");
            RuleFor(r => r.SoVanBan).NotEmpty().WithMessage("Số văn bản bắt buộc nhập");
        }
    }
}
