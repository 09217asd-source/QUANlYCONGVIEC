using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.THONGKE.THONGKECONGVIECOT.Dtos;
using MODELS.THONGKE.THONGKECONGVIECOT.Requests;
using REPONSITORY.THONGKE.THONGKECONGVIECOT;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class ThongKeCongViecOTController : BaseController<ThongKeCongViecOTController>
    {
        private readonly IThongKeCongViecOTService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public ThongKeCongViecOTController(IThongKeCongViecOTService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(GetListCongViecOTRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPaging"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult Export(GetListCongViecOTRequest request)
        {
            try
            {
                request.PageIndex = 0;
                request.RowPerPage = -1;
                if (!ModelState.IsValid)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState)));
                }

                var result = _service.GetList(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }
                else
                {
                    #region Xuất excel 
                    var model = result.Data as GetListPagingResponse;
                    var datas = model.Data as List<MODELThongKeCongViecOT>;
                    int stt = 1;
                    datas = datas.Select(x => { x.STT = stt++; return x; }).ToList();
                    string exportPath = @"File/Temp/ThongKe/";
                    string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\QuanLiCongViec\ThongKeSoGioCongOT.xlsx");
                    string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\ThongKe");
                    string exportFileName = string.Format("ThongKeSoGioCongOT_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                    if (!Directory.Exists(exportPathMap))
                    {
                        Directory.CreateDirectory(exportPathMap);
                    }

                    string exportFullPatth = Path.Combine(exportPathMap, exportFileName);

                    System.IO.File.Copy(templateFullPath, exportFullPatth, true);

                    WorkbookDesigner designer = new WorkbookDesigner();
                    designer.Workbook = new Workbook(exportFullPatth);
                    Worksheet worksheet = designer.Workbook.Worksheets[0];

                    string tieudethongke = "THỐNG KÊ CÔNG VIỆC OT";
                    if (request.TuNgay.HasValue)
                    {
                        if (request.DenNgay.HasValue)
                        {
                            tieudethongke = "THỐNG KÊ CÔNG VIỆC OT TỪ NGÀY " + request.TuNgay.Value.ToString("dd/MM/yyyy") + " ĐẾN NGÀY " + request.DenNgay.Value.ToString("dd/MM/yyyy");
                        }
                        else
                        {
                            tieudethongke = "THỐNG KÊ CÔNG VIỆC OT TỪ NGÀY " + request.TuNgay.Value.ToString("dd/MM/yyyy");
                        }
                    }
                    else
                    {
                        if (request.DenNgay.HasValue)
                        {
                            tieudethongke = "THỐNG KÊ CÔNG VIỆC OT ĐẾN NGÀY " + request.DenNgay.Value.ToString("dd/MM/yyyy");
                        }
                        else
                        {
                            tieudethongke = "THỐNG KÊ CÔNG VIỆC OT";
                        }
                    }
                    worksheet.Replace("<<tieudethongke>>", tieudethongke);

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
