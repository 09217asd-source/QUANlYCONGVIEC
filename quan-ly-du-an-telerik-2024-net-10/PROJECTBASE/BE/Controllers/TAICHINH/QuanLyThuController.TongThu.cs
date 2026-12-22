using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using MODELS.TAICHINH.QUANLYTHU.Requests;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DUAN;

// 04/12/2026 — dòng «Tổng thu» dưới danh sách phiếu thu (hình Drive #72/#155): tổng theo bộ lọc, tách Tiền mặt / Chuyển khoản.
// Chỉ đọc, DÙNG CHUNG quyền XEM của màn Phiếu thu. SP mới sp_TAICHINH_QUANLYTHU_TongThu (SP danh sách cũ giữ nguyên).
public partial class QuanLyThuController
{
    [HttpPost, Route("tong-thu")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TongThuDoc(PostQuanLyThuGetListPaging request)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().TongThuPhieuThu(request);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "quanlythu/tong-thu: " + ex.Message)); }
    }
}
