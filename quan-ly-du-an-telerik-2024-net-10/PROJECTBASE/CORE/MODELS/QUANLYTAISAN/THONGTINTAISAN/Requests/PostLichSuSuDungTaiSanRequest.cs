using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests
{
    public class PostLichSuSuDungTaiSanRequest
    {
        public Guid Id { get; set; }

        public Guid? DuAnId { get; set; }

        public Guid? NoiLamViecId { get; set; }

        [UIHint("DateTime")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Ngày áp dụng không được trống")]
        public DateTime? NgayApDung { get; set; } = DateTime.Now;

        public string? DuAn { get; set; }
        public string? NoiLamViec { get; set; }

        [UIHint("ClientDuAn")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được trống")]
        public MODELCombobox? ClientDuAn { get; set; } = new MODELCombobox();

        [UIHint("CLientNoiLamViec")]
        public MODELCombobox? ClientNoiLamViec { get; set; } = new MODELCombobox();
    }
}
