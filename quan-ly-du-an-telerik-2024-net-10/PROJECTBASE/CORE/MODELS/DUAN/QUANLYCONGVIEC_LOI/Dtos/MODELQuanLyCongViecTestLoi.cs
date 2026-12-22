using MODELS.BASE;

namespace MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos
{
    public class MODELQuanLyCongViecTestLoi : MODELBase
    {
        public Guid Id { get; set; }
        public Guid CongViecId { get; set; }
        public Guid ChiTietCongViecId { get; set; }
        public string? TenChiTietCongViec { get; set; }
        public string? TenGoi { get; set; } = string.Empty;
        public string? MoTa { get; set; } = string.Empty;
        public DateTime? NgayFix { get; set; }
        public double SoGioFix { get; set; }
        public DateTime? NgayTest { get; set; }
        public double SoGioTest { get; set; }
        public int? MucDoId { get; set; }
        public bool IsOT { get; set; }

        public List<MODELTepDinhKem> ListTepDinhKemLoi { get; set; }
    }
}
