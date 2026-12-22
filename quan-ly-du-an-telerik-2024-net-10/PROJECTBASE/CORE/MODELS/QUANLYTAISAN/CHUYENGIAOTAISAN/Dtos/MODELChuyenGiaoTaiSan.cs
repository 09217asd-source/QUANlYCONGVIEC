using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Dtos
{
    public class MODELChuyenGiaoTaiSan : MODELBase
    {
        public Guid Id { get; set; }

        public Guid TaiSanId { get; set; }

        /// <summary>
        /// Id nhân sự
        /// </summary>
        public Guid NguoiQuanLyId { get; set; }

        public bool IsXacNhan { get; set; }

        public string? GhiChu { get; set; }

        public string? ChuyenGiao_GhiChu { get; set; }

        // GET LIST PAGING
        public string? NguoiQuanLy { get; set; }

        public DateTime? NgayGiao { get; set; }

        public string FolderUpload { get; set; } = Guid.NewGuid().ToString();
        [UIHint("ClientUploadFile")]
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
    }
}
