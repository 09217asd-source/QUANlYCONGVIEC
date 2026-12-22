using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.THONGKE.THONGKELOINHUANBANHANG.Dtos;
using MODELS.THONGKE.THONGKELOINHUANBANHANG.Requests;
using REPONSITORY.THONGKE.THONGKELOINHUANBANHANG;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class ThongKeLoiNhuanBanHangController : BaseController<ThongKeLoiNhuanBanHangController>
    {
        ITHONGKELOINHUANBANHANGService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;
        public ThongKeLoiNhuanBanHangController(ITHONGKELOINHUANBANHANGService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ExportExcel_BaoCaoTongHopCongViec(PostThongKeLoiNhuanBanHangGetlistpagingRequests request)
        {
            try
            {
                request.PageIndex = 0;
                request.RowPerPage = int.MaxValue;
                if (!ModelState.IsValid)
                {
                    return BadRequest(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState)));
                }
                string loiNhuanChu = "";
                var result = _service.ExportData(request, out loiNhuanChu);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }
                else
                {
                    #region Xuất excel trên desktop
                    var model = result.Data as ThongKeLoiNhuanGetlistpagingRespone;
                    var datas = model.Data as List<MODELThongKeLoiNhuanBanHang>;

                    string exportPath = @"File/Temp/ThongKe/";
                    string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\QuanLyBanHang\BangTongHopLoiNhuan.xlsx");
                    //string exportPath = @"File/Temp/QuanLyCongViec/";
                    //string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\QuanLyCongViec");
                    string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\ThongKe");
                    string exportFileName = string.Format("BangTongHopLoiNhuan_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                    if (!Directory.Exists(exportPathMap))
                    {
                        Directory.CreateDirectory(exportPathMap);
                    }


                    string exportFullPatth = Path.Combine(exportPathMap, exportFileName);

                    System.IO.File.Copy(templateFullPath, exportFullPatth, true);

                    WorkbookDesigner designer = new WorkbookDesigner();
                    designer.Workbook = new Workbook(exportFullPatth);
                    Worksheet worksheet = designer.Workbook.Worksheets[0];

                    // Specify the DataSource
                    designer.SetDataSource("Individual", datas);
                    worksheet.Replace("<<TuNgay>>", request.TuNgay?.ToString("dd/MM/yyyy") ?? "");
                    worksheet.Replace("<<DenNgay>>", request.DenNgay?.ToString("dd/MM/yyyy") ?? "");
                    worksheet.Replace("<<LoiNhuanChu>>", loiNhuanChu ?? "");

                    // Process the markers
                    designer.Process(false);

                    int startRow = 7; // dòng số 8 (Aspose index = 0-based)
                    int col = 7;      // cột H (0-based: A=0, H=7)

                    int row = startRow;
                    int lastRow = worksheet.Cells.MaxDataRow; // lấy dòng cuối có dữ liệu

                    while (row <= lastRow)
                    {
                        // Nếu ô hiện tại trống => dừng lại
                        if (worksheet.Cells[row, col].Value == null || string.IsNullOrEmpty(worksheet.Cells[row, col].StringValue))
                            break;

                        string currentValue = worksheet.Cells[row, col].StringValue;
                        int mergeStart = row;
                        int mergeEnd = row;

                        // Tìm các ô tiếp theo có cùng giá trị
                        int nextRow = row + 1;
                        while (nextRow <= lastRow)
                        {
                            var nextCellValue = worksheet.Cells[nextRow, col].Value;
                            if (nextCellValue == null || string.IsNullOrEmpty(nextCellValue.ToString()))
                                break;

                            if (nextCellValue.ToString() == currentValue)
                            {
                                mergeEnd = nextRow;
                                nextRow++;
                            }
                            else
                            {
                                break;
                            }
                        }

                        // Nếu có nhiều hơn 1 dòng giống nhau thì merge
                        if (mergeEnd > mergeStart)
                        {
                            int totalRows = mergeEnd - mergeStart + 1;
                            worksheet.Cells.Merge(mergeStart, col, totalRows, 1);
                            worksheet.Cells[mergeStart, col].PutValue(currentValue); // set lại giá trị sau khi merge
                            worksheet.Cells[mergeStart, col].SetStyle(worksheet.Cells[mergeStart, col].GetStyle()); // giữ format
                        }

                        // Tiếp tục từ dòng sau cùng đã merge
                        row = mergeEnd + 1;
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
