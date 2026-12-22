using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA.Dtos;
using MODELS.DUAN.BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class BBKiemPhanMem_DoiTuongKiemTraController : BaseController<BBKiemPhanMem_DoiTuongKiemTraController>
    {
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTra>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.BBKIEMPHANMEM_DOITUONGKIEMTRA_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTra>>(dataResult.Data.ToString());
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
        public JsonResult Post(POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraRequest param)
        {
            try
            {

                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = PostAPI(URL_API.BBKIEMPHANMEM_DOITUONGKIEMTRA_UPDATE, param);
                    }
                    else
                    {
                        response = PostAPI(URL_API.BBKIEMPHANMEM_DOITUONGKIEMTRA_INSERT, param);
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
                ResponseData response = PostAPI(URL_API.BBKIEMPHANMEM_DOITUONGKIEMTRA_DELETE_LIST, new { ids = listSelectedId }); ;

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
