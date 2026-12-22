using FluentValidation;
using MODELS.DANHMUC.CHUCVU.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests
{
    public class PostDangKyLichCongTac_ThanhPhanGetListPagingRequest : GetListPagingRequest
    {
        public Guid? DuAnId { get; set; }
        public Guid? ThanhPhanId { get; set; }
        public Guid? PhuongTienId { get; set; }

        public string TenGoi { get; set; } = "Khong";
        public DateTime? ThoiGianDi { get; set; }
        public Guid Id { get; set; }
        public DateTime? ThoiGianVe { get; set; }
        // Địa điểm công tác
        public string? DiaDiem { get; set; }  // Đảm bảo không null
        public string? NoiDung { get; set; }
    }

}