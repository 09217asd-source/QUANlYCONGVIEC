using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DANHMUC;

// 04/12/2026 — Đăng ký đi công tác: dự trù chi phí + người duyệt (hình Drive #22/23). Bảng riêng DANGKYLICHCONGTAC_DUTRU (bảng EF giữ nguyên).
// DÙNG CHUNG quyền màn «Đăng ký lịch công tác»: xem/danh sách/duyệt = XEM (SP chỉ cho người được chọn duyệt hoặc quản trị duyệt);
// lưu/trình = THEMMOI (SP chặn sửa khi đã duyệt, trừ quản trị). SQL: DOCUMENTS/DuAn/congtac_dutru_nguoiduyet_04-12.sql
public partial class DangKyLichCongTac_ThanhPhanController
{
    private IActionResult DuTruBat(BaoCaoMauRequest r, bool ghi)
    {
        try
        {
            r ??= new();
            if (string.Equals(r.ThaoTac ?? "DS", "LUU", System.StringComparison.OrdinalIgnoreCase) != ghi) throw new System.Exception("Thao tác không đúng đường dẫn.");
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().DuTruCongTac(r);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "dutru: " + ex.Message)); }
    }
    [HttpPost, Route("dutru")][AttributePermission(Action = ActionType.XEM)] public IActionResult DuTruDoc(BaoCaoMauRequest r) => DuTruBat(r, false);
    [HttpPost, Route("dutru-ghi")][AttributePermission(Action = ActionType.THEMMOI)] public IActionResult DuTruGhi(BaoCaoMauRequest r) => DuTruBat(r, true);
}
