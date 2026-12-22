using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.DUAN;

// 16/12/2026 — «Thu – Chi (New)» (FE /QuanLyThu/ThuChiMoi): tab «Dòng tiền».
//   api/quanlythu/nganquy/{dongtien|thu-ds}: Xem «Quản lý thu» → sp_TC_NganQuy (chỉ đọc, DOCUMENTS/TaiChinh/tc_nganquy_16-12.sql).
public partial class QuanLyThuController
{
    private static readonly HashSet<string> _nganQuyDoc = new(StringComparer.OrdinalIgnoreCase) { "dongtien", "thu-ds" };

    [HttpPost, Route("nganquy/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult NganQuy(string lenh, [FromBody] System.Text.Json.JsonElement? r)
    {
        if (string.IsNullOrWhiteSpace(lenh) || !_nganQuyDoc.Contains(lenh))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_NganQuy", lenh.ToLowerInvariant(), r, nguoi);
    }
}
