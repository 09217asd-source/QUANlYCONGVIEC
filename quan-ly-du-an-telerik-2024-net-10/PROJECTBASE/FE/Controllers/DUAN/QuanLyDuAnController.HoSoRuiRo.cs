using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DUAN.HoSoRuiRo.Requests;

namespace FE.Controllers.DUAN
{
    // QLDA Phase 5 - action HỒ SƠ PHÁP LÝ + nhật ký + rủi ro (partial QuanLyDuAnController).
    // Lớp mỏng: proxy sang BE qua PostAPI(URL_API.{HOSOPHAPLY,NHATKY,RUIRO}_*). JS đọc { IsSuccess, Data }.
    public partial class QuanLyDuAnController
    {
        private JsonResult HoSoRuiRoProxy(string url, object param)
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

        [HttpPost] public JsonResult HoSo_GetList(GetByDuAnRequest param) => HoSoRuiRoProxy(URL_API.HOSOPHAPLY_GETLIST, param);
        [HttpPost] public JsonResult HoSo_Save(HoSoPhapLyRequest param) => HoSoRuiRoProxy(URL_API.HOSOPHAPLY_SAVE, param);
        [HttpPost] public JsonResult HoSo_Delete(DeleteHoSoRuiRoRequest param) => HoSoRuiRoProxy(URL_API.HOSOPHAPLY_DELETE, param);

        [HttpPost] public JsonResult NhatKy_GetList(GetByDuAnRequest param) => HoSoRuiRoProxy(URL_API.NHATKY_GETLIST, param);
        [HttpPost] public JsonResult NhatKy_Save(NhatKyRequest param) => HoSoRuiRoProxy(URL_API.NHATKY_SAVE, param);
        [HttpPost] public JsonResult NhatKy_Delete(DeleteHoSoRuiRoRequest param) => HoSoRuiRoProxy(URL_API.NHATKY_DELETE, param);

        [HttpPost] public JsonResult RuiRo_GetList(GetByDuAnRequest param) => HoSoRuiRoProxy(URL_API.RUIRO_GETLIST, param);
        [HttpPost] public JsonResult RuiRo_Save(RuiRoRequest param) => HoSoRuiRoProxy(URL_API.RUIRO_SAVE, param);
        [HttpPost] public JsonResult RuiRo_Delete(DeleteHoSoRuiRoRequest param) => HoSoRuiRoProxy(URL_API.RUIRO_DELETE, param);
    }
}
