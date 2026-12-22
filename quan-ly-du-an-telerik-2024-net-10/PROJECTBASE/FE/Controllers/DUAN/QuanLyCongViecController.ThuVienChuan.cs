using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using System;

namespace FE.Controllers.DUAN
{
    // 11/12/2026: Thư viện công việc chuẩn — bộ chọn mẫu ở popup Giao việc (lệnh ds · ganmoi · maviec).
    // Quyền quản trị (luu/ngung/gannhan…) do BE xét theo quyền sẵn có màn «Quy chế lương – thưởng & KPI»; không thêm quyền mới.
    public partial class QuanLyCongViecController
    {
        [HttpPost] public IActionResult ThuVienChuan(string lenh, Guid? congViecId, string? duLieu)
            => GctdProxy(URL_API.QCV_THUVIEN, new { Lenh = lenh, CongViecId = congViecId, DuLieu = duLieu });
    }
}
