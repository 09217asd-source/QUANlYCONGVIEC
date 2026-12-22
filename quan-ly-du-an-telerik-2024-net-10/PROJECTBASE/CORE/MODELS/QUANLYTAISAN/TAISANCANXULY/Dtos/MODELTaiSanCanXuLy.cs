using MODELS.BASE;

namespace MODELS.QUANLYTAISAN.TAISANCANXULY.Dtos
{
    public class MODELTaiSanCanXuLy : MODELBase
    {
        public Guid Id { get; set; }

        public Guid TaiSanId { get; set; }

        public Guid LoaiXuLyId { get; set; }

        public string? LyDo { get; set; }

        public string? DeXuat { get; set; }

        /// <summary>
        /// 1 - Chờ xử lý, 2 - Đang xử lý, 3 - Đã xử lý
        /// </summary>
        public int TinhTrangId { get; set; }

        public DateTime? NgayXuLy { get; set; }

        public string? GhiChu { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    }
}
