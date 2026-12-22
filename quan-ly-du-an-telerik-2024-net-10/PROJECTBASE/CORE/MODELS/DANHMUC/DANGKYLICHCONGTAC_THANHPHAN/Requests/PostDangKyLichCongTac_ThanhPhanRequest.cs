using FluentValidation;
using MODELS.BASE;
using MODELS.DANHMUC.BAOCAOCONGTAC.Requests;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Globalization;

namespace MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests
{
    public class PostDangKyLichCongTac_ThanhPhanRequest : BaseRequest
    {

        public Guid Id { get; set; }
        //[Required(AllowEmptyStrings = false, ErrorMessage = "Người Tham Gia Không Được Để Trống")]
        public List<Guid>? ThanhPhanId { get; set; } = new List<Guid>();
        [Required(AllowEmptyStrings = false, ErrorMessage = "Thời gian đi không được để trống")]
        public DateTime? ThoiGianDi { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Thời gian về không được để trống")]
        public DateTime? ThoiGianVe { get; set; }
    
        public Guid? PhuongTienId { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Địa điểm không được để trống")]
        public string DiaDiem { get; set; }
        //[Required(AllowEmptyStrings = false, ErrorMessage = "Nội Dung Không Được Để Trống")]
        public string? NoiDung { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Phương tiện không được để trống")]
        public string? TenGoi { get; set; } = "khong";

        public Guid? DuAnId { get; set; }
        //tệp đính kèm 
        public int? QuanTriDuyetId { get; set; } = 0; // 0 : chưa duyệt ; 1: đã duyệt
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; } = "[]";
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public bool IsTepDinhKem { get; set; } = false;
        public List<PostBaoCaoCongTacRequest>? BaoCaoCongTac { get; set; } = new List<PostBaoCaoCongTacRequest>();
        public bool? IsThuyetTrinh { get; set; } = true;
    }
    public class PostDangKyLichCongTac_ThanhPhanRequestValidator : AbstractValidator<PostDangKyLichCongTac_ThanhPhanRequest>
    {
        public PostDangKyLichCongTac_ThanhPhanRequestValidator()
        {
            RuleFor(r => r.NoiDung)
                .NotEmpty().WithMessage("Ghi chú không được để trống");
            RuleFor(r => r.ThanhPhanId)
              .NotEmpty().WithMessage("người thực hiện không được để trống");
            //RuleFor(r => r.TenGoi)
            //   .NotEmpty().WithMessage("Tên Gọi Không Được Để Trống");
            RuleFor(r => r.DiaDiem)
               .NotEmpty().WithMessage("địa điểm  không được để trống");
            RuleFor(r => r.ThoiGianDi)
              .NotEmpty().WithMessage("thời gian đi  không được để trống");
            RuleFor(r => r.ThoiGianDi)
              .Must(BeAValidTime).WithMessage("thời gian đi phải có định dạng hợp lệ");



            RuleFor(r => r.ThoiGianVe)
             .NotEmpty().WithMessage("Thời gian về  không được để trống")
              .Must(BeAValidTime).WithMessage("Thời gian về phải có định dạng hợp lệ");
            RuleFor(r => r).Must(model => model.ThoiGianDi < model.ThoiGianVe).WithMessage("Thời Gian Đi Phải Trước Thời Gian Về ");
            
        }
        private bool BeAValidTime(DateTime? time)
        {
            return time.HasValue;
        }
    }
}
