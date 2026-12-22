using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Dtos;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.DUAN.KeHoachChiPhi.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class GhiNhanChiPhiThucTeDuAnController : BaseController<GhiNhanChiPhiThucTeDuAnController>
    {
        private readonly IWebHostEnvironment _environment;
        private readonly IConfiguration _configuration;
        public GhiNhanChiPhiThucTeDuAnController(IWebHostEnvironment environment, IConfiguration configuration)
        {
            _environment = environment;
            _configuration = configuration;
        }
        private string _GetBEUrl()
        {
            return _configuration["BEUrl"]?.TrimEnd('/') + "/";
        }

        public IActionResult Index()
        {
            var chan = ChanMan(); if (chan != null) return chan;   // 16/12/2026: chưa có quyền Xem → trang báo, không để trắng
            ViewBag.PhanCapCp = PhanCapChiPhiJson();   // 12/12/2026 — phân cấp chi phí theo dự án
            return View("~/Views/DuAn/GhiNhanChiPhiThucTeDuAn/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListGhiNhanChiPhiThucTeDuAnRequest param)
        {
            try
            {
                var result = new List<MODELGhiNhanChiPhiThucTeDuAn>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELGhiNhanChiPhiThucTeDuAn>>(dataResult.Data.ToString());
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
        public IActionResult GhiNhanChiPhiThucTeDuAn_ChiTiet_GetList([DataSourceRequest] DataSourceRequest request, GetByIdRequest param)
        {
            try
            {
                var result = new List<PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest>();

                ResponseData response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_CHITIET_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<PostGhiNhanChiPhiThucTeDuAn_KhoanChiRequest>>(dataResult.Data.ToString());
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
        public IActionResult GetDongKeHoachById(GetByIdRequest request)
        {
            try
            {
                if (ModelState.IsValid)
                {
                    MODELKeHoachChiPhi_ChiTiet obj = new();

                    ResponseData response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_DONGKEHOACH_GETBYID, request);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                    else
                    {
                        obj = JsonConvert.DeserializeObject<MODELKeHoachChiPhi_ChiTiet>(response.Data.ToString());
                    }

                    return Json(new { IsSuccess = true, Data = obj });
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        [HttpPost]
        public IActionResult GetById(GetByIdRequest request)
        {
            try
            {
                if (ModelState.IsValid)
                {
                    PostGhiNhanChiPhiThucTeDuAnRequest obj = new();

                    ResponseData response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_GETBYID, request);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                    else
                    {
                        obj = JsonConvert.DeserializeObject<PostGhiNhanChiPhiThucTeDuAnRequest>(response.Data.ToString());
                    }

                    return Json(new { IsSuccess = true, Data = obj });
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                var obj = new PostGhiNhanChiPhiThucTeDuAnRequest();
                ResponseData response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_GETBYPOST, new { Id = id });
                obj.Id = id;
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostGhiNhanChiPhiThucTeDuAnRequest>(response.Data.ToString());
                }
                var quyen = GetPhanQuyen();
                ViewBag.IsCapNhat = QuyenChiPhiDuAn("CapNhat", quyen.IsCapNhat, obj.DuAnId);   // 12/12: phân cấp chi phí theo dự án
                return PartialView("~/Views/DuAn/GhiNhanChiPhiThucTeDuAn/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public ActionResult ShowUpdatePopup(Guid id)
        {
            try
            {
                var obj = new PostGhiNhanChiPhiThucTeDuAnRequest();
                ResponseData response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_GETBYPOST, new { Id = id });
                obj.Id = id;
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostGhiNhanChiPhiThucTeDuAnRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DuAn/GhiNhanChiPhiThucTeDuAn/PopupDetailNew.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        [HttpPost]
        public JsonResult Post(PostGhiNhanChiPhiThucTeDuAnRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_INSERTORUPDATE, param);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi cập nhật thông tin: " + ex.Message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Delete(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_DELETELIST, new { Ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa thông tin: " + ex.Message, Data = "" });
            }
        }
        [HttpPost]
        public JsonResult DeleteChiTiet(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_CHITIET_DELETELIST, new { Ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa thông tin: " + ex.Message, Data = "" });
            }
        }

        public ActionResult GhiNhanChiPhiThucTeDuAn(GetDongKeHoachRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_DONGKEHOACH_GETALLFORCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        #region Xử lý tệp đính kèm
        [HttpPost]
        public IActionResult LoadFileDinhKem_View([FromBody] List<MODELTepDinhKem> listDinhKem, bool isview = false)
        {
            var model = new MODELUploadFileBase
            {
                FileSizeLimit = CommonConst._FileSizeLimit,
                FileValidate = CommonConst._fileValid,
                FileValidateText = CommonConst._fileValidString,
                MultiFile = true,
                ListTepDinhKem = listDinhKem ?? new List<MODELTepDinhKem>(),
                IsView = isview
            };

            return PartialView(
                "~/Views/Shared/Components/UploadFileBase.cshtml",
                model
            );
        }

        [HttpPost]
        public async Task<IActionResult> LoadFileDinhKem([FromBody] List<MODELTepDinhKem> request, [FromQuery] string folderUpload, [FromQuery] bool isview = false)
        {
            var listTepDinhKem = request ?? new List<MODELTepDinhKem>();

            if (!string.IsNullOrWhiteSpace(folderUpload))
            {
                var folderName = Path.GetFileName(folderUpload);

                if (folderName != folderUpload)
                    return BadRequest("Tên thư mục không hợp lệ.");

                // Gọi API BE lấy danh sách file trong thư mục upload
                var files = GetListFileUploadFromBE(folderName);

                foreach (var file in files)
                {
                    if (listTepDinhKem.Any(x =>
                        string.Equals(
                            x.TenTapTinFull,
                            file.TenTapTinFull,
                            StringComparison.OrdinalIgnoreCase)))
                    {
                        continue;
                    }

                    listTepDinhKem.Add(file);
                }
            }

            return Json(new { IsSuccess = true, Data = listTepDinhKem });
        }

        private List<MODELTepDinhKem> GetListFileUploadFromBE(string folderName)
        {
            ResponseData response = this.PostAPI(
                URL_API.UPLOADFILE_GETLIST,
                new { FolderName = folderName }
            );

            if (response == null || !response.Status)
                throw new Exception(response?.Message ?? "Không lấy được danh sách file.");

            // Nếu response.Data đã là List<MODELTepDinhKem>
            return Newtonsoft.Json.JsonConvert.DeserializeObject<List<MODELTepDinhKem>>(
                response.Data?.ToString() ?? "[]"
            ) ?? new List<MODELTepDinhKem>();
        }

        [HttpPost]
        public IActionResult RemoveFileUpload([FromBody] List<MODELTepDinhKem> listdinhkem, [FromQuery] string folderUpload)
        {
            try
            {
                var folderName = Path.GetFileName(folderUpload);

                var param = new RequestRemoveFileUpload();
                param.FolderUpload = folderName;
                param.ListTepDinhKem = listdinhkem ?? new List<MODELTepDinhKem>();
                var response = this.PostAPI(
                    URL_API.DUAN_GHINHANCHIPHITHUCTEDUAN_UPLOADFILE_REMOVE,
                    param
                );

                return Json(new
                {
                    IsSuccess = true,
                    Data = response.Data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = ex.Message
                });
            }
        }
        #endregion
    }
}
