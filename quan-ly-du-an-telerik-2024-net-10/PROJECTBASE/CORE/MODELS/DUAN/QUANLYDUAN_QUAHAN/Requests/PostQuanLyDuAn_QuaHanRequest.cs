using FluentValidation;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYDUAN_QUAHAN.Requests
{
    public class PostQuanLyDuAn_QuaHanRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid? KeHoachMauId { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Mã dự án bắt buộc nhập")]
        public string? MaDuAn { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên dự án bắt buộc nhập")]
        public string? TenDuAn { get; set; }
    
        public Guid? GiaiDoanId { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Thời gian bắt đầu bắt buộc nhập")]
        
        public DateTime? ThoiGianBatDau { get; set; }
        public DateTime? ThoiGianKetThuc { get; set; }
      

        public bool IsCanhBaoHetHan { get; set; }
    }
    public class PostQuanLyDuAn_QuaHanRequestValidator : AbstractValidator<PostQuanLyDuAn_QuaHanRequest>
    {
        public PostQuanLyDuAn_QuaHanRequestValidator()
        {

            
            RuleFor(r => r.TenDuAn).NotEmpty().WithMessage("Tên dự án không được trống");
           
            RuleFor(x => x.ThoiGianKetThuc)
                .GreaterThanOrEqualTo(x => x.ThoiGianBatDau)
                .WithMessage("Thời gian kết thúc phải lớn hơn thời gian bắt đầu").Must(BeAValidTime).WithMessage("Thời gian kết thúc không được trống"); ;
            RuleFor(r => r.ThoiGianKetThuc)
             
                 .Must(BeValidDateFormat).WithMessage("Thời gian kết thúc không được trống"); ;
          
        }
        private bool BeAValidTime(DateTime? time)
        {
            return time.HasValue;
        }
        private bool BeValidDateFormat(DateTime? time)
        {
            if (!time.HasValue)
                return false;
            var format = "dd/MM/yyyy";
            return DateTime.TryParseExact(time.Value.ToString("dd/MM/yyyy"), format, null, System.Globalization.DateTimeStyles.None, out _);
        }
    }

}
