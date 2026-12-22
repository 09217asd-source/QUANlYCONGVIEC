using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Dtos
{
    public class MODELGhiNhanChiPhiThucTeDuAn: MODELBase
    {
        public Guid Id { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public DateTime? NgayKeHoach { get; set; }
        public double? TongChiPhiKeHoach { get; set; }
        public double? TongGhiNhan { get; set; }
        public int? SoNhomViec { get; set; }
        /// <summary>07/12/2026: dự án của kế hoạch — cột «Nguồn chi» danh sách ghi nhận (sp_DUAN_GHINHANCHIPHITHUCTEDUAN_GetListPaging)</summary>
        public Guid? DuAnId { get; set; }
    }
}
