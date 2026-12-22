using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DUAN.TienDo.Requests;

namespace FE.Controllers.DUAN
{
    // QLDA Phase 4 - action TIẾN ĐỘ / GANTT + phụ thuộc (partial QuanLyDuAnController).
    // Lớp mỏng: proxy sang BE qua PostAPI(URL_API.TIENDO_*). JS đọc { IsSuccess, Data }.
    public partial class QuanLyDuAnController
    {
        private JsonResult TienDoProxy(string url, object param)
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

        [HttpPost] public JsonResult TienDo_GetList(GetTienDoByParentRequest param) => TienDoProxy(URL_API.TIENDO_GETLIST, param);
        [HttpPost] public JsonResult TienDo_Save(TienDoRequest param) => TienDoProxy(URL_API.TIENDO_SAVE, param);
        [HttpPost] public JsonResult TienDo_Delete(DeleteTienDoRequest param) => TienDoProxy(URL_API.TIENDO_DELETE, param);

        [HttpPost] public JsonResult TienDo_PhuThuoc_GetList(GetTienDoByParentRequest param) => TienDoProxy(URL_API.TIENDO_PHUTHUOC_GETLIST, param);
        [HttpPost] public JsonResult TienDo_PhuThuoc_Save(TienDoPhuThuocRequest param) => TienDoProxy(URL_API.TIENDO_PHUTHUOC_SAVE, param);
        [HttpPost] public JsonResult TienDo_PhuThuoc_Delete(DeleteTienDoRequest param) => TienDoProxy(URL_API.TIENDO_PHUTHUOC_DELETE, param);
    }
}
