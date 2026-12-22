using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DUAN.DuToan.Requests;

namespace FE.Controllers.DUAN
{
    // QLDA Phase 3 - action DỰ TOÁN & BOQ, thêm vào QuanLyDuAnController (partial, không controller FE mới).
    // Lớp mỏng: proxy sang BE qua PostAPI(URL_API.DUTOAN_*). JS gọi /QuanLyDuAn/DuToan_* và đọc { IsSuccess, Data }.
    public partial class QuanLyDuAnController
    {
        private JsonResult DuToanProxy(string url, object param)
        {
            try
            {
                ResponseData response = this.PostAPI(url, param);
                if (!response.Status)
                    return Json(new { IsSuccess = false, Message = response.Message });
                return Json(new { IsSuccess = true, Data = response.Data });
            }
            catch (System.Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message });
            }
        }

        [HttpPost] public JsonResult DuToan_GetList(GetDuToanByParentRequest param) => DuToanProxy(URL_API.DUTOAN_GETLIST, param);
        [HttpPost] public JsonResult DuToan_Save(DuToanRequest param) => DuToanProxy(URL_API.DUTOAN_SAVE, param);
        [HttpPost] public JsonResult DuToan_Delete(DeleteDuToanRequest param) => DuToanProxy(URL_API.DUTOAN_DELETE, param);

        [HttpPost] public JsonResult DuToan_HangMuc_GetList(GetDuToanByParentRequest param) => DuToanProxy(URL_API.DUTOAN_HANGMUC_GETLIST, param);
        [HttpPost] public JsonResult DuToan_HangMuc_Save(DuToanHangMucRequest param) => DuToanProxy(URL_API.DUTOAN_HANGMUC_SAVE, param);
        [HttpPost] public JsonResult DuToan_HangMuc_Delete(DeleteDuToanRequest param) => DuToanProxy(URL_API.DUTOAN_HANGMUC_DELETE, param);
    }
}
