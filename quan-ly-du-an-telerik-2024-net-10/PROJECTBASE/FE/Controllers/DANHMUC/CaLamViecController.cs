using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS;
using MODELS.DANHMUC.DANHMUCNHANH;
using MODELS.COMMON;
using MODELS.DANHMUC.CALAMVIEC.Request;
using MODELS.DANHMUC.Dtos;
using MODELS.DANHMUC.Requests;
using Newtonsoft.Json;
using MODELS.DANHMUC.CALAMVIEC.Dtos;
using AngleSharp.Io;
using MODELS.DANHMUC.CALAMVIEC.Dtos;
using MODELS.DANHMUC.CALAMVIEC.Request;

namespace FE.Controllers.DANHMUC
{
    public class CaLamViecController : BaseController<CaLamViecController>
    {

        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/CaLamViec/Index.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
        public ActionResult GetList_Combobox(GetAllCaLamViecRequest request)
        {
            ResponseData response = this.PostAPI(URL_API.CALAMVIEC_GETALLFORCOMBOBOX, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    
        // ===== Danh mục gọn (30/11/2026): màn Index dùng 3 action dưới =====
        public JsonResult DanhSachJson()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CALAMVIEC_DANHSACH, new { });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                return Json(new { IsSuccess = true, Data = JsonConvert.DeserializeObject<List<DMCaLamViecRow>>(response.Data.ToString()) });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        [HttpPost]
        public JsonResult LuuJson(DMCaLamViecRow param)
        {
            try
            {
                ResponseData response = this.PostAPI(param.Id == Guid.Empty ? URL_API.CALAMVIEC_THEM : URL_API.CALAMVIEC_SUA, param);
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                return Json(new { IsSuccess = true, Data = JsonConvert.DeserializeObject<DMCaLamViecRow>(response.Data.ToString()) });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        [HttpPost]
        public JsonResult XoaJson(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CALAMVIEC_XOA, new { Id = id });
                return Json(new { IsSuccess = response.Status, Message = response.Message });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}