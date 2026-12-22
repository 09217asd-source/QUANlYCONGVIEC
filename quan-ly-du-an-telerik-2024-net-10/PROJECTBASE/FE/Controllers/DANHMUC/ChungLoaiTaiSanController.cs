using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DANHMUC.DANHMUCNHANH;
using MODELS.BASE;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class ChungLoaiTaiSanController : BaseController<ChungLoaiTaiSanController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/ChungLoaiTaiSan/Index.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
        public ActionResult GetList_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.CHUNGLOAITAISAN_GETALLFORCOMBOBOX, new GetAllRequest());
            var s = response?.Data?.ToString();
            try { return Json(string.IsNullOrWhiteSpace(s) ? new List<MODELCombobox>() : (JsonConvert.DeserializeObject<List<MODELCombobox>>(s) ?? new List<MODELCombobox>())); }
            catch { return Json(new List<MODELCombobox>()); }
        }
    
        // ===== Danh mục gọn (30/11/2026): màn Index dùng 3 action dưới =====
        public JsonResult DanhSachJson()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CHUNGLOAITAISAN_DANHSACH, new { });
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                return Json(new { IsSuccess = true, Data = JsonConvert.DeserializeObject<List<DMChungLoaiTaiSanRow>>(response.Data.ToString()) });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        [HttpPost]
        public JsonResult LuuJson(DMChungLoaiTaiSanRow param)
        {
            try
            {
                ResponseData response = this.PostAPI(param.Id == Guid.Empty ? URL_API.CHUNGLOAITAISAN_THEM : URL_API.CHUNGLOAITAISAN_SUA, param);
                if (!response.Status) return Json(new { IsSuccess = false, Message = response.Message });
                return Json(new { IsSuccess = true, Data = JsonConvert.DeserializeObject<DMChungLoaiTaiSanRow>(response.Data.ToString()) });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        [HttpPost]
        public JsonResult XoaJson(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CHUNGLOAITAISAN_XOA, new { Id = id });
                return Json(new { IsSuccess = response.Status, Message = response.Message });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
