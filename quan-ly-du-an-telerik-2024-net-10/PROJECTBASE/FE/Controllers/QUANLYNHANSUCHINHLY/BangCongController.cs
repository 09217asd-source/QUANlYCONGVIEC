using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Request;
using MODELS.QUANLYNHANSUCHINHLY.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    public class BangCongController : BaseController<BangCongController>
    {
        public IActionResult Index()
        {
            return View("~/Views/NhanSuDuAn/BangCong/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostBangCongRequests param)
        {
            try
            {
                var result = new List<MODELBangCong>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = int.MaxValue;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.BANGCONGCHINHLY_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELBangCong>>(dataResult.Data.ToString());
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
        public ActionResult GetListNhanSuByNoiLamViecId_Combobox(GetNhanSuComboboxRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.BANGCONGCHINHLY_NHANSUBYNOILAMVIEC_GETFORCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
