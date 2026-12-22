using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.NOIDUNGYEUCAU.Requests
{
    public class PostNoiDungYeuCauRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Phân hệ không được để trống")]
        public string PhanHe { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Nội dung không được để trống")]
        public string NoiDung { get; set; } = null!;

        //[Required(AllowEmptyStrings = false, ErrorMessage = "Người yêu cầu không được để trống")]
        //public Guid NguoiYeuCauId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Ngày yêu cầu không được để trống")]
        public DateTime NgayYeuCau { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Độ ưu tiên không được để trống")]
        public int DoUuTienId { get; set; }

        public int? TinhTrangId { get; set; }

        public DateTime? NgayXuLy { get; set; }

        //public Guid? NguoiXuLyId { get; set; }

        public string? PhongBan { get; set; }

        // Kênh tiếp nhận yêu cầu hỗ trợ (phase 10/13): Điện thoại / Email / Zalo / Web / Trực tiếp
        public string? KenhTiepNhan { get; set; }

        public string? GhiChu { get; set; }

        //TepDinhKem
        public string? TepDinhKemIDs { get; set; }

        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }

        //public bool HasCongViec { get; set; } = false;

        public List<Guid>? NguoiThucHiens { get; set; } = new List<Guid>();
    }

    public class PostNoiDungYeuCauRequestValidator : AbstractValidator<PostNoiDungYeuCauRequest>
    {
        public PostNoiDungYeuCauRequestValidator()
        {
            RuleFor(x => x.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
            RuleFor(x => x.PhanHe).NotEmpty().WithMessage("Phân hệ không được để trống");
            RuleFor(x => x.NoiDung).NotEmpty().WithMessage("Nội dung không được để trống");
            //RuleFor(x => x.NguoiYeuCauId).NotEmpty().WithMessage("Người yêu cầu không được để trống");
            RuleFor(x => x.DoUuTienId).NotEmpty().WithMessage("Độ ưu tiên không được để trống");
        }
    }
}
