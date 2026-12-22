using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.CALAMVIEC.Request
{
    public class PostCaLamViecRequest : BaseRequest
    {
        public Guid Id { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên gọi không được để trống")]
        public string TenCa { get; set; }
        public string? Mota { get; set; }
        public string? TepDinhKemIDs { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Thời gian bắt đầu không được để trống")]
        public TimeSpan? ThoiGianBatDau { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Thời gian kết thúc không được để trống")]
        public TimeSpan? ThoiGianKetThuc { get; set; }
        public List<MODELTepDinhKem> ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
        public string? KyHieu { get; set; }

    
   
    }
}
