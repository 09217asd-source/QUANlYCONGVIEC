using MODELS;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYVANBAN.Dtos
{
    public class MODELQuanLyVanBan :MODELBase
    {  public Guid Id { get; set; } 
        public string? LoaiVanBan { get; set; }
        public string? TenDuAn { get; set; }
        public string? SoVanBan { get; set; }
        public string? NgayPhatHanh { get; set; }
        public string? NgayNhan { get; set; }
        public string? CoQuanPhatHanh { get; set; }
        public string? NoiDung { get; set; }
        public List<MODELTepDinhKem> VanBanDinhKem { get; set; } = new List<MODELTepDinhKem>();
    }
}
