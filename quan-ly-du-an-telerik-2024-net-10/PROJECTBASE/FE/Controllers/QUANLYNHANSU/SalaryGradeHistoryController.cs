using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class SalaryGradeHistoryController : BaseController<SalaryGradeHistoryController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/SalaryGradeHistory/Index.cshtml", new SalaryGradeHistoryModel());
        }

        public IActionResult GetListPaging([DataSourceRequest] DataSourceRequest request, PostSalaryGradeHistoryGetListPagingRequest param)
        {
            try
            {
                var result = new List<SalaryGradeHistoryModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_QUATRINHLUONG_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<SalaryGradeHistoryModel>>(dataResult.Data.ToString());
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
        [HttpGet]
        public IActionResult PopupEditor(Guid? id = null, bool isCopy = false)
        {
            var model = new SalaryGradeHistoryModel
            {
                TuNgay = DateTime.Today,
                IsActived = true
            };

            try
            {
                if (id.HasValue && id.Value != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(
                        URL_API.THONGTINNHANSU_QUATRINHLUONG_GETBYID,
                        new { Id = id.Value }
                    );

                    if (response != null && response.Status && response.Data != null)
                    {
                        var data = JsonConvert.DeserializeObject<SalaryGradeHistoryModel>(
                            response.Data.ToString()
                        );

                        if (data != null)
                        {
                            model = data;
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
            }

            return PartialView(
                "~/Views/QuanLyNhanSu/SalaryGradeHistory/_PopupEditor.cshtml",
                model
            );
        }




        [HttpPost]
        public IActionResult Save(SalaryGradeHistoryModel request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_QUATRINHLUONG_SAVE, request);

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(obj ?? new StoreResultModel
            {
                Success = false,
                Message = "Không thể lưu dữ liệu."
            });

        }

        [HttpPost]
        public IActionResult Delete(Guid id)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_QUATRINHLUONG_DELETE, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(obj ?? new StoreResultModel
            {
                Success = false,
                Message = "Không thể lưu dữ liệu."
            });

        }


        [HttpGet]
        public IActionResult GetTimeline(Guid nhanSuId)
        {

            List<SalaryGradeHistoryModel> obj = new List<SalaryGradeHistoryModel>();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_QUATRINHLUONG_TIMELINE, new { Id = nhanSuId });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<List<SalaryGradeHistoryModel>>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(obj ?? new List<SalaryGradeHistoryModel>());

        }

        [HttpGet]
        public IActionResult GetSummary()
        {

            SalaryGradeDashboardSummaryModel obj = new SalaryGradeDashboardSummaryModel();
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_QUATRINHLUONG_SUMARY, new GetAllRequest());

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<SalaryGradeDashboardSummaryModel>(response.Data.ToString());
            }

            return Json(new
            {
                success = !response.Status,
                message = response.Message,
                data = obj
            });

        }


        public IActionResult GetAIDeXuat([DataSourceRequest] DataSourceRequest request, PostMucLuongCoSoGetListPagingRequest param)
        {
            try
            {
                var result = new List<SalaryGradeAlertModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_QUATRINHLUONG_AI_SUGGESTION, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<SalaryGradeAlertModel>>(dataResult.Data.ToString());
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
        public IActionResult GetCanhBao([DataSourceRequest] DataSourceRequest request, PostMucLuongCoSoGetListPagingRequest param)
        {
            try
            {
                var result = new List<SalaryGradeAlertModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_QUATRINHLUONG_AI_SUGGESTION, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<SalaryGradeAlertModel>>(dataResult.Data.ToString());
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
        public IActionResult Approve(ApproveSalaryGradeRequest request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_QUATRINHLUONG_SALARY_GRADE, request);

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(obj ?? new StoreResultModel
            {
                Success = false,
                Message = "Không thể lưu dữ liệu."
            });

        }
    }
}
