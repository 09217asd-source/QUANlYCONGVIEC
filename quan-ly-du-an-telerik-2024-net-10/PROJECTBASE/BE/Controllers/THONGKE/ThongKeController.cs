using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.THONGKE.QUANLICONGVIEC.Dtos;
using REPONSITORY.THONGKE.QUANLYCONGVIEC;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class ThongKeController : BaseController<ThongKeController>
    {
        ITHONGKECONGVIECService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;
        public ThongKeController(ITHONGKECONGVIECService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }
        [HttpPost, Route("export-excel-bao-cao-cong-viec")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ExportExcel_BaoCaoTongHopCongViec(GetListQuanLyCongViecRequest request)
        {
            try
            {
                request.PageIndex = 0;
                request.RowPerPage = int.MaxValue;
                if (!ModelState.IsValid)
                {
                    return BadRequest(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState)));
                }

                var result = _service.ThongKeCongViec(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }
                else
                {
                    #region Xuất excel trên desktop
                    var model = result.Data as GetListPagingResponse;
                    var datas = model.Data as List<MODELThongKeCongViec>;
                    string exportPath = @"File/Temp/ThongKe/";
                    string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\QuanLiCongViec\BaoCaoCongViec.xlsx");
                    //string exportPath = @"File/Temp/QuanLyCongViec/";
                    //string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\QuanLyCongViec");
                    string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\ThongKe");
                    string exportFileName = string.Format("BaoCaoCongViec_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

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
