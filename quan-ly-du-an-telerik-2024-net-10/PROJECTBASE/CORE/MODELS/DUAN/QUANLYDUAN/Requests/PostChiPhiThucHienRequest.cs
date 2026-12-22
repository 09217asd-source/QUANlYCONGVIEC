using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYDUAN.Requests
{
    public class PostChiPhiThucHienRequest
    {
        public Guid Id { get; set; }

        /// <summary>
        /// 1: Chi phí hồ sơ;
        /// 2: Chi phí triển khai;
        /// 3: Chi phí code;
        /// </summary>
        public int ThanhPhanId { get; set; } = 1;

        public Guid? GiaiDoanId { get; set; }

        public string? GiaiDoan { get; set; }

        public Guid? CongViecTrongGiaiDoanId { get; set; }

        public string? CongViecTrongGiaiDoan { get; set; }

        [UIHint("TextArea")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Nội dung không được trống")]
        public string? NoiDung { get; set; }

        [UIHint("Number")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Số lượng không được trống")]
        public double? SoLuong { get; set; } = 1;

        [UIHint("Number")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá không được trống")]
        public double? DonGia { get; set; } = 0;

        [UIHint("Number")]
        public double? ThanhTien { get; set; }

        [UIHint("ClientGiaiDoan")]
        public MODELCombobox? ClientGiaiDoan { get; set; } = new MODELCombobox();

        [UIHint("ClientCongViecTrongGiaiDoan")]
        public MODELCombobox? ClientCongViecTrongGiaiDoan { get; set; } = new MODELCombobox();
    }
}
