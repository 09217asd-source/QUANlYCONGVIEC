using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class KeHoachVanHanh_QuyetDinhNghiDinhController : BaseController<KeHoachVanHanh_QuyetDinhNghiDinhController>
    {
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELKeHoachVanHanhThuNghiem_QuyetDinhNghiDinh>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELKeHoachVanHanhThuNghiem_QuyetDinhNghiDinh>>(dataResult.Data.ToString());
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
        public JsonResult Post(POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhRequest param)
        {
            try
            {

                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = PostAPI(URL_API.KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH_UPDATE, param);
                    }
                    else
                    {
                        response = PostAPI(URL_API.KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH_INSERT, param);
                    }


                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit });
            }
            catch (Exception ex)
            {
                string message = "Lỗi sửa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult DeleteList(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = PostAPI(URL_API.KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH_DELETE_LIST, new { ids = listSelectedId }); ;

                return Json(new { IsSuccess = response.Status, response.Message, Data = "" });
            }
            catch (Exception ex)
            {

                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
    }
}
