using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Requests;
using REPONSITORY.THONGKE.THONGKESOGIOCONGTHEODUAN;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class SoGioCongNhanVienSoVoiDuAnController : BaseController<SoGioCongNhanVienSoVoiDuAnController>
    {
        ITHONGKESOGIOCONGTHEODUANService _service;
        IWebHostEnvironment _webHostEnvironment;

        public SoGioCongNhanVienSoVoiDuAnController(ITHONGKESOGIOCONGTHEODUANService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        // Giờ công của mọi người: chỉ người xem được một trong các chức năng thống kê giờ công
        private bool DuocXem()
        {
            if (!Guid.TryParse(User.Claims.FirstOrDefault(x => x.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value, out var userId)) return false;
            var pq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
            return !pq.Error && pq.Data != null && pq.Data.Any(x => (x.IsXem || x.IsThongKe) && x.ControllerName != null
                && x.ControllerName.Trim().ToLower() is "sogiocongnhanviensovoiduancontroller" or "thongkesogiocongcontroller" or "thongkesogiocongtheoduancontroller");
        }

        /// <summary>Số liệu xem trực tiếp trên trang</summary>
        [HttpPost, Route("du-lieu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DuLieu(POSTSoGioCongNhanVienSoVoiDuAnRequest request)
        {
            try
            {
                if (!DuocXem()) throw new Exception("Bạn không có quyền xem thống kê giờ công.");
                var result = _service.SoGioCongNhanVienSoVoiDuAn(request);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(HttpContext.User.Identity?.Name + " / Lỗi DuLieu giờ công theo dự án", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export-excel")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ExportExcel(POSTSoGioCongNhanVienSoVoiDuAnRequest request)
        {
            try
            {
                if (!DuocXem()) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, "Bạn không có quyền xem thống kê giờ công."));

                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SoGioCongNhanVienSoVoiDuAn(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }
                else
                {
                    #region Xuất excel 
                    var datas = result.Data as List<MODELSoGioCongNhanVienSoVoiDuAn>;
                    string exportPath = @"File/Temp/ThongKe/";
                    string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\SoGioCongNhanVienSoVoiDuAn\SoGioCongNhanVienSoVoiDuAn.xlsx");
                    string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\ThongKe");
                    string exportFileName = string.Format("SoGioCongNhanVienSoVoiDuAn_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                    if (!Directory.Exists(exportPathMap))
                    {
                        Directory.CreateDirectory(exportPathMap);
                    }

                    string exportFullPatth = Path.Combine(exportPathMap, exportFileName);

                    System.IO.File.Copy(templateFullPath, exportFullPatth, true);

                    WorkbookDesigner designer = new WorkbookDesigner();
                    designer.Workbook = new Workbook(exportFullPatth);
                    Worksheet worksheet = designer.Workbook.Worksheets[0];

                    string tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN SO VỚI DỰ ÁN";
                    if (request.TuNgay.HasValue)
                    {
                        if (request.DenNgay.HasValue)
                        {
                            tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN SO VỚI DỰ ÁN TỪ NGÀY " + request.TuNgay.Value.ToString("dd/MM/yyyy") + " ĐẾN NGÀY " + request.DenNgay.Value.ToString("dd/MM/yyyy");
                        }
                        else
                        {
                            tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN SO VỚI DỰ ÁN TỪ NGÀY " + request.TuNgay.Value.ToString("dd/MM/yyyy");
                        }
                    }
                    else
                    {
                        if (request.DenNgay.HasValue)
                        {
                            tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN SO VỚI DỰ ÁN" + " ĐẾN NGÀY " + request.DenNgay.Value.ToString("dd/MM/yyyy");
                        }
                        else
                        {
                            tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN SO VỚI DỰ ÁN";
                        }
                    }
                    worksheet.Replace("<<tieudethongke>>", tieudethongke);

                    // Specify the DataSource
                    designer.SetDataSource("Individual", datas);

                    // Process the markers
                    designer.Process(false);

                    Cells cells = worksheet.Cells;

                    int startRow = 8;
                    int lastRow = datas.Count + startRow;

                    int mergeStartRow = startRow;
                    int stt = 1;

                    string prevB = cells[startRow, 1].StringValue; // column B
                    string prevC = cells[startRow, 2].StringValue; // column C

                    if (string.IsNullOrWhiteSpace(prevB))
                    {
                        mergeStartRow = startRow + 1;
                    }

                    for (int row = startRow + 1; row <= lastRow; row++)
                    {
                        string currB = cells[row, 1].StringValue;
                        string currC = cells[row, 2].StringValue;

                        bool isBreakRow = string.IsNullOrWhiteSpace(currB);

                        bool sameGroup =
                            !isBreakRow &&
                            currB == prevB &&
                            currC == prevC;

                        if (!sameGroup)
                        {
                            int mergeRowCount = row - mergeStartRow;

                            // Only set STT if column B is not empty
                            if (!string.IsNullOrWhiteSpace(prevB))
                            {
                                cells[mergeStartRow, 0].PutValue(stt);

                                if (mergeRowCount > 1)
                                {
                                    cells.Merge(mergeStartRow, 0, mergeRowCount, 1); // A
                                    cells.Merge(mergeStartRow, 1, mergeRowCount, 1); // B
                                    cells.Merge(mergeStartRow, 2, mergeRowCount, 1); // C
                                }

                                stt++;
                            }

                            // Reset group start
                            mergeStartRow = row;

                            // Reset previous values
                            prevB = currB;
                            prevC = currC;
                        }
                    }

                    // Handle last group
                    if (!string.IsNullOrWhiteSpace(prevB))
                    {
                        int finalMergeCount = lastRow - mergeStartRow + 1;

                        cells[mergeStartRow, 0].PutValue(stt);

                        if (finalMergeCount > 1)
                        {
                            cells.Merge(mergeStartRow, 0, finalMergeCount, 1);
                            cells.Merge(mergeStartRow, 1, finalMergeCount, 1);
                            cells.Merge(mergeStartRow, 2, finalMergeCount, 1);
                        }
                    }

                    designer.Workbook.Save(exportFullPatth);

                    #endregion

                    return Ok(new ApiOkResponse(new
                    {
                        Status = true,
                        Data = exportPath + exportFileName,
                        Message = "Xuất dữ liệu thành công"
                    }));
                }
            }
            catch (Exception ex)
            {
                return Ok(new ApiOkResponse(new
                {
                    Status = false,

                    ex.Message
                }));
            }
        }
    }
}
