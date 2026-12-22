using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_VATUTHIETBIPHANMEM_DOITUONGKIEMTRA.Dtos
{
    public class MODELVatTuThietBiPhanMem_DoiTuongKiemTra : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Đối tượng kiểm tra không được để trống")]
        public string DoiTuongKiemTra { get; set; } = null!;
    }
}
