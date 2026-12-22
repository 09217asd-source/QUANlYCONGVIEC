using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYBANHANG.BANHANG.Dtos
{
    public class MODELBanHang_ChiTiet : MODELBase
    {
        public Guid Id { get; set; }

        public Guid BanHangId { get; set; }

        public Guid HangHoaId { get; set; }

        public Guid PhieuNhapId { get; set; }

        public int SoLuong { get; set; }

        public double GiaVon { get; set; }

        public double DonGiaBan { get; set; }

        public string? DonGiaXuat { get; set; }

        public double ThanhTien { get; set; }

        public double LoiNhuan { get; set; }

        public string? DonViTinh { get; set; }
    }
}
