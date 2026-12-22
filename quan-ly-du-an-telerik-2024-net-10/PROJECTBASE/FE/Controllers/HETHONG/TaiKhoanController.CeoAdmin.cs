using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace FE.Controllers.HETHONG
{
    // 10/12/2026 — ceo đặt lại / xem mật khẩu tạm của tài khoản admin (menu tài khoản đầu trang). BE tự kiểm ceo/admin thật + đích cố định 'admin'.
    public partial class TaiKhoanController
    {
        [HttpPost]
        public JsonResult CeoResetMatKhauAdmin()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_CEO_RESET_MATKHAU_ADMIN, new { });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                var data = JsonConvert.DeserializeObject<MODELS.HETHONG.TAIKHOAN.Dtos.MODELResetMatKhau>(response.Data?.ToString() ?? "{}");
                return Json(new { IsSuccess = true, Message = "", MatKhau = data?.MatKhauMoi });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi đặt lại mật khẩu admin: " + ex.Message }); }
        }

        [HttpPost]
        public JsonResult CeoXemMatKhauAdmin()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_CEO_XEM_MATKHAU_ADMIN, new { });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                var data = JsonConvert.DeserializeObject<MODELS.HETHONG.TAIKHOAN.Dtos.MODELMatKhauTam>(response.Data?.ToString() ?? "{}");
                return Json(new { IsSuccess = true, Data = data });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi xem mật khẩu tạm admin: " + ex.Message }); }
        }
    }
}
