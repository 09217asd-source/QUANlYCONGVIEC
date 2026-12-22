using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests
{
    public class PostQuanLyChiTietCongViecLoiRequest : BaseRequest
    {
        
        public Guid Id { get; set; }
        [Required(ErrorMessage = "Chi tiết công việc bắt buộc chọn")]
        // chitietcongviecId
        public Guid? CongViecId { get; set; }
        public Guid? ChiTietCongViecId { get; set; }
        public string? TenChiTietCongViec {  get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Ngày kiểm tra bắt buộc nhập")]
        public DateTime? NgayFix { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Số giờ kiểm tra bắt buộc nhập")]
        public double? SoGioFix { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Trạng thái bắt buộc chọn")]
        public bool? TrangThaiId { get; set; }
        public MODELCombobox? ClientTrangThaiCongViecLoi { get; set; } = new MODELCombobox();

        //TepDinhKem
        public string FolderUploadLoi { get; set; } = Guid.NewGuid().ToString();
        public string? FolderTemp { get; set; }
        public string? TepDinhKemLoiIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKemLoi { get; set; }
        public bool IsTepDinhKemLoi { get; set; } = false;
    }
}
