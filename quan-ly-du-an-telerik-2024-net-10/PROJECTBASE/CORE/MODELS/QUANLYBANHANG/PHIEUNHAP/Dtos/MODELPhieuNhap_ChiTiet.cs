using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYBANHANG.PHIEUNHAP.Dtos
{
    public class MODELPhieuNhap_ChiTiet
    {
        public Guid Id { get; set; }

        public Guid PhieuNhapId { get; set; }

        public Guid HangHoaId { get; set; }
        [UIHint("ClientHangHoa")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên hàng hóa là bắt buộc")]
        public MODELCombobox? ClientHangHoa { get; set; } = new MODELCombobox();
        public string? HangHoaText { get; set; }


        public int SoLuong { get; set; }

        public double DonGiaTinh { get; set; }

        public double ThanhTien { get; set; }
    }
}
