using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Dtos;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Requests;
using REPONSITORY.QUANLYNHANSU.PHIEUINLUONG;

namespace BE.Controllers.QUANLYNHANSU
{
    [Route("api/[controller]")]
    [ApiController]
    public class PhieuInLuongController : BaseController<PhieuInLuongController>
    {
        private readonly IPhieuInLuongService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public PhieuInLuongController(IPhieuInLuongService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("get-phieu-in-luong")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetPhieuInLuong(GetPhieuInLuongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPhieuInLuong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPhieuInLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult Export(GetPhieuInLuongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var exportResponse = BuildExportExcelResponse(_service, _webHostEnvironment, request);
                return Ok(exportResponse);
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User?.Identity?.Name, "Lỗi Export PhieuInLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        internal static object BuildExportExcelResponse(IPhieuInLuongService service, IWebHostEnvironment webHostEnvironment, GetPhieuInLuongRequest request)
        {
            var result = service.GetPhieuInLuong(request);
            if (result.Error)
            {
                return new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message);
            }

            var data = result.Data;
            if (data == null)
            {
                return new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, "Không tìm thấy dữ liệu phiếu lương.");
            }

            string templateFullPath = Path.Combine(webHostEnvironment.ContentRootPath, @"Template\NhanSu\Luong\Template_PhieuInLuong.xlsx");
            if (!System.IO.File.Exists(templateFullPath))
            {
                return new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, "Không tìm thấy file template phiếu in lương.");
            }

            WorkbookDesigner designer = new WorkbookDesigner();
            designer.Workbook = new Workbook(templateFullPath);
            Worksheet worksheet = designer.Workbook.Worksheets[0];

            string FormatNonZero(string? val) => string.IsNullOrWhiteSpace(val) || val.Trim() == "0" ? "" : val;
            string FormatPercent(string? val) => string.IsNullOrWhiteSpace(val) || val.Trim() == "0" ? "" : val + "%";

            worksheet.Replace("<<Thang>>", request.ThangNam.ToString("MM/yyyy"));
            worksheet.Replace("<<MaNhanSu>>", data.MaNhanSu ?? "");
            worksheet.Replace("<<HoTen>>", data.HoTen ?? "");
            worksheet.Replace("<<SoNgayTieuChuan>>", data.SoNgayTieuChuan ?? "");
            worksheet.Replace("<<ViTriViecLam>>", data.ViTriViecLam ?? "");
            worksheet.Replace("<<SoNgayLamViec>>", data.SoNgayLamViec ?? "");
            worksheet.Replace("<<BacLuong>>", FormatNonZero(data.BacLuong));
            worksheet.Replace("<<HeSoLuong>>", FormatNonZero(data.HeSoLuong));
            worksheet.Replace("<<LuongToiThieuVung>>", FormatNonZero(data.LuongToiThieuVung));
            worksheet.Replace("<<LuongCoBan>>", FormatNonZero(data.LuongCoBan));
            worksheet.Replace("<<TyLeBhNld>>", FormatPercent(data.TyLeBhNld));
            worksheet.Replace("<<TienBhNld>>", FormatNonZero(data.TienBhNld));
            worksheet.Replace("<<TyLeBhCty>>", FormatPercent(data.TyLeBhCty));
            worksheet.Replace("<<TienBhCty>>", FormatNonZero(data.TienBhCty));
            worksheet.Replace("<<TongTyLeBh>>", FormatPercent(data.TongTyLeBh));
            worksheet.Replace("<<TongTienBh>>", FormatNonZero(data.TongTienBh));

            var hasPhuCap = (data.DsPhuCap != null && data.DsPhuCap.Count > 0) || !string.IsNullOrWhiteSpace(FormatNonZero(data.TongPhuCap));
            worksheet.Replace("<<TongPhuCap>>", hasPhuCap ? (data.TongPhuCap ?? "0") : "");
            worksheet.Replace("<<TongGiamTru>>", FormatNonZero(data.TongGiamTru));
            worksheet.Replace("<<ThucLinh>>", FormatNonZero(data.ThucLinh));

            designer.SetDataSource("PhuCap", data.DsPhuCap ?? new List<ModelPhuCapGroup>());
            designer.SetDataSource("GiamTru", data.DsGiamTru ?? new List<ModelGiamTruGroup>());
            designer.Process(false);

            var options = new AutoFitterOptions
            {
                AutoFitWrappedTextType = AutoFitWrappedTextType.Paragraph,
                AutoFitMergedCellsType = AutoFitMergedCellsType.EachLine
            };
            worksheet.AutoFitRows(options);

            string base64 = "";
            using (MemoryStream ms = new MemoryStream())
            {
                designer.Workbook.Save(ms, Aspose.Cells.SaveFormat.Xlsx);
                base64 = Convert.ToBase64String(ms.ToArray());
            }

            return new ApiOkResponse(new
            {
                Status = true,
                Data = base64,
                Message = "Xuất dữ liệu thành công"
            });
        }
    }
}
