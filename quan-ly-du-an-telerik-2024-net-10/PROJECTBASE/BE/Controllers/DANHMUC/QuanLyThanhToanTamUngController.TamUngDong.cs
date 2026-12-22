using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.DANHMUC;

// 13/12/2026 — Tạm ứng – Quyết toán TU-B (DOCUMENTS/TaiChinh/tc_tamung_dong_13-12.sql, sp_TC_TamUng lệnh tt-*).
// api/quanlythanhtoantamung/tt-doc/{tt-tong|tt-dong|tt-ls} = Xem «Thanh toán tạm ứng»; tt-ghi/tt-luu = Cập nhật (khoản mục / TK theo dòng, không đổi số tiền).
public partial class QuanLyThanhToanTamUngController
{
    private static readonly HashSet<string> _ttDoc = new(StringComparer.OrdinalIgnoreCase) { "tt-tong", "tt-dong", "tt-ls" };

    [HttpPost, Route("tt-doc/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TtDongDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r)
    {
        if (string.IsNullOrWhiteSpace(lenh) || !_ttDoc.Contains(lenh))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_TamUng", lenh.ToLowerInvariant(), r, nguoi);
    }

    [HttpPost, Route("tt-ghi/{lenh}")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult TtDongGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r)
    {
        if (!string.Equals(lenh, "tt-luu", StringComparison.OrdinalIgnoreCase))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_TamUng", "tt-luu", r, nguoi);
    }
}
