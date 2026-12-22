using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAIHOSO.Dtos;
using MODELS.DUAN.CAYHOSODUAN.Dtos;
using MODELS.DUAN.CAYHOSODUAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class CayHoSoDuAnController : BaseController<CayHoSoDuAnController>
    {
        public IActionResult Index()
        {
            var chanDong = ChanTheoDong("cayhosoduancontroller"); if (chanDong != null) return chanDong;   // 12/12/2026: dòng SYS_MENU riêng — admin phân quyền (sysmenu_dich_link_12-12.sql)
            return View("~/Views/DuAn/CayHoSoDuAn/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult IndexPartialView()
        {
            return PartialView("~/Views/DuAn/CayHoSoDuAn/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetListDuAn(GetListPagingRequest request)
        {
            try
            {
                var result = new List<MODELCayHoSoDuAn_DuAn>();
                request.PageIndex = 0;
                request.RowPerPage = int.MaxValue;
                request.TextSearch = request.TextSearch == null ? string.Empty : request.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.CAYHOSODUAN_GETLISTDUAN, request);

                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELCayHoSoDuAn_DuAn>>(dataResult.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(result);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        public IActionResult GetListLoaiHoSoByDuAnId(POSTGetListLoaiHoSoByDuAnIdRequest request)
        {
            try
            {
                var result = new List<MODELLoaiHoSo>();
                request.PageIndex = 0;
                request.RowPerPage = int.MaxValue;
                request.TextSearch = request.TextSearch == null ? string.Empty : request.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.CAYHOSODUAN_GETLISTLOAIHOSOBYDUANID, request);

                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELLoaiHoSo>>(dataResult.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(result);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        public JsonResult GetTatCaTep(POSTGetListTaiLieuPagingRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CAYHOSODUAN_GETTATCATEP, param);
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<List<MODELCayHoSoDuAn_Tep>>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        public IActionResult GetListTaiLieu([DataSourceRequest] DataSourceRequest request, POSTGetListTaiLieuPagingRequest param)
        {
            try
            {
                var result = new List<MODELCayHoSoDuAn_TaiLieu>();

                ResponseData response = this.PostAPI(URL_API.CAYHOSODUAN_GETLISTTAILIEU, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELCayHoSoDuAn_TaiLieu>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                }
                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách biểu mẫu: " + ex.Message
                });
            }
        }
    }
}
