using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.DUAN;

// 06/12/2026 — Theo Google Sheet vận hành («BC cuối mỗi tháng»): việc chốt cuối tháng theo người, hạn, cách xử lý trễ, đếm lỗi.
// SP cổng JSON dbo.sp_CV_CUOITHANG (DOCUMENTS/CongViec/viec_cuoithang_06-12.sql). Quyền màn «Quản lý công việc» (không tạo quyền mới):
//   cuoithang-doc/{lệnh}: Xem (chỉ thấy việc của mình) · cuoithang-ghi/{lệnh}: Xem (đánh dấu việc CỦA MÌNH — SQL kiểm người được giao)
//   cuoithang-ql/{lệnh}: Duyệt → @iQuanLy=1 (xem tất cả, sửa mẫu, đánh dấu hộ, bỏ lỗi). ceo/admin luôn là quản lý (SQL).
public partial class QuanLyCongViecController
{
    private static readonly HashSet<string> _ctDoc = new(StringComparer.OrdinalIgnoreCase) { "ds", "ls" };
    private static readonly HashSet<string> _ctGhi = new(StringComparer.OrdinalIgnoreCase) { "xong" };
    private static readonly HashSet<string> _ctQl = new(StringComparer.OrdinalIgnoreCase) { "ds", "ls", "xong", "boloi", "mau-ds", "mau-luu", "cauhinh-luu" };

    private IActionResult CuoiThangGoi(HashSet<string> cho, string lenh, System.Text.Json.JsonElement? r, bool quanLy)
    {
        if (string.IsNullOrWhiteSpace(lenh) || !cho.Contains(lenh))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_CV_CUOITHANG", lenh.ToLowerInvariant(), r, nguoi, quanLy);
    }

    [HttpPost, Route("cuoithang-doc/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult CuoiThangDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r) => CuoiThangGoi(_ctDoc, lenh, r, false);

    [HttpPost, Route("cuoithang-ghi/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult CuoiThangGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r) => CuoiThangGoi(_ctGhi, lenh, r, false);

    [HttpPost, Route("cuoithang-ql/{lenh}")]
    [AttributePermission(Action = ActionType.DUYET)]
    public IActionResult CuoiThangQl(string lenh, [FromBody] System.Text.Json.JsonElement? r) => CuoiThangGoi(_ctQl, lenh, r, true);
}
