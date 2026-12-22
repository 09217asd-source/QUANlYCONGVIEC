using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DUAN;

// 04/12/2026 — Báo cáo tiến độ tuần (hình Drive #6/#43/#49/#57/#183). Tab trong «Tiến độ dự án», DÙNG CHUNG quyền màn này:
// xem = XEM; lập/sửa/xoá báo cáo = THEMMOI (SP chỉ cho người lập hoặc quản trị sửa/xoá). SQL: DOCUMENTS/DuAn/baocao_mau_hinhdrive_04-12.sql
public partial class TienDoDuAnController
{
    private IActionResult BctdBat(BaoCaoMauRequest r, bool ghi)
    {
        try
        {
            r ??= new();
            // [06/12] XEM (đánh dấu «đã xem» báo cáo người khác gửi), KLCC (khối lượng từ chấm công), LS (lịch sử khối lượng) — Báo cáo dự án — đi đường ĐỌC: người duyệt chỉ có quyền Xem vẫn đánh dấu được
            var tt = (r.ThaoTac ?? "DS").Trim();
            bool laDoc = tt.Equals("DS", System.StringComparison.OrdinalIgnoreCase) || tt.Equals("XEM", System.StringComparison.OrdinalIgnoreCase)
                      || tt.Equals("KLCC", System.StringComparison.OrdinalIgnoreCase) || tt.Equals("LS", System.StringComparison.OrdinalIgnoreCase);   // KLCC / LS chỉ đọc
            if (laDoc == ghi) throw new System.Exception("Thao tác không đúng đường dẫn.");
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().BaoCaoTienDo(r);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "tiendoduan/bctd: " + ex.Message)); }
    }
    [HttpPost, Route("bctd")][AttributePermission(Action = ActionType.XEM)] public IActionResult BctdDoc(BaoCaoMauRequest r) => BctdBat(r, false);
    [HttpPost, Route("bctd-ghi")][AttributePermission(Action = ActionType.THEMMOI)] public IActionResult BctdGhi(BaoCaoMauRequest r) => BctdBat(r, true);
}
