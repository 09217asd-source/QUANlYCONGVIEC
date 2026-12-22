using MODELS.BASE;

namespace MODELS.DUAN.CAYDUAN.CHIPHI.Dtos
{
    public class MODELCayDuAn_ChiPhi : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public Guid LoaiChiPhiId { get; set; }

        public string? LoaiChiPhi_TenGoi { get; set; }

        public double DonGiaThucTe { get; set; }

        public double SoLuong { get; set; }

        public double ThanhTien { get; set; }

        public string? GhiChu { get; set; }

        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    }
}
