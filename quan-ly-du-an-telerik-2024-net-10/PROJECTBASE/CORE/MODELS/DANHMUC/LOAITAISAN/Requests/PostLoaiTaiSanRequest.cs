using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.LOAITAISAN.Requests
{
    public class PostLoaiTaiSanRequest: BaseRequest
    {
        public Guid Id { get; set; }
        [Required(ErrorMessage = "Mã  bắt buộc nhập")]
        public string Ma { get; set; } = null!;
        [Required(ErrorMessage = "Tên gọi bắt buộc nhập")]
        public string TenGoi { get; set; } = null!;
        [Required(ErrorMessage = "Chủng loại tài sản bắt buộc nhập")]
        public Guid? ChungLoaiTaiSanId { get; set; }

        public string? MoTa { get; set; }
    }
}
