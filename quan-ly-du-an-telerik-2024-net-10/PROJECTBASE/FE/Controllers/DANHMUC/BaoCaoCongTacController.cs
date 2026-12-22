using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.BAOCAOCONGTAC.Dtos;
using MODELS.DANHMUC.BAOCAOCONGTAC.Requests;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;

using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class BaoCaoCongTacController : BaseController<BaoCaoCongTacController>
    {
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostBaoCaoCongTacGetListRequest param)
        {
            try
            {
                var result = new List<MODELBaoCaoCongTac>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                Console.WriteLine(JsonConvert.SerializeObject(param, Formatting.Indented));

                ResponseData response = this.PostAPI(URL_API.BAOCAOCONGTAC_GETLIST, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELBaoCaoCongTac>>(dataResult.Data.ToString());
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
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, [FromBody] List<PostBaoCaoCongTacRequest> param)
        {
            try
            {
                if (param != null && param.Any() && ModelState.IsValid)
                {
                    ResponseData response;
                    foreach (var item in param)
                    {
                        if (item.IsEdit)
                        {
                            response = this.PostAPI(URL_API.BAOCAOCONGTAC_UPDATE, item);
                        }
                        else
                        {
                            response = this.PostAPI(URL_API.BAOCAOCONGTAC_INSERT, item);
                        }
                        if (!response.Status)
                        {
                            return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                        }
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "Success" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }


        [HttpPost]
        public JsonResult Delete([DataSourceRequest] DataSourceRequest dataSourceRequest, List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.BAOCAOCONGTAC_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
    }
}
