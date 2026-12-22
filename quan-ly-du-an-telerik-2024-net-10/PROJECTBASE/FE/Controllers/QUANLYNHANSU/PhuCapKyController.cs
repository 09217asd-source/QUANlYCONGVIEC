using FE.Constants;
using FE.Models;
using MODELS;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class PhuCapKyController : BaseController<PhuCapKyController>
    {
        public IActionResult Index()
        {
            var chanDong = ChanTheoDong("phucapkycontroller"); if (chanDong != null) return chanDong;   // 12/12/2026: dòng SYS_MENU riêng — admin phân quyền (sysmenu_dich_link_12-12.sql)
            return View("~/Views/QuanLyNhanSu/PhuCapKy/Index.cshtml", GetPhanQuyen());
        }

        [HttpPost]
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostPayrollGetListPagingRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.PHUCAPKY_GETLIST, param);
                if (response != null && response.Status && response.Data != null)
                {
                    var paging = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    var data = JsonConvert.DeserializeObject<List<MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests.PhuCapKyRowModel>>(paging.Data.ToString()) ?? new List<MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests.PhuCapKyRowModel>();
                    return Json(data.ToDataSourceResult(request));
                }
            }
            catch { }
            return Json(new List<MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests.PhuCapKyRowModel>().ToDataSourceResult(request));
        }

        [HttpPost]
        public IActionResult Save([FromBody] PostPhuCapKySaveRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.PHUCAPKY_SAVE, request);
                return Json(new { error = !(response?.Status ?? false), message = response?.Message ?? "" });
            }
            catch (Exception ex)
            {
                return Json(new { error = true, message = ex.Message });
            }
        }
    }
}
