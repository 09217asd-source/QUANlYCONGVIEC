using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.LIENTHONG.Dtos;
using MODELS.LIENTHONG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.LIENTHONG
{
    public class LienThongMayChamCongController : BaseController<LienThongMayChamCongController>
    {
        public IActionResult Index()
        {
            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
            return View("/Views/LienThongMayChamCong/NhanViecSauKhiCheckIn.cshtml");
        }

        public IActionResult ShowPopupCongViec(GetListCongViecFromChamCongRequest request)
        {
            return PartialView("~/Views/LienThongMayChamCong/PopupCongViec.cshtml", request);
        }

        public IActionResult GetListCongViec([DataSourceRequest] DataSourceRequest request, GetListCongViecFromChamCongRequest param)
        {
            try
            {
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize == 0 ? int.MaxValue : request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.LIENTHONG_MAYCHAMCONG_GETLISTCONGVIEC, param);

                DataSourceResult dataSourceResult = new DataSourceResult();
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    var result = JsonConvert.DeserializeObject<List<MODELDataChamCong_CongViec>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        [HttpPost]
        public JsonResult XacNhanCongViecForAll(XacNhanCongViecFromChamCongForAllRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.LIENTHONG_MAYCHAMCONG_XACNHANCONGVIECFORALL, request);
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
    }
}
