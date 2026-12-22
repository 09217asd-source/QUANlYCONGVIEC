using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.DUAN;

// 13/12/2026 — Thu – Chi › Thu: tab Tổng quan · Kế hoạch thu · Thu thực tế (DOCUMENTS/TaiChinh/DeXuat_ThuChi_PhanThu_5Hinh_13-12.md, Đợt A).
// SP cổng JSON dbo.sp_TC_Thu (DOCUMENTS/TaiChinh/tc_thu_tongquan_13-12.sql). Một nguồn: đợt thu + phiếu thu, sửa quý qua sp_DUAN_KHCP_Thu LUU.
// Quyền màn «Quản lý thu» (không tạo quyền mới):
//   api/quanlythu/tcthu-doc/{tong|ls}: Xem · tcthu-ghi/{kh-quy|trinh|da-thu}: Cập nhật · tcthu-duyet/{duyet|mokhoa}: Duyệt.
public partial class QuanLyThuController
{
    private static readonly HashSet<string> _tcThuDoc = new(StringComparer.OrdinalIgnoreCase) { "tong", "ls", "congno" };
    private static readonly HashSet<string> _tcThuGhi = new(StringComparer.OrdinalIgnoreCase) { "kh-quy", "trinh", "da-thu" };
    private static readonly HashSet<string> _tcThuDuyet = new(StringComparer.OrdinalIgnoreCase) { "duyet", "mokhoa" };

    private IActionResult TcThuGoi(HashSet<string> cho, string lenh, System.Text.Json.JsonElement? r)
    {
        if (string.IsNullOrWhiteSpace(lenh) || !cho.Contains(lenh))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
        var nguoi = SpJsonCong.NguoiDung(this);
        if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
        return SpJsonCong.Goi(this, "sp_TC_Thu", lenh.ToLowerInvariant(), r, nguoi);
    }

    [HttpPost, Route("tcthu-doc/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TcThuDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r) => TcThuGoi(_tcThuDoc, lenh, r);

    [HttpPost, Route("tcthu-ghi/{lenh}")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult TcThuGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r) => TcThuGoi(_tcThuGhi, lenh, r);

    [HttpPost, Route("tcthu-duyet/{lenh}")]
    [AttributePermission(Action = ActionType.DUYET)]
    public IActionResult TcThuDuyet(string lenh, [FromBody] System.Text.Json.JsonElement? r) => TcThuGoi(_tcThuDuyet, lenh, r);
}
