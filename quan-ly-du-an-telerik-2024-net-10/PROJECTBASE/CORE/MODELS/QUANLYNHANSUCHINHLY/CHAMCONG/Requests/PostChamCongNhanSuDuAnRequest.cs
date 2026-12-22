using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests
{
    public class PostChamCongNhanSuDuAnRequest: BaseRequest
    {
        public Guid Id { get; set; }
        public Guid? DuAnId { get; set; }
        public string? DuAn { get; set; }
        public Guid? PhongBanId { get; set; }
        public string? PhongBan { get; set; }
        public Guid? NhanSuId { get; set; }
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public DateTime? NgayChamCong { get; set; }
        public Guid? NoiLamViecId { get; set; }
        public string? NoiLamViec { get; set; }
        public List<PostChamCongNhanSuDuAn_CongViecRequest> CongViecs { get; set; } = new List<PostChamCongNhanSuDuAn_CongViecRequest>();
        public string DataCongViecs { get; set; } = string.Empty;
        /// <summary>06/12/2026 — người dùng đã xác nhận: xoá số của dòng còn chứng từ đính kèm (CCCV) thì xoá mềm luôn tệp.</summary>
        public bool XoaKemChungTu { get; set; }
        /// <summary>07/12/2026 — lý do sửa khi tháng đã chốt / chi (bắt buộc nếu tháng đã chốt).</summary>
        public string? LyDoSauChi { get; set; }
    }
}
