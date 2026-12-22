using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using REPONSITORY.THONGKE.THONGKEGIOCONG;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class ThongKeSoGioCongController : BaseController<ThongKeSoGioCongController>
    {
        ITHONGKESOGIOCONGService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;
        public ThongKeSoGioCongController(ITHONGKESOGIOCONGService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("export-excel-thong-ke-so-gio-cong-nhan-vien")]
        [AttributePermission(Action = ActionType.THONGKE)]
        public IActionResult ExportExcel_ThongKeSoGioCongNhanVien(GetListThongKeSoGioCongRequest request)
        {
            try
            {
                request.PageIndex = 0;
                request.RowPerPage = int.MaxValue;
                if (!ModelState.IsValid)
                {
                    return BadRequest(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState)));
                }

                var result = _service.ThongKeSoGioCongNhanVien(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }
                else
                {
                    #region Xuất excel 
                    var model = result.Data as GetListPagingResponse;
                    var datas = model.Data as List<MODELThongKeSoGioCong>;
                    string exportPath = @"File/Temp/ThongKe/";
                    string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\QuanLiCongViec\ThongKeGioCongNhanVien.xlsx");
                    //string exportPath = @"File/Temp/QuanLyCongViec/";
                    //string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\QuanLyCongViec");
                    string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\ThongKe");
                    string exportFileName = string.Format("ThongKeGioCongNhanVien_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                    if (!Directory.Exists(exportPathMap))
                    {
                        Directory.CreateDirectory(exportPathMap);
                    }

                    TinhNgay(datas);

                    string exportFullPatth = Path.Combine(exportPathMap, exportFileName);

                    System.IO.File.Copy(templateFullPath, exportFullPatth, true);

                    WorkbookDesigner designer = new WorkbookDesigner();
                    designer.Workbook = new Workbook(exportFullPatth);
                    Worksheet worksheet = designer.Workbook.Worksheets[0];

                    string tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN";
                    if (request.TuNgay.HasValue)
                    {
                        if (request.DenNgay.HasValue)
                        {
                            tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN TỪ NGÀY " + request.TuNgay.Value.ToString("dd/MM/yyyy") + " ĐẾN NGÀY " + request.DenNgay.Value.ToString("dd/MM/yyyy");
                        }
                        else
                        {
                            tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN TỪ NGÀY " + request.TuNgay.Value.ToString("dd/MM/yyyy");
                        }
                    }
                    else
                    {
                        if (request.DenNgay.HasValue)
                        {
                            tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN" + " ĐẾN NGÀY " + request.DenNgay.Value.ToString("dd/MM/yyyy");
                        }
                        else
                        {
                            tieudethongke = "THỐNG KÊ SỐ GIỜ CÔNG NHÂN VIÊN";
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


        // Quy giờ ra ngày, so với máy chấm công; dùng chung cho xem trực tiếp và tệp Excel
        private static void TinhNgay(List<MODELThongKeSoGioCong>? datas)
        {
            foreach (var item in datas ?? new())
            {
                item.TongSoNgayLamViec = (item.SoGioCong ?? 0) / 8d;
                item.TongNgayHuongLuong = item.TongGioHuongLuong / 8d;
                item.TongNgayKhongHuongLuong = item.TongGioKhongHuongLuong / 8d;
                item.LechNgaySoVoiMayChamCong = item.TongSoNgayLamViec - item.SoNgayChamCong;
            }
        }

        /// <summary>Số liệu xem trực tiếp trên trang, cùng cách tính với tệp Excel</summary>
        [HttpPost, Route("du-lieu")]
        [AttributePermission(Action = ActionType.THONGKE)]
        public IActionResult DuLieu(GetListThongKeSoGioCongRequest request)
        {
            try
            {
                request.PageIndex = 0;
                request.RowPerPage = int.MaxValue;
                var result = _service.ThongKeSoGioCongNhanVien(request);
                if (result.Error) throw new Exception(result.Message);
                var datas = (result.Data as GetListPagingResponse)?.Data as List<MODELThongKeSoGioCong>;
                TinhNgay(datas);
                return Ok(new ApiOkResponse(datas ?? new List<MODELThongKeSoGioCong>()));
            }
            catch (Exception ex)
            {
                LogError(HttpContext.User.Identity?.Name + " / Lỗi DuLieu giờ công", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // 11/12/2026 tối — Kết quả tích luỹ: CEO quản lý loại trừ / chỉ định ẩn. Quyền CEO kiểm trong SP (fn_HT_LaCeo), người khác nhận lỗi.
        [HttpPost, Route("thongke-loaitru")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult LoaiTru(ThongKeLoaiTruRequest request)
        {
            try
            {
                var result = _service.LoaiTru(request ?? new ThongKeLoaiTruRequest());
                if (result.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                if (!string.Equals(request?.Lenh, "ds", StringComparison.OrdinalIgnoreCase) && !string.IsNullOrEmpty(request?.Lenh))
                    LogInfo(HttpContext.User.Identity?.Name + " / ThongKe LoaiTru " + request!.Lenh + " " + request.Loai + " " + (request.TaiKhoanId ?? request.NhanSuId ?? request.Id), new Exception(request.LyDo ?? ""));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi ThongKe LoaiTru"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, ex.Message));
            }
        }

        [HttpPost, Route("thongke-giocongthang")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetThongKeGioCongPhongBan(GetThongKeGioCongPhongBanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetThongKeGioCongPhongBan(request);

                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {

                    LogInfo(HttpContext.User.Identity.Name + " / GetThongKeGioCongPhongBan", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }

            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetThongKeGioCongPhongBan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thongke-header-canhan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetHeaderCaNhan(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetHeaderCaNhan();

                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {

                    LogInfo(HttpContext.User.Identity.Name + " / GetThongKeGioCongPhongBan", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }

            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetThongKeGioCongPhongBan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("canh-bao-duyet")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetCanhBaoDuyet(GetAllRequest request)
        {
            try
            {
                var result = _service.GetCanhBaoDuyet();
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                if (result.Data.LoiNoiBo.Any())
                {
                    LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCanhBaoDuyet"), new Exception(string.Join("; ", result.Data.LoiNoiBo)));
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCanhBaoDuyet"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
