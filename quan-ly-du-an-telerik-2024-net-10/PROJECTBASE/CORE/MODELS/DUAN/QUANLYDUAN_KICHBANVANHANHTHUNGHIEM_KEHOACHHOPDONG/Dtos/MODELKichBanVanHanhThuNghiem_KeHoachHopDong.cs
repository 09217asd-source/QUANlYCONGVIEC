using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG.Dtos
{
    public class MODELKichBanVanHanhThuNghiem_KeHoachHopDong : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Kế hoạch, hợp đồng không được để trống")]
        public string KeHoachHopDong { get; set; } = null!;
    }
}
