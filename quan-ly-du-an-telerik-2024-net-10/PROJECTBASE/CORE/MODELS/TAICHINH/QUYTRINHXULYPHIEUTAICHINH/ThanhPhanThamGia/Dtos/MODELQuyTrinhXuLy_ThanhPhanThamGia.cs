using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.ThanhPhanThamGia.Dtos
{
    public class MODELQuyTrinhXuLy_ThanhPhanThamGia : MODELBase
    {
        public Guid Id { get; set; } = Guid.NewGuid();

        public Guid QuyTrinhId { get; set; }

        public Guid UserId { get; set; }
        public string? UserName { get; set; }
        [UIHint("ClientUser")]
        public MODELCombobox? ClientUser { get; set; } = new MODELCombobox();

        [UIHint("ClientLevel")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Level không được để trống")]
        public int Level { get; set; }

        public int VaiTroId { get; set; }
        public string? VaiTro { get; set; }
        [UIHint("ClientVaiTro")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Vai trò không được để trống")]
        public MODELCombobox? ClientVaiTro { get; set; } = new MODELCombobox();

        [UIHint("ClientIsDefaultTruongPhong")]
        public bool IsDefaultTruongPhong { get; set; }
    }
}
