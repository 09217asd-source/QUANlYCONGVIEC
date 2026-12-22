using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.THONGKE.BangChamCongTheoGio.Dtos;
using MODELS.THONGKE.BangChamCongTheoGio.Requests;
using REPONSITORY.THONGKE.BANGCHAMCONGTHEOGIO;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class BangChamCongTheoGioController : BaseController<BangChamCongTheoGioController>
    {
        IBANGCHAMCONGTHEOGIOService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;
        public BangChamCongTheoGioController(IBANGCHAMCONGTHEOGIOService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        /// <summary>Bảng giờ vào ra xem trực tiếp trên trang</summary>
        [HttpPost, Route("du-lieu")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DuLieu(GetListBangChamCongTheoGioRequest request)
        {
            try
            {
                var result = _service.ExportData(request, out _);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity?.Name} / Lỗi DuLieu bảng chấm công", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ExportData(GetListBangChamCongTheoGioRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                string DonVi = string.Empty;
                var result = _service.ExportData(request, out DonVi);
                if (result.Error) throw new Exception(result.Message);
                var datas = result.Data as List<MODELBangChamCongTheoGio_ChiTiet>;

                string exportPath = @"Files/Temp/ThongKe/";
                string exportFileName = string.Format("BangChamCongTheoGioTongGio_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\Files\Temp\ThongKe");
                if (!Directory.Exists(exportPathMap))
                {
                    Directory.CreateDirectory(exportPathMap);
                }
                string exportFullPath = Path.Combine(exportPathMap, exportFileName);
                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\BangChamCongTheoGio\BangChamCongTheoGioTongGio.xlsx");
                System.IO.File.Copy(templateFullPath, exportFullPath, true);
                Aspose.Cells.WorkbookDesigner designer = new Aspose.Cells.WorkbookDesigner();
                designer.Workbook = new Aspose.Cells.Workbook(exportFullPath);
                Aspose.Cells.Worksheet worksheet = designer.Workbook.Worksheets[0];
                designer.SetDataSource("Individual", datas);
                // Process the markers
                designer.Process(true);
                #region XỬ LÝ HEADER TỪ NGÀY - ĐẾN NGÀY
                string thoiGianStr = "";
                if (request.TuNgay.HasValue) thoiGianStr = $"Từ ngày {request.TuNgay:dd/MM/yyyy}";
                if (request.DenNgay.HasValue) thoiGianStr += $" đến ngày {request.DenNgay:dd/MM/yyyy}";
                worksheet.Replace("<<ThoiGianStr>>", thoiGianStr);
                #endregion
                #region XỬ LÝ DÒNG ĐẦU TIÊN VÀ CỘT CUỐI CÙNG
                // Sau khi fill dữ liệu
                designer.Process(true);

                // Lấy worksheet
                var cells = worksheet.Cells;

                // 1. Xóa cột trống
                for (int c = cells.MaxColumn; c >= 0; c--)
                {
                    bool isEmpty = true;
                    for (int r = 0; r <= cells.MaxRow; r++)
                    {
                        var val = cells[r, c].Value;
                        if (val != null && val.ToString().Trim() != "")
                        {
                            isEmpty = false;
                            break;
                        }
                    }
                    if (isEmpty)
                    {
                        worksheet.Cells.DeleteColumn(c);
                    }
                }

                // Tạo style mới
                Aspose.Cells.Style style = designer.Workbook.CreateStyle();
                style.Font.IsBold = true;
                style.HorizontalAlignment = Aspose.Cells.TextAlignmentType.Center;
                style.ForegroundColor = System.Drawing.Color.LightGray;
                style.Pattern = Aspose.Cells.BackgroundType.Solid;

                // Chỉ áp dụng các thuộc tính được chọn, không override toàn bộ
                Aspose.Cells.StyleFlag flag = new Aspose.Cells.StyleFlag()
                {
                    FontBold = true,
                    HorizontalAlignment = true,
                    CellShading = true // giữ border cũ, chỉ tô màu nền
                };
                #endregion
                #region XỬ LÝ CỘT MÃ NHÂN SỰ
                cells.Rows[2].ApplyStyle(style, flag);
                Aspose.Cells.Style leftAlignStyle = cells[3, 2].GetStyle();
                leftAlignStyle.HorizontalAlignment = Aspose.Cells.TextAlignmentType.Left;
                Aspose.Cells.StyleFlag flag_cot = new Aspose.Cells.StyleFlag()
                {
                    HorizontalAlignment = true
                };
                for (int r = 3; r <= cells.MaxDataRow; r++)
                {
                    cells[r, 1].SetStyle(leftAlignStyle, flag);
                }
                #endregion
                #region XỬ LÝ CỘT HỌ TÊN
                Aspose.Cells.Style leftAlignStyle_hoten = cells[2, 2].GetStyle();
                leftAlignStyle_hoten.HorizontalAlignment = Aspose.Cells.TextAlignmentType.Left;
                Aspose.Cells.StyleFlag flag_cot_hoten = new Aspose.Cells.StyleFlag()
                {
                    HorizontalAlignment = true
                };
                for (int r = 3; r <= cells.MaxDataRow; r++)
                {
                    cells[r, 2].SetStyle(leftAlignStyle_hoten, flag_cot_hoten);
                }
                #endregion
                designer.Workbook.CalculateFormula();
                designer.Workbook.Save(exportFullPath);
                //SysLog 
                LogInfo(HttpContext.User.Identity.Name + " /ExportData", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));

                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = exportPath + exportFileName,
                    Message = "Xuất dữ liệu thành công"
                }));

            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity.Name} /ExportData", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [NonAction]
        private Style MakeBold(Workbook workbook, Style baseStyle)
        {
            Style boldStyle = workbook.CreateStyle();
            boldStyle.Copy(baseStyle);
            boldStyle.Font.IsBold = true;
            return boldStyle;
        }
    }
}
