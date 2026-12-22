using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DUAN.KeHoachVon.Requests;

namespace FE.Controllers.DUAN
{
    // QLDA Phase 3 - action KẾ HOẠCH VỐN + giải ngân (partial QuanLyDuAnController).
    // Lớp mỏng: proxy sang BE qua PostAPI(URL_API.KEHOACHVON_* / GIAINGAN_*). JS đọc { IsSuccess, Data }.
    public partial class QuanLyDuAnController
    {
        private JsonResult KeHoachVonProxy(string url, object param)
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

        [HttpPost] public JsonResult KeHoachVon_GetList(GetKeHoachVonByParentRequest param) => KeHoachVonProxy(URL_API.KEHOACHVON_GETLIST, param);
        [HttpPost] public JsonResult KeHoachVon_Save(KeHoachVonRequest param) => KeHoachVonProxy(URL_API.KEHOACHVON_SAVE, param);
        [HttpPost] public JsonResult KeHoachVon_Delete(DeleteKeHoachVonRequest param) => KeHoachVonProxy(URL_API.KEHOACHVON_DELETE, param);

        [HttpPost] public JsonResult GiaiNgan_GetList(GetKeHoachVonByParentRequest param) => KeHoachVonProxy(URL_API.GIAINGAN_GETLIST, param);
        [HttpPost] public JsonResult GiaiNgan_Save(GiaiNganRequest param) => KeHoachVonProxy(URL_API.GIAINGAN_SAVE, param);
        [HttpPost] public JsonResult GiaiNgan_Delete(DeleteKeHoachVonRequest param) => KeHoachVonProxy(URL_API.GIAINGAN_DELETE, param);
    }
}
