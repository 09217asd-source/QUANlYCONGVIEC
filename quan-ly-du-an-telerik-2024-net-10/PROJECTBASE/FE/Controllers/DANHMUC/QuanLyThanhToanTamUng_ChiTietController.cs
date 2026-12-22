using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class QuanLyThanhToanTamUng_ChiTietController : BaseController<QuanLyThanhToanTamUng_ChiTietController>
    {
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostThanhToanTamUngChiTietGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELThanhToanTamUngChiTiet>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYTHANHTOANTAMUNG_CHITIET_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELThanhToanTamUngChiTiet>>(dataResult.Data.ToString());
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
        public JsonResult Post(PostThanhToanTamUngChiTietRequest param)
        {
            try
            {

                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = PostAPI(URL_API.QUANLYTHANHTOANTAMUNG_CHITIET_UPDATE, param);
                    }
                    else
                    {
                        response = PostAPI(URL_API.QUANLYTHANHTOANTAMUNG_CHITIET_INSERT, param);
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
                ResponseData response = PostAPI(URL_API.QUANLYTHANHTOANTAMUNG_CHITIET_DELETELIST, new { ids = listSelectedId }); ;

                return Json(new { IsSuccess = response.Status, response.Message, Data = "" });
            }
            catch (Exception ex)
            {

                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult SaoChepChiTietTuTamUng(Guid thanhToanTamUngId, Guid tamUngId)
        {
            var response = PostAPI(URL_API.QUANLYTHANHTOANTAMUNG_CHITIET_SAOCHEP, new { ThanhToanTamUngId = thanhToanTamUngId, TamUngId = tamUngId });
            return Json(new { IsSuccess = response.Status, Message = response.Message });
        }
    }
}
