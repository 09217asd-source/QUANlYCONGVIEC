using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.THONGKE.QUANLYCHI.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.THONGKE
{
    public class ThongKeQuanLyChiController : BaseController<ThongKeQuanLyChiController>
    {
        public IActionResult Index()
        {
            ViewBag.DocViewerUrl = GetDocviewerUrl();
            ViewBag.BEFileUrl = GetBEFileUrl();
            return View("~/Views/ThongKe/QuanLyChi/Index.cshtml");
        }
        public IActionResult ExportExcel(POSTThongKeQuanLyChiGetListPagingRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                response = this.PostAPI(URL_API.THONGKEQUANLYCHI_EXPORT, param);
                if (!response.Status)
                {
                    return Json(response);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                if (result.Status)
                {
                    response.Data = new
                    {
                        Host = GetBEFileUrl(),
                        DocumentUrl = result.Data.ToString()
                    };
                }
                return Json(response);
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = "lỗi không xuất file" + ex.Message;
            }

            return Json(response);
        }
    }
}
