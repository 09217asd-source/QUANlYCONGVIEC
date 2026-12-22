using Aspose.Cells;
using BE.Helper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests;
using REPONSITORY.QUANLYNHANSUCHINHLY.BANGLUONG;
using REPONSITORY.QUANLYNHANSUCHINHLY.CHAMCONG;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    [Route("api/[controller]")]
    [ApiController]
    public class BangLuongChinhLyController : BaseController<BangLuongChinhLyController>
    {
        private readonly IBangLuongChinhLyService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;
        private readonly IChamCongNhanSuDuAnService _serviceBangCong;
        private IUnitOfWork _unitOfWork;

        public BangLuongChinhLyController(IBangLuongChinhLyService service, IWebHostEnvironment webHostEnvironment, IUnitOfWork unitOfWork, IChamCongNhanSuDuAnService serviceBangCong)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
            _unitOfWork = unitOfWork;
            _serviceBangCong = serviceBangCong;
        }
        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(PostBangLuongChinhLyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                // 10/12/2026 phạm vi dự án (BE/Helper/PhamViDuAn.cs): người chỉ quản lý chấm công theo phân công chỉ xem tiền công dự án được giao
                { var pvBl = BE.Helper.PhamViDuAn.Loi(HttpContext, BE.Helper.PhamViDuAn.XEM, request?.DuAnId); if (pvBl != null) throw new Exception(pvBl); }
                var result = _service.GetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi ChamCongNhanSuDuAn GetList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult Export(PostBangLuongChinhLyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                // 10/12/2026 phạm vi dự án (BE/Helper/PhamViDuAn.cs): người chỉ quản lý chấm công theo phân công chỉ xem tiền công dự án được giao
                { var pvBl = BE.Helper.PhamViDuAn.Loi(HttpContext, BE.Helper.PhamViDuAn.XEM, request?.DuAnId); if (pvBl != null) throw new Exception(pvBl); }

                var result = _service.GetList(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }

                var data = result.Data;
                if (data == null)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, "Không tìm thấy dữ liệu để xuất"));
                }

                string exportPath = @"Files/Temp/ChinhLi/BangLuongChinhLi/";
                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\ChinhLi\BangLuongChinhLi.xlsx");
                string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\Files\Temp\ChinhLi\BangLuongChinhLi");
                string exportFileName = string.Format("BangLuongChinhLi_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                if (!Directory.Exists(exportPathMap))
                {
                    Directory.CreateDirectory(exportPathMap);
                }

                string exportFullPath = Path.Combine(exportPathMap, exportFileName);
                System.IO.File.Copy(templateFullPath, exportFullPath, true);

                WorkbookDesigner designer = new WorkbookDesigner();
                designer.Workbook = new Workbook(exportFullPath);
                Worksheet worksheet = designer.Workbook.Worksheets[0];

                var maNoiLamViec = _unitOfWork.GetRepository<DM_NOILAMVIECCHINHLY>().Find(x => x.Id == request.NoiLamViecId);

                worksheet.Replace("<<TieuDe>>", (maNoiLamViec != null ? maNoiLamViec.Ma.ToUpper() : "") + " - THÁNG " + request.Thang?.ToString("MM/yyyy"));
                worksheet.Replace("<<NgayLap>>", "ngày " + DateTime.Now.ToString("dd") + " tháng " + DateTime.Now.ToString("MM") + " năm " + DateTime.Now.ToString("yyyy"));

                designer.SetDataSource("Individual", data.Data ?? new List<MODELBangLuongChinhLy>());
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

                LogInfo($"{HttpContext.User?.Identity?.Name} / BangLuongChinhLy Export", new Exception($"Id: {request.NoiLamViecId}"));

                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = exportPath + exportFileName,
                    Message = "Xuất dữ liệu thành công"
                }));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi BangLuongChinhLy Export", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("giao-dich-export")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GiaoDich_Export(PostBangLuongChinhLyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                // 10/12/2026 phạm vi dự án (BE/Helper/PhamViDuAn.cs): người chỉ quản lý chấm công theo phân công chỉ xem tiền công dự án được giao
                { var pvBl = BE.Helper.PhamViDuAn.Loi(HttpContext, BE.Helper.PhamViDuAn.XEM, request?.DuAnId); if (pvBl != null) throw new Exception(pvBl); }

                var result = _service.GiaoDich_GetList(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
                }

                var data = result.Data;
                if (data == null)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, "Không tìm thấy dữ liệu để xuất"));
                }

                string exportPath = @"Files/Temp/ChinhLi/BangLuongChinhLi/";
                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\ChinhLi\DanhSachGiaoDich.xlsx");
                string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\Files\Temp\ChinhLi\BangLuongChinhLi");
                string exportFileName = string.Format("DanhSachGiaoDich_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                if (!Directory.Exists(exportPathMap))
                {
                    Directory.CreateDirectory(exportPathMap);
                }

                string exportFullPath = Path.Combine(exportPathMap, exportFileName);
                System.IO.File.Copy(templateFullPath, exportFullPath, true);

                WorkbookDesigner designer = new WorkbookDesigner();
                designer.Workbook = new Workbook(exportFullPath);
                Worksheet worksheet = designer.Workbook.Worksheets[0];

                designer.SetDataSource("Individual", data.Data ?? new List<MODELBangLuongChinhLy_GiaoDich>());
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

                LogInfo($"{HttpContext.User?.Identity?.Name} / BangLuongChinhLy GiaoDich_Export", new Exception($"Id: {request.NoiLamViecId}"));

                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = exportPath + exportFileName,
                    Message = "Xuất dữ liệu thành công"
                }));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi BangLuongChinhLy GiaoDich_Export", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export-tong-hop")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ExportTongHop(PostExportTongHopBangLuongRequest request)
        {
            try
            {
                // ==========================================
                // 1. KIỂM TRA REQUEST
                // ==========================================
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                // 10/12/2026 phạm vi dự án (BE/Helper/PhamViDuAn.cs): người chỉ quản lý chấm công theo phân công chỉ xem tiền công dự án được giao
                { var pvBl = BE.Helper.PhamViDuAn.Loi(HttpContext, BE.Helper.PhamViDuAn.XEM, request?.BangLuong?.DuAnId); if (pvBl != null) throw new Exception(pvBl); }

                if (request == null || request.BangLuong == null || request.BangCong == null)
                {
                    throw new Exception("Thông tin xuất dữ liệu không hợp lệ");
                }

                // ==========================================
                // 2. TẠO WORKBOOK BẢNG LƯƠNG
                // ==========================================
                Workbook workbookBangLuong = TaoWorkbookBangLuong(request.BangLuong);

                if (workbookBangLuong == null)
                {
                    throw new Exception("Không tạo được dữ liệu bảng lương");
                }

                // ==========================================
                // 3. TẠO WORKBOOK DANH SÁCH GIAO DỊCH
                // ==========================================
                Workbook workbookGiaoDich = TaoWorkbookGiaoDich(request.BangLuong);

                if (workbookGiaoDich == null)
                {
                    throw new Exception("Không tạo được dữ liệu danh sách giao dịch");
                }

                // ==========================================
                // 4. TẠO WORKBOOK BẢNG CÔNG
                // ==========================================
                Workbook workbookBangCong = TaoWorkbookBangCong(request.BangCong);

                if (workbookBangCong == null)
                {
                    throw new Exception("Không tạo được dữ liệu bảng công");
                }

                // ==========================================
                // 5. WORKBOOK CHÍNH
                // ==========================================
                Workbook workbook = workbookBangLuong;

                // Sheet 1: BangLuong
                if (workbook.Worksheets.Count == 0)
                {
                    throw new Exception("Template bảng lương không có worksheet");
                }

                workbook.Worksheets[0].Name = "BangLuong";

                // ==========================================
                // 6. GHÉP SHEET DSGiaoDich
                // ==========================================
                if (workbookGiaoDich.Worksheets.Count == 0)
                {
                    throw new Exception("Template danh sách giao dịch không có worksheet");
                }

                int indexGiaoDich = workbook.Worksheets.Count;

                workbook.Combine(workbookGiaoDich);

                workbook.Worksheets[indexGiaoDich].Name = "DSGiaoDich";

                // ==========================================
                // 7. GHÉP SHEET BangCong
                // ==========================================
                Worksheet sheetBangCong = workbookBangCong.Worksheets["BangChamCong"];

                if (sheetBangCong == null)
                {
                    throw new Exception("Không tìm thấy worksheet BangChamCong");
                }

                int indexBangCong = workbook.Worksheets.Count;

                workbook.Combine(workbookBangCong);

                workbook.Worksheets[indexBangCong].Name = "BangCong";

                // ==========================================
                // 8. TẠO THƯ MỤC LƯU FILE
                // ==========================================
                string exportPath = @"Files/Temp/ChinhLi/BangLuongChinhLi/";

                string exportPathMap = Path.Combine(
                    _webHostEnvironment.ContentRootPath,
                    @"wwwroot\Files\Temp\ChinhLi\BangLuongChinhLi"
                );

                if (!Directory.Exists(exportPathMap))
                {
                    Directory.CreateDirectory(exportPathMap);
                }

                // ==========================================
                // 9. LƯU FILE EXCEL
                // ==========================================
                string exportFileName = $"BangLuongTongHop_{DateTime.Now:yyyyMMddHHmmssffff}.xlsx";

                string exportFullPath = Path.Combine(
                    exportPathMap,
                    exportFileName
                );

                workbook.Save(exportFullPath, SaveFormat.Xlsx);

                // ==========================================
                // 10. GHI LOG
                // ==========================================
                LogInfo(
                    $"{HttpContext.User?.Identity?.Name} / BangLuongChinhLi ExportTongHop",
                    new Exception($"Id: {request.BangLuong.NoiLamViecId}")
                );

                // ==========================================
                // 11. TRẢ KẾT QUẢ
                // ==========================================
                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = exportPath + exportFileName,
                    Message = "Xuất dữ liệu thành công"
                }));
            }
            catch (Exception ex)
            {
                LogError(
                    $"{HttpContext.User?.Identity?.Name} / Lỗi BangLuongChinhLi ExportTongHop",
                    ex
                );

                return Ok(new ApiResponse(
                    false,
                    (int)MODELS.COMMON.StatusCode.InternalError,
                    ex.Message
                ));
            }
        }
        private Workbook TaoWorkbookBangLuong(PostBangLuongChinhLyRequest request)
        {
            var result = _service.GetList(request);

            if (result.Error)
                throw new Exception(result.Message);

            var data = result.Data;

            if (data == null)
                throw new Exception("Không tìm thấy dữ liệu bảng lương");

            string templateFullPath = Path.Combine(
                _webHostEnvironment.ContentRootPath,
                @"Template\ChinhLi\BangLuongChinhLi.xlsx"
            );

            WorkbookDesigner designer = new WorkbookDesigner
            {
                Workbook = new Workbook(templateFullPath)
            };

            Worksheet worksheet = designer.Workbook.Worksheets[0];

            var maNoiLamViec = _unitOfWork
                .GetRepository<DM_NOILAMVIECCHINHLY>()
                .Find(x => x.Id == request.NoiLamViecId);

            worksheet.Replace(
                "<<TieuDe>>",
                (maNoiLamViec != null ? maNoiLamViec.Ma.ToUpper() : "")
                + " - THÁNG "
                + request.Thang?.ToString("MM/yyyy")
            );

            worksheet.Replace(
                "<<NgayLap>>",
                "ngày " + DateTime.Now.ToString("dd")
                + " tháng " + DateTime.Now.ToString("MM")
                + " năm " + DateTime.Now.ToString("yyyy")
            );

            designer.SetDataSource(
                "Individual",
                data.Data ?? new List<MODELBangLuongChinhLy>()
            );

            designer.Process(false);

            return designer.Workbook;
        }
        private Workbook TaoWorkbookGiaoDich(PostBangLuongChinhLyRequest request)
        {
            var result = _service.GiaoDich_GetList(request);

            if (result.Error)
                throw new Exception(result.Message);

            var data = result.Data;

            if (data == null)
                throw new Exception("Không tìm thấy dữ liệu giao dịch");

            string templateFullPath = Path.Combine(
                _webHostEnvironment.ContentRootPath,
                @"Template\ChinhLi\DanhSachGiaoDich.xlsx"
            );

            WorkbookDesigner designer = new WorkbookDesigner
            {
                Workbook = new Workbook(templateFullPath)
            };

            designer.SetDataSource(
                "Individual",
                data.Data ?? new List<MODELBangLuongChinhLy_GiaoDich>()
            );

            designer.Process(false);

            return designer.Workbook;
        }

        private Workbook TaoWorkbookBangCong(GetThongTinChamCongRequest request)
        {
            // ==========================================
            // KIỂM TRA VÀ LẤY DỮ LIỆU
            // ==========================================
            if (request == null || !request.NgayChamCong.HasValue)
                throw new Exception("Vui lòng chọn tháng chấm công");

            var result = _serviceBangCong.BangChamCongExport(request);

            if (result == null || result.Error)
                throw new Exception(result?.Message ?? "Không thể lấy dữ liệu chấm công");

            var data = result.Data as List<MODELBangChamCong>;

            if (data == null || !data.Any())
                throw new Exception("Không tìm thấy dữ liệu chấm công");

            #region DANH SÁCH NGÀY TRONG THÁNG
            DateTime ngayDauThang = new DateTime(
                request.NgayChamCong.Value.Year,
                request.NgayChamCong.Value.Month,
                1);

            int soNgayTrongThang = DateTime.DaysInMonth(
                ngayDauThang.Year,
                ngayDauThang.Month);

            var danhSachNgay = Enumerable
                .Range(0, soNgayTrongThang)
                .Select(i => ngayDauThang.AddDays(i))
                .ToList();
            #endregion

            #region NHÓM NHÂN VIÊN VÀ CÔNG VIỆC
            var danhSachNhanVien = data
                .GroupBy(x => x.HoTen)
                .Select(g => new
                {
                    HoTen = g.Key,
                    Ten = g.Select(x => x.Ten).FirstOrDefault(),
                    CongViec = g
                        .GroupBy(x => x.CongViec)
                        .Select(cv => new
                        {
                            TenCongViec = cv.Key,
                            ChiTiet = cv.OrderBy(x => x.Ngay).ToList()
                        })
                        .OrderBy(x => x.TenCongViec)
                        .ToList()
                })
                .OrderBy(x => x.Ten)
                .ThenBy(x => x.HoTen)
                .ToList();
            #endregion


            // Đường dẫn tương đối để trả về URL file
            string exportPath = "Files/Temp/ChinhLi/BangChamCongChinhLi/";

            // Đường dẫn vật lý của file Template
            string templateFullPath = Path.Combine(
                _webHostEnvironment.ContentRootPath,
                "Template",
                "ChinhLi",
                "BangChamCongChinhLi.xlsx");

            // Đường dẫn vật lý thư mục lưu file Export trong wwwroot
            string exportPathMap = Path.Combine(
                _webHostEnvironment.WebRootPath,
                "Files",
                "Temp",
                "ChinhLi",
                "BangChamCongChinhLi");

            // Tên file
            string exportFileName = string.Format(
                "BangChamCongDuAn_{0}.xlsx",
                DateTime.Now.ToString("yyyyMMddHHmmssffff"));

            // ==========================================
            // 2. KIỂM TRA TEMPLATE
            // ==========================================
            if (!System.IO.File.Exists(templateFullPath))
            {
                throw new Exception(
                    $"Không tìm thấy file template: {templateFullPath}");
            }

            // ==========================================
            // 3. TẠO THƯ MỤC EXPORT
            // ==========================================
            if (!Directory.Exists(exportPathMap))
            {
                Directory.CreateDirectory(exportPathMap);
            }

            // ==========================================
            // 4. COPY FILE TEMPLATE
            // ==========================================
            string exportFullPath = Path.Combine(
                exportPathMap,
                exportFileName);

            System.IO.File.Copy(
                templateFullPath,
                exportFullPath,
                true);

            // ==========================================
            // 5. KHỞI TẠO WORKBOOK
            // ==========================================
            Workbook workbook = new Workbook(exportFullPath);

            Worksheet worksheet = workbook.Worksheets["BangChamCong"];

            if (worksheet == null)
            {
                throw new Exception(
                    "Không tìm thấy Sheet BangChamCong trong file Excel");
            }

            #region CẤU HÌNH VỊ TRÍ CỘT VÀ DÒNG
            int colSTT = 0;
            int colHoTen = 1;
            int colCongViec = 2;
            int firstDateCol = 3;

            int rowThu = 1;
            int rowNgay = 2;
            int rowHeader = 3;
            int firstDataRow = 4;

            int soCotMoiNgay = 4;

            int lastCol = firstDateCol + (danhSachNgay.Count * soCotMoiNgay) - 1;
            #endregion

            #region GHI TIÊU ĐỀ CỐ ĐỊNH
            worksheet.Cells.Merge(rowThu, colSTT, 3, 1);
            worksheet.Cells.Merge(rowThu, colHoTen, 3, 1);
            worksheet.Cells.Merge(rowThu, colCongViec, 3, 1);

            worksheet.Cells[rowThu, colSTT].PutValue("STT");
            worksheet.Cells[rowThu, colHoTen].PutValue("Họ tên");
            worksheet.Cells[rowThu, colCongViec].PutValue("Công việc");
            #endregion

            #region GHI TIÊU ĐỀ NGÀY TRONG THÁNG
            var culture = new System.Globalization.CultureInfo("vi-VN");

            for (int i = 0; i < danhSachNgay.Count; i++)
            {
                DateTime ngay = danhSachNgay[i];

                int colStart = firstDateCol + (i * soCotMoiNgay);

                worksheet.Cells.Merge(rowThu, colStart, 1, soCotMoiNgay);
                worksheet.Cells.Merge(rowNgay, colStart, 1, soCotMoiNgay);

                worksheet.Cells[rowThu, colStart].PutValue(
                    ngay.ToString("dddd", culture));

                worksheet.Cells[rowNgay, colStart].PutValue(
                    ngay.ToString("dd/MM/yyyy"));

                worksheet.Cells[rowHeader, colStart].PutValue("T.gian");
                worksheet.Cells[rowHeader, colStart + 1].PutValue("Loại");
                worksheet.Cells[rowHeader, colStart + 2].PutValue("Nội dung");
                worksheet.Cells[rowHeader, colStart + 3].PutValue("K.lượng");

                // Tăng chiều rộng cột Nội dung gấp 3 lần
                int colNoiDung = colStart + 2;

                double widthHienTai = worksheet.Cells.GetColumnWidth(colNoiDung);

                worksheet.Cells.SetColumnWidth(
                    colNoiDung,
                    widthHienTai * 3);
            }
            #endregion

            #region GHI DỮ LIỆU NHÂN VIÊN

            int currentRow = firstDataRow;
            int stt = 1;

            foreach (var nhanVien in danhSachNhanVien)
            {
                int startRowNhanVien = currentRow;

                bool isFirstJob = true;

                foreach (var congViec in nhanVien.CongViec)
                {
                    // STT
                    worksheet.Cells[currentRow, colSTT].PutValue(
                        isFirstJob ? stt.ToString() : "");

                    // Họ tên
                    worksheet.Cells[currentRow, colHoTen].PutValue(
                        isFirstJob ? nhanVien.HoTen : "");

                    // Công việc
                    worksheet.Cells[currentRow, colCongViec].PutValue(
                        congViec.TenCongViec);

                    foreach (var item in congViec.ChiTiet)
                    {
                        if (!item.Ngay.HasValue)
                            continue;

                        int dateIndex = (
                            item.Ngay.Value.Date - ngayDauThang
                        ).Days;

                        if (dateIndex < 0 || dateIndex >= danhSachNgay.Count)
                            continue;

                        int colStart = firstDateCol + (dateIndex * soCotMoiNgay);

                        // TGian
                        if (item.TGian.HasValue)
                        {
                            worksheet.Cells[currentRow, colStart].PutValue(
                                Convert.ToDouble(item.TGian.Value));
                        }

                        // Loại
                        worksheet.Cells[currentRow, colStart + 1].PutValue(
                            item.Loai);

                        // Nội dung
                        worksheet.Cells[currentRow, colStart + 2].PutValue(
                            item.NoiDung);

                        // KLượng
                        if (item.KLuong.HasValue)
                        {
                            worksheet.Cells[currentRow, colStart + 3].PutValue(
                                Convert.ToDouble(item.KLuong.Value));
                        }
                    }

                    currentRow++;
                    isFirstJob = false;
                }

                // Merge STT và Họ tên theo số dòng công việc của nhân viên
                int soDongNhanVien = currentRow - startRowNhanVien;

                if (soDongNhanVien > 1)
                {
                    // Merge cột A - STT
                    worksheet.Cells.Merge(
                        startRowNhanVien,
                        colSTT,
                        soDongNhanVien,
                        1);

                    // Merge cột B - Họ tên
                    worksheet.Cells.Merge(
                        startRowNhanVien,
                        colHoTen,
                        soDongNhanVien,
                        1);
                }

                stt++;
            }

            #endregion

            #region XÁC ĐỊNH VÙNG BẢNG
            int lastRow = Math.Max(currentRow - 1, rowHeader);

            var tableRange = worksheet.Cells.CreateRange(
                rowThu,
                colSTT,
                lastRow - rowThu + 1,
                lastCol - colSTT + 1);
            #endregion

            #region STYLE TOÀN BỘ BẢNG
            Style tableStyle = workbook.CreateStyle();

            tableStyle.Font.Name = "Times New Roman";
            tableStyle.VerticalAlignment = TextAlignmentType.Center;
            tableStyle.IsTextWrapped = true;

            tableStyle.SetBorder(
                BorderType.TopBorder,
                CellBorderType.Thin,
                System.Drawing.Color.Black);

            tableStyle.SetBorder(
                BorderType.BottomBorder,
                CellBorderType.Thin,
                System.Drawing.Color.Black);

            tableStyle.SetBorder(
                BorderType.LeftBorder,
                CellBorderType.Thin,
                System.Drawing.Color.Black);

            tableStyle.SetBorder(
                BorderType.RightBorder,
                CellBorderType.Thin,
                System.Drawing.Color.Black);

            tableRange.ApplyStyle(
                tableStyle,
                new StyleFlag
                {
                    Font = true,
                    VerticalAlignment = true,
                    WrapText = true,
                    Borders = true
                });
            #endregion

            #region STYLE HEADER
            Style headerStyle = workbook.CreateStyle();

            headerStyle.Font.Name = "Times New Roman";
            headerStyle.Font.IsBold = true;
            headerStyle.HorizontalAlignment = TextAlignmentType.Center;
            headerStyle.VerticalAlignment = TextAlignmentType.Center;
            headerStyle.IsTextWrapped = true;

            worksheet.Cells.CreateRange(
                rowThu,
                colSTT,
                rowHeader - rowThu + 1,
                lastCol - colSTT + 1)
                .ApplyStyle(headerStyle, new StyleFlag
                {
                    Font = true,
                    HorizontalAlignment = true,
                    VerticalAlignment = true,
                    WrapText = true
                });
            #endregion

            #region STYLE DỮ LIỆU
            if (currentRow > firstDataRow)
            {
                Style dataStyle = workbook.CreateStyle();

                dataStyle.Font.Name = "Times New Roman";
                dataStyle.VerticalAlignment = TextAlignmentType.Center;
                dataStyle.IsTextWrapped = true;

                worksheet.Cells.CreateRange(
                    firstDataRow,
                    colSTT,
                    currentRow - firstDataRow,
                    lastCol - colSTT + 1)
                    .ApplyStyle(dataStyle, new StyleFlag
                    {
                        Font = true,
                        VerticalAlignment = true,
                        WrapText = true
                    });

                // STT căn giữa
                Style sttStyle = workbook.CreateStyle();

                sttStyle.Font.Name = "Times New Roman";
                sttStyle.HorizontalAlignment = TextAlignmentType.Center;
                sttStyle.VerticalAlignment = TextAlignmentType.Center;

                worksheet.Cells.CreateRange(
                    firstDataRow,
                    colSTT,
                    currentRow - firstDataRow,
                    1)
                    .ApplyStyle(sttStyle, new StyleFlag
                    {
                        Font = true,
                        HorizontalAlignment = true,
                        VerticalAlignment = true
                    });

                // TGian và KLượng căn phải
                Style rightStyle = workbook.CreateStyle();

                rightStyle.Font.Name = "Times New Roman";
                rightStyle.HorizontalAlignment = TextAlignmentType.Right;
                rightStyle.VerticalAlignment = TextAlignmentType.Center;

                for (int i = 0; i < danhSachNgay.Count; i++)
                {
                    int colStart = firstDateCol + (i * soCotMoiNgay);

                    // Cột TGian
                    worksheet.Cells.CreateRange(
                        firstDataRow,
                        colStart,
                        currentRow - firstDataRow,
                        1)
                        .ApplyStyle(rightStyle, new StyleFlag
                        {
                            Font = true,
                            HorizontalAlignment = true,
                            VerticalAlignment = true
                        });

                    // Cột KLượng
                    worksheet.Cells.CreateRange(
                        firstDataRow,
                        colStart + 3,
                        currentRow - firstDataRow,
                        1)
                        .ApplyStyle(rightStyle, new StyleFlag
                        {
                            Font = true,
                            HorizontalAlignment = true,
                            VerticalAlignment = true
                        });
                }
            }
            #endregion

            #region CHIỀU CAO HEADER
            worksheet.Cells.SetRowHeight(rowThu, 25);
            worksheet.Cells.SetRowHeight(rowNgay, 25);
            worksheet.Cells.SetRowHeight(rowHeader, 30);
            #endregion

            return workbook;
        }

        [HttpPost, Route("chot-bang-luong")]
        [AttributePermission(Action = ActionType.DUYET)] // 09/12/2026: chốt sản lượng/lương chỉ cho người có quyền DUYỆT (chủ dự án yêu cầu: chỉ người có thẩm quyền được chốt)
        public IActionResult ChotBangLuong(PostBangLuongChinhLyRequest request)
        {
            try
            {
                if (PhamViDuAn.Loi(HttpContext, PhamViDuAn.SUA, request?.DuAnId) != null) throw new Exception("Bạn chỉ chốt / mở khoá được bảng tiền công của dự án được phân công quản lý chấm công.");   // 10/12/2026 phạm vi dự án
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ChotBangLuong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / ChotBangLuong", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ChotBangLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("mo-khoa-bang-luong")]
        [AttributePermission(Action = ActionType.DUYET)] // 09/12/2026: mở khoá (gỡ chốt) đối xứng với chốt — chỉ người có quyền DUYỆT
        public IActionResult MoKhoaBangLuong(PostBangLuongChinhLyRequest request)
        {
            try
            {
                if (PhamViDuAn.Loi(HttpContext, PhamViDuAn.SUA, request?.DuAnId) != null) throw new Exception("Bạn chỉ chốt / mở khoá được bảng tiền công của dự án được phân công quản lý chấm công.");   // 10/12/2026 phạm vi dự án
                var result = _service.MoKhoaBangLuong(request);
                if (result.Error)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
                }
                LogInfo(HttpContext.User.Identity.Name + " / MoKhoaBangLuong", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(new { request.DuAnId, request.NoiLamViecId, request.Thang })));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi MoKhoaBangLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
