using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DUAN.DinhKem.Requests;

namespace FE.Controllers.DUAN
{
    // QLDA Phase 7 - action ĐÍNH KÈM DÙNG CHUNG (partial QuanLyDuAnController).
    // Proxy sang BE qua PostAPI(URL_API.DINHKEM_*). JS đọc { IsSuccess, Data }.
    public partial class QuanLyDuAnController
    {
        private JsonResult DinhKemProxy(string url, object param)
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

        [HttpPost] public JsonResult DinhKem_GetList(GetDinhKemRequest param) => DinhKemProxy(URL_API.DINHKEM_GETLIST, param);
        [HttpPost] public JsonResult DinhKem_Save(SaveDinhKemRequest param) => DinhKemProxy(URL_API.DINHKEM_SAVE, param);
        [HttpPost] public JsonResult DinhKem_Delete(DeleteDinhKemRequest param) => DinhKemProxy(URL_API.DINHKEM_DELETE, param);
    }
}
