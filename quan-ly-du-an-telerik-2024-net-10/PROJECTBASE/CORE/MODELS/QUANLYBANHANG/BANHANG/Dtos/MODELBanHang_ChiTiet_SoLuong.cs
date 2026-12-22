using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYBANHANG.BANHANG.Dtos
{
    public class MODELBanHang_ChiTiet_SoLuong
    {
        public Guid BanHangId { get; set; }

        public Guid HangHoaId { get; set; }

        public Guid PhieuNhapId { get; set; }

        public int SoLuong { get; set; }

    }
}
