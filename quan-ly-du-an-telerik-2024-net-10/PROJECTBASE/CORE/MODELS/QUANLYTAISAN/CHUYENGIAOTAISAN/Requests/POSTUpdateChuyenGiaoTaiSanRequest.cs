using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Requests
{
    public class POSTUpdateChuyenGiaoTaiSanRequest : BaseRequest
    {
        public Guid Id { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Tài sản không được để trống")]
        public Guid TaiSanId { get; set; }

        /// <summary>
        /// Id nhân sự
        /// </summary>
        [Required(AllowEmptyStrings = false, ErrorMessage = "Người quản lý không được để trống")]
        public Guid NguoiQuanLyId { get; set; }

        public bool IsXacNhan { get; set; }

        public string? GhiChu { get; set; }

        public string? TepDinhKemIDs { get; set; }

        public List<MODELTepDinhKem> ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
    }
}
