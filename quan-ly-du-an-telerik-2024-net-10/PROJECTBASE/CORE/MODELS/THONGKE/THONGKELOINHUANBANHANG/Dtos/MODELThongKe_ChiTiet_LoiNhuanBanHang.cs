using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.THONGKE.THONGKELOINHUANBANHANG.Dtos
{
    public class MODELThongKe_ChiTiet_LoiNhuanBanHang
    {
        public Guid BanHangId { get; set; }
        public float SoLuong { get; set; }
        public float DonGiaXuat { get; set; }
        public float DonGiaBan { get;set; }
        public DateTime? NgayBan { get; set; }
    }
}
