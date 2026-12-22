using Azure.Core;
using BE.Helper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.HETHONG.MENU.Requests;
using MODELS.HETHONG.TAIKHOAN.Requests;
using REPONSITORY.HETHONG.MENU;

namespace BE.Controllers.HETHONG
{
    [Route("api/[controller]")]
    [ApiController]
    public class LicenseController : ControllerBase
    {
        // 06/12/2026 — chủ dự án «Bỏ hết license cũ»: đã gỡ GetCodeRegister / GetRegisterInfo / SetLicense (mã đăng ký License:Lic, SetLicense ghi
        // appsettings.json không cần đăng nhập) cùng LICENSEService. Controller chỉ còn 2 lệnh bản quyền Google Apps Script dưới đây.
        // 06/12/2026 — bản quyền kiểm thẳng từ Google Apps Script (REPONSITORY/HETHONG/BanQuyenService.cs, stateless): FE middleware hỏi theo tên miền
        // người dùng (header X-SB-Host). Không cần đăng nhập (trang đăng nhập cũng bị chặn khi chưa được phép) → chỉ trả kết quả tối thiểu.
        [HttpPost, Route("trangthai-moi")]
        [AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TrangThaiMoi([Microsoft.AspNetCore.Mvc.FromServices] REPONSITORY.HETHONG.IBanQuyenService bq)
        {
            try
            {
                var kq = bq.DanhGia(Request.Headers["X-SB-Host"].ToString());
                return Ok(new ApiOkResponse(new { kq.TrangThai, kq.LyDo, kq.HopLe, kq.BoQua, kq.Enforce, kq.ChoPhep, kq.CanhBao, kq.ConNgay, kq.Bound }));
            }
            catch (Exception ex)
            {
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // 06/12/2026 — trang /License/Waiting (FE, chưa đăng nhập) hỏi mỗi 10 giây → BE hỏi lại thẳng Google (bỏ qua bộ nhớ RAM; chống dồn 5 giây)
        [HttpPost, Route("kiem-kichhoat")]
        [AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult KiemKichHoat([Microsoft.AspNetCore.Mvc.FromServices] REPONSITORY.HETHONG.IBanQuyenService bq)
        {
            try
            {
                var kq = bq.DanhGia(Request.Headers["X-SB-Host"].ToString(), true);
                return Ok(new ApiOkResponse(new { kq.TrangThai, kq.LyDo, kq.HopLe, kq.BoQua, kq.Enforce, kq.ChoPhep, kq.CanhBao, kq.ConNgay, kq.Bound }));
            }
            catch (Exception ex)
            {
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
