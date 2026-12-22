using Microsoft.AspNetCore.Mvc;
using System;

namespace FE.Controllers.DUAN
{
    // 12/12/2026: pv-2.js cũ (Phân việc / Chi tiết / Chủ đầu tư) gọi /QuanLyCongViec/ShowDetailPopup — action chưa từng có → 404 «lỗi tải công việc».
    //   pv-2.js nay gọi ShowViewPopup; giữ bí danh này cho trình duyệt còn JS cũ / link cũ. Cùng quyền + dữ liệu như ShowViewPopup.
    public partial class QuanLyCongViecController
    {
        public ActionResult ShowDetailPopup(Guid id, bool IsDashboard = false) => ShowViewPopup(id, IsDashboard);
    }
}
