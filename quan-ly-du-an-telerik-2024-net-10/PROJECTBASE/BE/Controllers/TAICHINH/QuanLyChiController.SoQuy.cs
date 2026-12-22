using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DANHMUC;

// 04/12/2026 lượt 22 — «Sổ quỹ» (hình Drive «sỗ quỹ»): quỹ 1111 tiền mặt / 1121 từng tài khoản, thu · chi · tồn luỹ kế, chứng từ.
// Chỉ đọc, DÙNG CHUNG quyền XEM của màn Phiếu chi (mở được từ cả Phiếu thu và Phiếu chi). SP dbo.sp_TAICHINH_SoQuy.
public partial class QuanLyChiController
{
    [HttpPost, Route("so-quy")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult SoQuyDoc(BaoCaoMauRequest request)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().SoQuy(request);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "quanlychi/so-quy: " + ex.Message)); }
    }
}
