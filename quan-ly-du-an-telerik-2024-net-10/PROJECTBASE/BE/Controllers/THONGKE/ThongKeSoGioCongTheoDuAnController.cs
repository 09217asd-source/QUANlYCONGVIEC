using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Requests;
using REPONSITORY.THONGKE.THONGKESOGIOCONGTHEODUAN;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class ThongKeSoGioCongTheoDuAnController : BaseController<ThongKeSoGioCongTheoDuAnController>
    {
        ITHONGKESOGIOCONGTHEODUANService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;
        public ThongKeSoGioCongTheoDuAnController(ITHONGKESOGIOCONGTHEODUANService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }
        [HttpPost, Route("theo-doi-hop-dong")]
        [AttributePermission(Action = ActionType.THONGKE)]
        public IActionResult TheoDoiGioCongHopDong()
        {
            return TraKetQua(() => _service.TheoDoiGioCongHopDong(), "TheoDoiGioCongHopDong");
        }

        [HttpPost, Route("theo-doi-hop-dong-viec")]
        [AttributePermission(Action = ActionType.THONGKE)]
        public IActionResult TheoDoiGioCongHopDong_Viec(GetListThongKeSoGioCongTheoDuAnRequest request)
        {
            return TraKetQua(() => _service.TheoDoiGioCongHopDong_Viec(request), "TheoDoiGioCongHopDong_Viec");
        }

        private IActionResult TraKetQua<T>(Func<BaseResponse<T>> goi, string ten)
        {
            try
            {
                var result = goi();
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi " + ten), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export-excel-thong-ke-so-gio-cong-theo-duan")]
        [AttributePermission(Action = ActionType.THONGKE)]
        public IActionResult ExportExcel_ThongKeSoGioCongTheoDuAn(GetListThongKeSoGioCongTheoDuAnRequest request)
        {
            try
            {
                request.PageIndex = 0;
                request.RowPerPage = int.MaxValue;
                if (!ModelState.IsValid)
                {
                    return BadRequest(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState)));
                }

                var result = _service.THONGKESOGIOCONGTHEODuAn(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }
                else
                {
                    #region Xuất excel 
                    var model = result.Data as GetListPagingResponse;
                    var datas = model.Data as List<MODELThongKeSoGioCongTheoDuAn>;
                    string exportPath = @"File/Temp/ThongKe/";
                    string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\QuanLiCongViec\ThongKeSoGioCongTheoDuAn.xlsx");
                    //string exportPath = @"File/Temp/QuanLyCongViec/";
                    //string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\QuanLyCongViec");
                    string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\ThongKe");
                    string exportFileName = string.Format("ThongKeSoGioCongTheoDuAn_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                    if (!Directory.Exists(exportPathMap))
                    {
                        Directory.CreateDirectory(exportPathMap);
                    }

                    var stt = 1;
                    foreach (var item in datas)
                    {
                        item.STT = stt.ToString();
                        stt++;
                    }

                    string exportFullPatth = Path.Combine(exportPathMap, exportFileName);

                    System.IO.File.Copy(templateFullPath, exportFullPatth, true);

                    WorkbookDesigner designer = new WorkbookDesigner();
                    designer.Workbook = new Workbook(exportFullPatth);
                    Worksheet worksheet = designer.Workbook.Worksheets[0];

                    // Specify the DataSource
                    designer.SetDataSource("Individual", datas);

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
