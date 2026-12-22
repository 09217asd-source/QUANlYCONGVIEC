using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU.Dtos
{
    public class MODELBaoCaoKiemThu_PhamViKiemThu : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Nhóm yêu cầu kiểm thử không được để trống")]
        public string NhomYeuCauKiemThu { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Yêu cầu cụ thể không được để trống")]
        public string YeuCauCuThe { get; set; } = null!;

        [Required(AllowEmptyStrings = false, ErrorMessage = "Phạm vi kiểm thử không được để trống")]
        public string PhamViKiemThu { get; set; } = null!;
    }
}
