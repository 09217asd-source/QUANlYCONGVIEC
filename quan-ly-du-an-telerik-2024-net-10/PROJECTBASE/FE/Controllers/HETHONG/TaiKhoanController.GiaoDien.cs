using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace FE.Controllers.HETHONG
{
    // 11/12/2026 — giao diện từng tài khoản: trang nào cũng gửi lựa chọn giao diện của người đăng nhập (site.js),
    // TaiKhoan/Index hiện cột «Giao diện» cho quản trị. Không thêm controller FE mới (partial).
    public partial class TaiKhoanController
    {
        [HttpPost]
        public JsonResult GiaoDienLuu(string theme, string phongChu, string coChu, string nen, string matDo)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GIAODIEN_LUU, new { Theme = theme, PhongChu = phongChu, CoChu = coChu, Nen = nen, MatDo = matDo });
                return Json(new { IsSuccess = response.Status });
            }
            catch (System.Exception) { return Json(new { IsSuccess = false }); }
        }

        [HttpPost]
        public JsonResult GiaoDienDs()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GIAODIEN_DS, new { });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                var ds = JsonConvert.DeserializeObject<System.Collections.Generic.List<MODELS.HETHONG.TAIKHOAN.Dtos.MODELTaiKhoanGiaoDien>>(response.Data?.ToString() ?? "[]");
                return Json(new { IsSuccess = true, Data = ds });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi đọc giao diện tài khoản: " + ex.Message }); }
        }

        [HttpPost]
        public JsonResult NguoiQuanLyDsTatCa()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_NGUOIQUANLY_DS, new { });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                var ds = JsonConvert.DeserializeObject<System.Collections.Generic.List<MODELS.HETHONG.TAIKHOAN.Dtos.MODELTaiKhoanNguoiQuanLyNho>>(response.Data?.ToString() ?? "[]");
                return Json(new { IsSuccess = true, Data = ds });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi đọc người quản lý: " + ex.Message }); }
        }
    }
}
