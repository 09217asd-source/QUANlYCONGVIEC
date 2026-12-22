using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONGCHINHLY.Dtos;
using Newtonsoft.Json;
using System.Net.Http.Headers;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 10/12/2026 — chủ dự án «sửa tên view ChamCongChinhLy thành ChamCongNhanVien»: lớp / URL / view = ChamCongNhanVien; khoá quyền giữ
    //   «chamcongchinhlycontroller» (dữ liệu DB). Đường cũ /ChamCongChinhLy/… (thẻ QR đã in, liên kết đã lưu) → Program.cs DUONG_DOI_TEN.
    [KhoaQuyenCu("chamcongchinhly")]
    public partial class ChamCongNhanVienController : BaseController<ChamCongNhanVienController>
    {
        public IActionResult Index()
        {
            ViewBag.User = GetUser();
            return View("~/Views/ChamCongNhanVien/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult ShowImportPopup()
        {
            try
            {
                return PartialView("~/Views/ChamCongNhanVien/PopupImport.cshtml");
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListChamCongRequest param)
        {
            try
            {
                var result = new List<MODELChinhLyDuLieuChamCong>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.CHAMCONGCHINHLY_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELChinhLyDuLieuChamCong>>(dataResult.Data.ToString());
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
                return Json(new DataSourceResult { Errors = "Lỗi tải dữ liệu chỉnh lý: " + ex.Message });
            }
        }

        [HttpPost]
        public IActionResult DeleteList(List<Guid> ids)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CHAMCONGCHINHLY_DELETELIST, new { ids = ids });
                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa dữ liệu: " + ex.Message });
            }
        }

        public IActionResult DownloadTemplate()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CHAMCONGCHINHLY_DOWNLOAD_TEMPLATE, new { });
                if (!response.Status)
                    throw new Exception(response.Message);

                byte[] fileBytes = response.Data switch
                {
                    byte[] bytes => bytes,
                    string str => Convert.FromBase64String(str),
                    _ => Convert.FromBase64String(response.Data?.ToString() ?? string.Empty)
                };
                if (fileBytes.Length == 0)
                    throw new Exception("Không lấy được dữ liệu file mẫu.");

                return File(fileBytes, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "MauImportChamCongChinhLy.xlsx");
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi tải file mẫu: " + ex.Message });
            }
        }

        [HttpPost]
        [RequestSizeLimit(50 * 1024 * 1024)]
        public IActionResult Import(IFormFile file)
        {
            try
            {
                if (file == null || file.Length == 0)
                    return Json(new { IsSuccess = false, Message = "Vui lòng chọn file Excel.", Data = (object?)null });

                using var content = new MultipartFormDataContent();
                var fileContent = new StreamContent(file.OpenReadStream());
                fileContent.Headers.ContentType = new MediaTypeHeaderValue(string.IsNullOrWhiteSpace(file.ContentType) ? "application/octet-stream" : file.ContentType);
                content.Add(fileContent, "file", file.FileName);
                var response = PostFormDataAPI(URL_API.CHAMCONGCHINHLY_IMPORT, content);
                return Json(new
                {
                    IsSuccess = response.Status,
                    Message = !string.IsNullOrEmpty(response.Message) ? response.Message : (response.Status ? "Import dữ liệu thành công!" : "Import dữ liệu thất bại!"),
                    Data = response.Data
                });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi import: " + ex.Message, Data = (object?)null });
            }
        }
    }
}
