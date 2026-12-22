using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace FE.Controllers.HETHONG
{
    // Quản trị tài khoản trong TaiKhoan/Index (08/12/2026) — gọi BE qua PostAPI. Không thêm controller FE mới (partial).
    public partial class TaiKhoanController
    {
        [HttpPost]
        public JsonResult ResetMatKhau(System.Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_RESET_MATKHAU_ADMIN, new { Id = id });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                var data = JsonConvert.DeserializeObject<MODELS.HETHONG.TAIKHOAN.Dtos.MODELResetMatKhau>(response.Data?.ToString() ?? "{}");
                return Json(new { IsSuccess = true, Message = "", MatKhau = data?.MatKhauMoi });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi reset mật khẩu: " + ex.Message }); }
        }

        [HttpPost]
        public JsonResult XemMatKhauTam(System.Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_XEM_MATKHAU_TAM, new { Id = id });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                var data = JsonConvert.DeserializeObject<MODELS.HETHONG.TAIKHOAN.Dtos.MODELMatKhauTam>(response.Data?.ToString() ?? "{}");
                return Json(new { IsSuccess = true, Data = data });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi xem mật khẩu tạm: " + ex.Message }); }
        }

        [HttpPost]
        public JsonResult KhoaMo(System.Guid id, string hanhDong, string lyDo)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_KHOA_MO, new { Id = id, HanhDong = hanhDong, LyDo = lyDo });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                return Json(new { IsSuccess = true, Message = "" });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi khoá/mở tài khoản: " + ex.Message }); }
        }

        [HttpPost]
        public JsonResult KhoaTheoNghi(bool chayThat)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_KHOA_THEO_NGHI, new { ChayThat = chayThat });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                var data = JsonConvert.DeserializeObject<System.Collections.Generic.List<MODELS.HETHONG.TAIKHOAN.Dtos.MODELKhoaNghi>>(response.Data?.ToString() ?? "[]");
                return Json(new { IsSuccess = true, Data = data });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi khoá theo nhân sự nghỉ: " + ex.Message }); }
        }

        [HttpPost]
        public JsonResult DongBoTuNS(System.Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_DONGBO_TU_NS, new { Id = id });
                return Json(new { IsSuccess = response.Status, Message = response.Message });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi đồng bộ từ hồ sơ: " + ex.Message }); }
        }

        [HttpPost]
        public JsonResult RaSoatTrung()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_RASOAT_TRUNG, new { });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                var data = JsonConvert.DeserializeObject<System.Collections.Generic.List<MODELS.HETHONG.TAIKHOAN.Dtos.MODELRaSoatTrung>>(response.Data?.ToString() ?? "[]");
                return Json(new { IsSuccess = true, Data = data });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi rà soát: " + ex.Message }); }
        }

        [HttpPost]
        public JsonResult GanLaiNSGoiY(System.Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GANLAI_NS_GOIY, new { Id = id });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                var data = JsonConvert.DeserializeObject<System.Collections.Generic.List<MODELS.HETHONG.TAIKHOAN.Dtos.MODELNSGoiY>>(response.Data?.ToString() ?? "[]");
                return Json(new { IsSuccess = true, Data = data });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi gợi ý hồ sơ: " + ex.Message }); }
        }

        [HttpPost]
        public JsonResult GanLaiNS(System.Guid id, System.Guid nhanSuId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GANLAI_NS, new { Id = id, NhanSuId = nhanSuId });
                return Json(new { IsSuccess = response.Status, Message = response.Message });
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi gắn lại hồ sơ: " + ex.Message }); }
        }
    }
}
