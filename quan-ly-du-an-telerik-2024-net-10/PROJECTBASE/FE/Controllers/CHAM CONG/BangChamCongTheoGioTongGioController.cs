using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using MODELS.THONGKE.BangChamCongTheoGio.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.NGHIEPVU.NHOMQUANLYNHANSU
{
    public class BangChamCongTheoGioController : BaseController<BangChamCongTheoGioController>
    {
        public IActionResult Index()
        {
            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
            return View("~/Views/NghiepVu/NhomQuanLyNhanSu/BangChamCongTheoGio/Index.cshtml", GetPhanQuyen());
        }
        [HttpPost]
        public ActionResult Excel_Export_Save(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);

            return File(fileContents, contentType, fileName);
        }

        /// <summary>Số liệu xem trực tiếp, không tạo tệp</summary>
        [HttpPost]
        public IActionResult DuLieu(GetListBangChamCongTheoGioRequest param)
        {
            var r = PostAPI(URL_API.BANGCHAMCONGTHEOGIO_DULIEU, param);
            return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, r.Message, r.Data }), "application/json");
        }

        public IActionResult ExportExcel(GetListBangChamCongTheoGioRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                response = PostAPI(URL_API.BANGCHAMCONGTHEOGIOCOTONGGIO_EXPORT, param);
                if (response.Status)
                {
                    var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                    response.Data = new
                    {
                        Host = GetBEFileUrl(),
                        DocumentUrl = result.Data.ToString()
                    };
                }
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = MODELS.COMMON.CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống");
            }
            return Json(response);
        }
        public JsonResult Combobox_Nam()
        {
            var result = new List<SelectListItem>();
            for (var i = DateTime.Now.Year; i >= DateTime.Now.Year - 150; i--)
            {
                result.Add(new SelectListItem
                {
                    Value = i.ToString(),
                    Text = i.ToString()
                });
            }

            return Json(result);
        }
    }
}
