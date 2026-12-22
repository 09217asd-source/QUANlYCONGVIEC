using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;

namespace MODELS.DUAN.CAYDUAN.Dtos
{
    public class MODELCayDuAn_GiaiDoanDuAn : MODELGiaiDoanDuAn
    {
        public List<MODELCayDuAn_CongViecTrongGiaiDoan> Level3 { get; set; } = new List<MODELCayDuAn_CongViecTrongGiaiDoan>();
        public string? Level3JSON { get; set; }
        public int CountChild { get; set; }
    }
}
