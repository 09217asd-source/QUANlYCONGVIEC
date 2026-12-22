using System;
using System.Collections.Generic;
using System.Diagnostics.SymbolStore;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos
{
    public class MODELChamCongGetListPaging : GetListPagingRequest
    {
        public Guid Id { get; set; }
        public Guid NhanVienId { get; set; }
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? CaLamViecId { get; set; }
        public string? SoThe { get; set; } = string.Empty;
        public string? HoTen { get; set; } = string.Empty;
        public DateTime? NgaySinh { get; set; }
        public string DonVi { get; set; } = string.Empty;
        public string PhongBan { get; set; } = string.Empty;
        public DateTime? NgayThang { get; set; }
        public string CaLamViec { get; set; } = string.Empty;
        public DateTime? GioVao { get; set; }
        public DateTime? GioRa { get; set; }
        public string? MaNV { get; set; }
        public string? GhiChu { get; set; }
        public DateTime? NgaySua { get; set; }
        public string? NguoiSua { get; set; }
    }
   
}
