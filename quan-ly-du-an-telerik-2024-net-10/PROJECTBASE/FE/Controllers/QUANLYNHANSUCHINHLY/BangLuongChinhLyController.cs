using AngleSharp.Io;
using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.WebUtilities;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    public class BangLuongChinhLyController : BaseController<BangLuongChinhLyController>
    {
        public IActionResult Index()
        {
            return View("~/Views/NhanSuDuAn/BangLuong/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostBangLuongChinhLyRequest param)
        {
            try
            {
                var result = new List<MODELBangLuongChinhLy>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                // 08/12: lọc tới 1 người khi bấm ở cột «Nhân sự» → lấy hết dòng (≤ vài trăm/tháng) rồi lọc tại FE, KHÔNG đổi SP lương
                if (param.NhanSuId.HasValue)
                {
                    param.PageIndex = 0;
                    param.RowPerPage = int.MaxValue;
                }

                ResponseData response = this.PostAPI(URL_API.BANGLUONGCHINHLY_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELBangLuongChinhLy>>(dataResult.Data.ToString());
                    if (param.NhanSuId.HasValue && result != null)
                    {
                        result = result.Where(x => x.NhanSuId == param.NhanSuId).ToList();
                    }
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = param.NhanSuId.HasValue ? (result?.Count ?? 0) : dataResult.TotalRow;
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
        public IActionResult ExportExcel(PostBangLuongChinhLyRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                param.PageIndex = 0;
                param.RowPerPage = int.MaxValue;

                response = this.PostAPI(URL_API.BANGLUONGCHINHLY_EXPORT, param);
                if (!response.Status)
                {
                    return Json(response);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                if (result != null && result.Status)
                {
                    response.Data = new
                    {
                        Host = GetBEFileUrl(),
                        DocumentUrl = result.Data.ToString()
                    };
                }
                else
                {
                    response.Status = false;
                    response.Message = result?.Message ?? "Không thể xuất file";
                }
                return Json(response);
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = "Lỗi không xuất được file: " + ex.Message;
            }

            return Json(response);
        }
        [HttpPost]
        public IActionResult ExportExcel_GiaoDich(PostBangLuongChinhLyRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                param.PageIndex = 0;
                param.RowPerPage = int.MaxValue;

                response = this.PostAPI(URL_API.BANGLUONGCHINHLY_GIAODICH_EXPORT, param);
                if (!response.Status)
                {
                    return Json(response);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                if (result != null && result.Status)
                {
                    response.Data = new
                    {
                        Host = GetBEFileUrl(),
                        DocumentUrl = result.Data.ToString()
                    };
                }
                else
                {
                    response.Status = false;
                    response.Message = result?.Message ?? "Không thể xuất file";
                }
                return Json(response);
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = "Lỗi không xuất được file: " + ex.Message;
            }

            return Json(response);
        }
        [HttpPost]
        public IActionResult ExportExcel_TongHop(PostBangLuongChinhLyRequest param)
        {
            PostExportTongHopBangLuongRequest request = new PostExportTongHopBangLuongRequest();
            request.BangLuong.DuAnId = param.DuAnId;
            request.BangLuong.NoiLamViecId = param.NoiLamViecId;
            request.BangLuong.Thang = param.Thang;

            request.BangCong.DuAnId = param.DuAnId;
            request.BangCong.NoiLamViecId = param.NoiLamViecId;
            request.BangCong.NgayChamCong = param.Thang;

            ResponseData response = new ResponseData();
            try
            {
                param.PageIndex = 0;
                param.RowPerPage = int.MaxValue;

                response = this.PostAPI(URL_API.BANGLUONGCHINHLY_TONGHOP_EXPORT, request);
                if (!response.Status)
                {
                    return Json(response);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                if (result != null && result.Status)
                {
                    response.Data = new
                    {
                        Host = GetBEFileUrl(),
                        DocumentUrl = result.Data.ToString()
                    };
                }
                else
                {
                    response.Status = false;
                    response.Message = result?.Message ?? "Không thể xuất file";
                }
                return Json(response);
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = "Lỗi không xuất được file: " + ex.Message;
            }

            return Json(response);
        }

        [HttpPost]
        public JsonResult ChotBangLuong(PostBangLuongChinhLyRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(
                    URL_API.BANGLUONGCHINHLY_CHOTBANGLUONG,
                    param
                );

                return Json(new
                {
                    IsSuccess = response.Status,
                    Message = response.Message,
                    Data = ""
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Lỗi chốt bảng lương: " + ex.Message,
                    Data = ""
                });
            }
        }

        // 09/12/2026: mở khoá (gỡ chốt) bảng tiền công dự án — BE gate DUYỆT; ghi lịch sử + ảnh chụp.
        [HttpPost]
        public JsonResult MoKhoaBangLuong(PostBangLuongChinhLyRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.BANGLUONGCHINHLY_MOKHOA, param);
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi mở khoá: " + ex.Message, Data = "" });
            }
        }

        // ===== Dieu chinh truc tiep (co theo doi + phuc hoi) =====
        [HttpPost]
        public IActionResult SaveDieuChinh([FromBody] MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos.LuongDieuChinhRequest req)
        {
            var resp = this.PostAPI(URL_API.LUONGDIEUCHINH_SAVE, req);
            return Json(new { success = resp != null && resp.Status });
        }

        [HttpGet]
        public IActionResult GetDieuChinh(int nam, int thang, Guid? duAnId = null, Guid? noiLamViecId = null)
        {
            var resp = this.PostAPI(URL_API.LUONGDIEUCHINH_GETLIST, new { DuAnId = duAnId, NoiLamViecId = noiLamViecId, Nam = nam, Thang = thang, TenChiTieu = "ThanhTien" });
            var data = (resp != null && resp.Status && resp.Data != null)
                ? JsonConvert.DeserializeObject<List<Dictionary<string, object>>>(resp.Data.ToString())
                : new List<Dictionary<string, object>>();
            return Json(new { success = true, data = data });
        }

        [HttpPost]
        public IActionResult RestoreDieuChinh([FromBody] MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos.LuongDieuChinhRequest req)
        {
            var resp = this.PostAPI(URL_API.LUONGDIEUCHINH_RESTORE, req);
            return Json(new { success = resp != null && resp.Status });
        }

        [HttpPost]
        public IActionResult ImportDieuChinh(IFormFile file, Guid? duAnId, Guid? noiLamViecId, DateTime? thang)
        {
            try
            {
                if (file == null || file.Length == 0) return Json(new { success = false, message = "Chưa chọn tệp" });
                var rows = new List<object>();
                using (var ms = new System.IO.MemoryStream())
                {
                    file.CopyTo(ms); ms.Position = 0;
                    var wb = new Aspose.Cells.Workbook(ms);
                    var cells = wb.Worksheets[0].Cells;
                    int maxRow = cells.MaxDataRow;
                    for (int r = 1; r <= maxRow; r++) // bo dong tieu de (0)
                    {
                        var ma = (cells[r, 0].StringValue ?? "").Trim();
                        if (string.IsNullOrWhiteSpace(ma)) continue;
                        rows.Add(new { MaNhanSu = ma, GiaTri = cells[r, 1].DoubleValue, LyDo = (cells[r, 2].StringValue ?? "").Trim() });
                    }
                }
                var payload = new { DuAnId = duAnId, NoiLamViecId = noiLamViecId, Thang = thang, Rows = rows };
                var resp = this.PostAPI(URL_API.LUONGDIEUCHINH_IMPORT, payload);
                int count = 0;
                if (resp != null && resp.Status && resp.Data != null) int.TryParse(resp.Data.ToString(), out count);
                return Json(new { success = resp != null && resp.Status, count = count });
            }
            catch (Exception ex) { return Json(new { success = false, message = ex.Message }); }
        }
}
}
