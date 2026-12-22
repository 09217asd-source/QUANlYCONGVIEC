using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.DANHMUC;

// 13/12/2026 — Thu – Chi › Chi (Chi-A): tab Tổng quan chi · Chi phí thực tế (DOCUMENTS/TaiChinh/DeXuat_ThuChi_PhanChi_4Hinh_13-12.md).
// SP cổng JSON dbo.sp_TC_Chi (DOCUMENTS/TaiChinh/tc_chi_tongquan_13-12.sql) — CHỈ ĐỌC. Quyền Xem màn «Quản lý chi» (không tạo quyền mới).
public partial class QuanLyChiController
{
    private static readonly HashSet<string> _tcChiDoc = new(StringComparer.OrdinalIgnoreCase) { "tong", "ds" };

    [HttpPost, Route("tcchi-doc/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TcChiDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r)
    {
        if (string.IsNullOrWhiteSpace(lenh) || !_tcChiDoc.Contains(lenh))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_Chi", lenh.ToLowerInvariant(), r, nguoi);
    }

    // 13/12 Chi-B: tab «Kế hoạch chi» — phân bổ định phí về dự án theo giờ công (dbo.sp_TC_KeHoachChi, DOCUMENTS/TaiChinh/tc_chi_kehoach_dinhphi_13-12.sql)
    private static readonly HashSet<string> _tcChiKhDoc = new(StringComparer.OrdinalIgnoreCase) { "doc", "ls" };
    private static readonly HashSet<string> _tcChiKhGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "phuchoi" };

    [HttpPost, Route("tcchi-kh/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TcChiKhDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r)
    {
        if (string.IsNullOrWhiteSpace(lenh) || !_tcChiKhDoc.Contains(lenh))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_KeHoachChi", lenh.ToLowerInvariant(), r, nguoi);
    }

    [HttpPost, Route("tcchi-kh-ghi/{lenh}")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult TcChiKhGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r)
    {
        if (string.IsNullOrWhiteSpace(lenh) || !_tcChiKhGhi.Contains(lenh))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_KeHoachChi", lenh.ToLowerInvariant(), r, nguoi);
    }
}
