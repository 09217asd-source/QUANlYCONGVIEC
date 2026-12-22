using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.DUAN;

// 06/12/2026 — Theo Google Sheet vận hành («HS thu chi tiền», «Hồ sơ về», «gửi thư»): theo dõi thu & hồ sơ lưu theo người phụ trách,
// lịch chi tiền trong tháng + địa chỉ nhận bản lưu (HT_CAUHINH_CHUNG 'TC_VANHANH'). SP cổng JSON dbo.sp_TC_THU_THEODOI
// (DOCUMENTS/TaiChinh/theodoi_thu_lichchi_06-12.sql). Quyền màn «Quản lý thu» (không tạo quyền mới):
//   api/quanlythu/thu-doc/{lệnh}: Xem · thu-ghi/{lệnh}: Cập nhật · thu-xoa/{lệnh}: Xoá.
public partial class QuanLyThuController
{
    private static readonly HashSet<string> _thuDoc = new(StringComparer.OrdinalIgnoreCase) { "cauhinh", "chon", "ds", "ls" };
    private static readonly HashSet<string> _thuGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "nhap-dot", "phuchoi", "cauhinh-luu" };
    private static readonly HashSet<string> _thuXoa = new(StringComparer.OrdinalIgnoreCase) { "xoa" };

    private IActionResult TheoDoiThuGoi(HashSet<string> cho, string lenh, System.Text.Json.JsonElement? r)
    {
        if (string.IsNullOrWhiteSpace(lenh) || !cho.Contains(lenh))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_THU_THEODOI", lenh.ToLowerInvariant(), r, nguoi);
    }

    [HttpPost, Route("thu-doc/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TheoDoiThuDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r) => TheoDoiThuGoi(_thuDoc, lenh, r);

    [HttpPost, Route("thu-ghi/{lenh}")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult TheoDoiThuGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r) => TheoDoiThuGoi(_thuGhi, lenh, r);

    [HttpPost, Route("thu-xoa/{lenh}")]
    [AttributePermission(Action = ActionType.XOA)]
    public IActionResult TheoDoiThuXoa(string lenh, [FromBody] System.Text.Json.JsonElement? r) => TheoDoiThuGoi(_thuXoa, lenh, r);
}
