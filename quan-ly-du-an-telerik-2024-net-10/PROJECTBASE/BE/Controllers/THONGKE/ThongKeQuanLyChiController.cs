using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.THONGKE.QUANLYCHI.Requests;
using REPONSITORY.THONGKE.QUANLYCHI;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class ThongKeQuanLyChiController : BaseController<ThongKeQuanLyChiController>
    {
        ITHONGKEQUANLYCHIService _service;
        IWebHostEnvironment _webHostEnvironment;
        public ThongKeQuanLyChiController(ITHONGKEQUANLYCHIService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetDataExport(POSTThongKeQuanLyChiGetListPagingRequest request)
        {
            try
            {
                var result = _service.GetDataExport(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }

                #region Xuất excel 
                var datas = result.Data;
                string exportPath = @"File/Temp/ThongKe/";
                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\TaiChinh\QuanLyChi.xlsx");
                string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\ThongKe");
                string exportFileName = string.Format("ThongKeChi_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                if (!Directory.Exists(exportPathMap))
                {
                    Directory.CreateDirectory(exportPathMap);
                }

                var stt = 1;
                decimal tongTien = 0;
                foreach (var item in datas)
                {
                    item.STT = stt.ToString();
                    stt++;
                    tongTien += item.TongTien.HasValue ? item.TongTien.Value : 0;
                }

                string exportFullPatth = Path.Combine(exportPathMap, exportFileName);

                System.IO.File.Copy(templateFullPath, exportFullPatth, true);

                WorkbookDesigner designer = new WorkbookDesigner();
                designer.Workbook = new Workbook(exportFullPatth);
                Worksheet worksheet = designer.Workbook.Worksheets[0];

                // Specify the DataSource
                designer.SetDataSource("Individual", datas);
                worksheet.Replace("<<TongChi>>", tongTien.ToString("N0"));
                worksheet.Replace("<<ThoiGian>>", GetDisplayRange(request.TuNgay, request.DenNgay));

                // Process the markers
                designer.Process(false);
                designer.Workbook.Save(exportFullPatth);

                #endregion

                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = exportPath + exportFileName,
                    Message = "Xuất dữ liệu thành công"
                }));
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

        string GetDisplayRange(DateTime? from, DateTime? to)
        {
            if (from == null && to == null) return "Tất cả thời gian";
            if (from != null && to == null) return $"Từ {from:dd/MM/yyyy} đến nay";
            if (from == null && to != null) return $"Đến {to:dd/MM/yyyy}";
            return $"Từ {from:dd/MM/yyyy} đến {to:dd/MM/yyyy}";
        }
    }
}
