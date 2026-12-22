using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM.Requests
{
    public class POSTKichBanVanHanhThuNghiemRequest : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string? SoHopDong { get; set; }

        public string? NoiDungKichBan { get; set; }

        public string? DanhGia { get; set; }

        public string? PhuLuc { get; set; }
    }
}
