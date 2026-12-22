using MODELS.DUAN.QUANLYDUAN.Dtos;

namespace MODELS.DUAN.CAYDUAN.Dtos
{
    public class MODELCayDuAn : MODELQuanLyDuAn
    {
        public List<MODELCayDuAn_GiaiDoanDuAn> Level2 { get; set; } = new List<MODELCayDuAn_GiaiDoanDuAn>();
        public string? Level2JSON { get; set; }
        public int CountChild { get; set; }
    }
}
