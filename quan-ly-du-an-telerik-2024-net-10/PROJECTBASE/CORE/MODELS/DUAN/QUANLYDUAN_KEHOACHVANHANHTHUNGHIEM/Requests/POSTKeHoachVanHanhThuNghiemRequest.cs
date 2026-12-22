using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM.Requests
{
    public class POSTKeHoachVanHanhThuNghiemRequest : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string? SoHopDong { get; set; }

        public string? MucDichPhamVi { get; set; }

        public string? YeuCauVanHanhThu { get; set; }

        public string? ToChucThucHien { get; set; }

        public string? PhuLuc { get; set; }
    }
}
