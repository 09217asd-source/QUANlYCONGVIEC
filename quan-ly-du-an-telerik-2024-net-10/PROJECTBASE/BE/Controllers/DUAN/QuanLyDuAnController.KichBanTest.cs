using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DUAN;

// 04/12/2026 — Kịch bản test case / kết quả test / báo cáo tuần tester (hình Drive #47/#48/#55/#110/#111/#119/#121).
// Tab «Kịch bản test» của Lập kế hoạch. DÙNG CHUNG quyền «Quản lý dự án»: đọc (DS, CN) = XEM; ghi (LUU, KQ, XOA, TAOTUCN) = CAPNHAT.
// SQL: DOCUMENTS/DuAn/baocao_mau_hinhdrive_04-12.sql
public partial class QuanLyDuAnController
{
    private static readonly System.Collections.Generic.HashSet<string> _kbtDoc = new(System.StringComparer.OrdinalIgnoreCase) { "DS", "CN" };

    private IActionResult KbtBat(BaoCaoMauRequest r, bool ghi)
    {
        try
        {
            r ??= new();
            if (_kbtDoc.Contains(r.ThaoTac ?? "DS") == ghi) throw new System.Exception("Thao tác không đúng đường dẫn.");
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().KichBanTest(r);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "quanlyduan/kbt: " + ex.Message)); }
    }
    [HttpPost, Route("kbt")][AttributePermission(Action = ActionType.XEM)] public IActionResult KbtDoc(BaoCaoMauRequest r) => KbtBat(r, false);
    [HttpPost, Route("kbt-ghi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult KbtGhi(BaoCaoMauRequest r) => KbtBat(r, true);
}
