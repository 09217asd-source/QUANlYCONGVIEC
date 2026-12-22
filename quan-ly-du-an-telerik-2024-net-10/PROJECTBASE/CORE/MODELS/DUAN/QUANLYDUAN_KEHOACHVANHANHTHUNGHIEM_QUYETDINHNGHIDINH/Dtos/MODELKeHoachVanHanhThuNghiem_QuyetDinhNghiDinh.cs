using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH.Dtos
{
    public class MODELKeHoachVanHanhThuNghiem_QuyetDinhNghiDinh : MODELBase
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Quyết định, nghị định không được để trống")]
        public string QuyetDinhNghiDinh { get; set; } = null!;
    }
}
