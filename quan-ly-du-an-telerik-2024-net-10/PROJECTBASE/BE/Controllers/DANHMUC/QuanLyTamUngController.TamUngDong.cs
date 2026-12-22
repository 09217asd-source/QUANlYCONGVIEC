using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.DANHMUC;

// 13/12/2026 — Tạm ứng – Quyết toán TU-A (DOCUMENTS/TaiChinh/tc_tamung_dong_13-12.sql, sp_TC_TamUng).
// api/quanlytamung/tu-doc/{tong|dong|ls} = Xem «Quản lý tạm ứng»; tu-ghi/luu-dong = Cập nhật (khoản mục / TK Nợ – Có theo dòng, không đổi số tiền).
public partial class QuanLyTamUngController
{
    private static readonly HashSet<string> _tuDoc = new(StringComparer.OrdinalIgnoreCase) { "tong", "dong", "ls" };

    [HttpPost, Route("tu-doc/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TuDongDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r)
    {
        if (string.IsNullOrWhiteSpace(lenh) || !_tuDoc.Contains(lenh))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_TamUng", lenh.ToLowerInvariant(), r, nguoi);
    }

    [HttpPost, Route("tu-ghi/{lenh}")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult TuDongGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r)
    {
        if (!string.Equals(lenh, "luu-dong", StringComparison.OrdinalIgnoreCase))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_TamUng", "luu-dong", r, nguoi);
    }
}
