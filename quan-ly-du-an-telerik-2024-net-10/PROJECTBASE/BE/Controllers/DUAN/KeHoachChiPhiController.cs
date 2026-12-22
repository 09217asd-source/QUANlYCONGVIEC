using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.DUAN.KeHoachChiPhi.Requests;
using REPONSITORY.DUAN.KeHoachChiPhi;
using System;
using System.Collections.Generic;
using System.IO;

namespace BE.Controllers.DUAN
{
    [Route("api/[controller]")]
    [ApiController]
    public partial class KeHoachChiPhiController : BaseController<KeHoachChiPhiController>
    {
        private readonly IKeHoachChiPhiService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public KeHoachChiPhiController(IKeHoachChiPhiService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(GetListKeHoachRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi GetList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-by-id")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi GetById", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-by-post")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetByPost(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetByPost(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                if (result.Data?.Id is Guid idKh && idKh != Guid.Empty && result.Data.DuAnId != Guid.Empty)   // 16/12/2026: khoá kế hoạch đã duyệt (KeHoachChiPhiController.Duyet.cs)
                {
                    var khoa = DocKhoaDaDuyet(idKh, result.Data.DuAnId);
                    result.Data.SoDongKeHoachThucHien = khoa.SoDongTab04;
                    if (result.Data.TrangThai == 2) result.Data.LyDoKhoa = khoa.LyDoKhoa;
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi GetByPost", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("insert")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult Insert(PostKeHoachChiPhiRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                ChuanBiLuu(request, false);   // 12/12: máy chủ quyết trạng thái (KeHoachChiPhiController.Duyet.cs)
                var result = _service.Insert(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                if (result.Data != null && result.Data.TrangThai == 1) ThongBaoDuyet(result.Data.Id, "CHO");
                LogInfo($"{HttpContext.User?.Identity?.Name} / KeHoachChiPhi Insert", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi Insert", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult Update(PostKeHoachChiPhiRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                ChuanBiLuu(request, true);   // 12/12: máy chủ quyết trạng thái; đã duyệt → phiên bản mới (KeHoachChiPhiController.Duyet.cs)
                var result = _service.Update(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                if (result.Data != null && result.Data.TrangThai == 1) ThongBaoDuyet(result.Data.Id, "CHO");
                LogInfo($"{HttpContext.User?.Identity?.Name} / KeHoachChiPhi Update", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi Update", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("delete-list")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult DeleteList(DeleteListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo($"{HttpContext.User?.Identity?.Name} / KeHoachChiPhi DeleteList", new Exception($"Count: {request.Ids?.Count}"));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi DeleteList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-combobox-du-an-chua-co-ke-hoach")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetComboboxDuAnChuaCoKeHoach(GetByIdRequest request)
        {
            try
            {
                var result = _service.GetComboboxDuAnChuaCoKeHoach(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(LocTheoPhanCap(result.Data)));   // 12/12/2026 — phân cấp chi phí: chỉ dự án trong phạm vi
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi GetComboboxDuAnChuaCoKeHoach", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("gui-duyet")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult GuiDuyet(PostGuiDuyetKeHoachChiPhiRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GuiDuyet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                foreach (var id in (request.Ids ?? new List<Guid>()).Distinct())   // 12/12: báo người duyệt
                    if (DocKeHoach(id)?.TrangThai == 1) ThongBaoDuyet(id, "CHO");
                LogInfo($"{HttpContext.User?.Identity?.Name} / KeHoachChiPhi GuiDuyet", new Exception($"Count: {request.Ids?.Count}"));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi GuiDuyet", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("duyet")]
        [AttributePermission(Action = ActionType.DUYET)]
        public IActionResult Duyet(DuyetKeHoachChiPhiRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var khHt = DocKeHoach(request.Id);   // 16/12 KHTH: kế hoạch lập ở tab «Kế hoạch thực hiện» phải qua bước Kế toán kiểm tra → duyệt ở tab đó
                if (khHt is { TrangThai: not 2 } k0 && DocKhoaDaDuyet(request.Id, k0.DuAnId).LyDoKhoa != null) throw new Exception("Kế hoạch lập ở tab «Kế hoạch thực hiện» của dự án — kiểm tra và phê duyệt ở tab đó.");
                var nguoiGui = khHt?.NguoiSua;   // 12/12: người lập / gửi — báo kết quả sau khi duyệt
                var result = _service.Duyet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                if (request.TrangThai == 2 || request.TrangThai == 3) ThongBaoDuyet(request.Id, request.TrangThai == 2 ? "DUYET" : "TRALAI", nguoiGui);
                LogInfo($"{HttpContext.User?.Identity?.Name} / KeHoachChiPhi Duyet", new Exception($"Id: {request.Id}, TrangThai: {request.TrangThai}"));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi Duyet", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("de-nghi-dieu-chinh")]
        [AttributePermission(Action = ActionType.DUYET)]
        public IActionResult DeNghiDieuChinh(DeNghiDieuChinhRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var cu = DocKeHoach(request.Id) ?? throw new Exception("Không tìm thấy kế hoạch chi phí.");   // 16/12/2026: cùng quy tắc khoá với khi Lưu
                if (cu.TrangThai != 2) throw new Exception("Chỉ điều chỉnh kế hoạch đã duyệt.");
                if (DocKhoaDaDuyet(request.Id, cu.DuAnId).LyDoKhoa is string lyDoKhoa) throw new Exception(lyDoKhoa);
                if (string.IsNullOrWhiteSpace(request.LyDoDieuChinh)) throw new Exception("Vui lòng nhập lý do điều chỉnh.");
                var result = _service.DeNghiDieuChinh(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo($"{HttpContext.User?.Identity?.Name} / KeHoachChiPhi DeNghiDieuChinh", new Exception($"OldId: {request.Id}"));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi DeNghiDieuChinh", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-phien-ban")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListPhienBan(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListPhienBan(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi GetListPhienBan", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult Export(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.Export(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }

                var data = result.Data;
                if (data == null)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, "Không tìm thấy dữ liệu để xuất"));
                }

                string exportPath = @"Files/Temp/DuAn/KeHoachChiPhi/";
                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\DuAn\KeHoachChiPhiDuAn.xlsx");
                string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\Files\Temp\DuAn\KeHoachChiPhi");
                string exportFileName = string.Format("KeHoachChiPhi_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                if (!Directory.Exists(exportPathMap))
                {
                    Directory.CreateDirectory(exportPathMap);
                }

                string exportFullPath = Path.Combine(exportPathMap, exportFileName);
                System.IO.File.Copy(templateFullPath, exportFullPath, true);

                WorkbookDesigner designer = new WorkbookDesigner();
                designer.Workbook = new Workbook(exportFullPath);
                Worksheet worksheet = designer.Workbook.Worksheets[0];

                worksheet.Replace("<<TenDuAn>>", data.TenDuAn ?? "");
                worksheet.Replace("<<ChuDauTu>>", data.ChuDauTu ?? "");
                worksheet.Replace("<<NgayKeHoach>>", data.NgayKeHoach ?? "");
                worksheet.Replace("<<SoNhomViec>>", data.SoNhomViec ?? "");
                worksheet.Replace("<<NguoiPheDuyet>>", data.NguoiPheDuyet ?? "");
                worksheet.Replace("<<TongCong>>", data.TongCong ?? "0");
                worksheet.Replace("<<TongCong_Chu>>", data.TongCong_Chu ?? "");

                designer.SetDataSource("Individual", data.ChiTiets ?? new List<ModelKeHoachChiPhiExportChiTiet>());
                designer.Process(false);

                var options = new Aspose.Cells.AutoFitterOptions
                {
                    AutoFitWrappedTextType =
                        Aspose.Cells.AutoFitWrappedTextType.Paragraph,

                    AutoFitMergedCellsType =
                        Aspose.Cells.AutoFitMergedCellsType.EachLine
                };

                worksheet.AutoFitRows(options);

                designer.Workbook.Save(exportFullPath);

                LogInfo($"{HttpContext.User?.Identity?.Name} / KeHoachChiPhi Export", new Exception($"Id: {request.Id}"));

                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = exportPath + exportFileName,
                    Message = "Xuất dữ liệu thành công"
                }));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi Export", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
