using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Request;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.Requests;
using REPONSITORY.QUANLYNHANSUCHINHLY.CHAMCONG;
using System.Drawing;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    /// <summary>09/12/2026 — giữ KHOÁ QUYỀN cũ (ControllerName mà AttributePermission dùng) khi đổi tên lớp theo nguyên tắc «dự án» tổng quát.
    /// .NET 8 không có [ControllerName] sẵn → convention đặt ControllerModel.ControllerName.</summary>
    [AttributeUsage(AttributeTargets.Class)]
    public sealed class TenControllerCuAttribute : Attribute, Microsoft.AspNetCore.Mvc.ApplicationModels.IControllerModelConvention
    {
        public string Ten { get; }
        public TenControllerCuAttribute(string ten) { Ten = ten; }
        public void Apply(Microsoft.AspNetCore.Mvc.ApplicationModels.ControllerModel controller) => controller.ControllerName = Ten;
    }

    // 09/12/2026 — tên «dự án» tổng quát (DOCUMENTS/ClaudeMemory/nguyentac-ten-duan-tongquat-0912.md): mọi tên trong code là ChamCongNhanSuDuAn
    //   (lớp, URL, view, model, service). CHỈ khoá quyền giữ «chamcongnhansuchinhlycontroller» vì là DỮ LIỆU DB (PHANQUYEN, SYS_MENU.ControllerName,
    //   SP fn_CL_SL_Quyen / fn_CL_CHAMNHANH_Quyen / sp_CL_SANLUONG_NHANH…) — không đổi DB.
    //   [TenControllerCu] chỉ để AttributePermission xét quyền theo khoá cũ; đường API đặt cứng api/ChamCongNhanSuDuAn.
    [TenControllerCu("chamcongnhansuchinhly")]
    [Route("api/ChamCongNhanSuDuAn")]
    [ApiController]
    public partial class ChamCongNhanSuDuAnController : BaseController<ChamCongNhanSuDuAnController>
    {
        private readonly IChamCongNhanSuDuAnService _service;
        IWebHostEnvironment _webHostEnvironment;

        public ChamCongNhanSuDuAnController(IChamCongNhanSuDuAnService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }
        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(GetThongTinChamCongRequest request)
        {
            try
            {
                var pv = PhamViLoi(PV_XEM, request?.DuAnId); if (pv != null) throw new Exception(pv);   // 10/12/2026 phạm vi dự án (ChamCongNhanSuDuAnController.PhamVi.cs)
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
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi ChamCongNhanSuDuAn GetList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("get-list-new")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListNew(GetThongTinChamCongRequest request)
        {
            try
            {
                var pv = PhamViLoi(PV_XEM, request?.DuAnId); if (pv != null) throw new Exception(pv);   // 10/12/2026 phạm vi dự án (ChamCongNhanSuDuAnController.PhamVi.cs)
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListNew(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi ChamCongNhanSuDuAn GetListNew", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("get-by-post")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetByPost(GetThongTinChamCongPost request)
        {
            try
            {
                var pv = PhamViLoi(PV_XEM, request?.DuAnId); if (pv != null) throw new Exception(pv);   // 10/12/2026 phạm vi dự án (ChamCongNhanSuDuAnController.PhamVi.cs)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetByPost(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetByPost"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("insert-or-update")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult InsertOrUpdate(PostChamCongNhanSuDuAnRequest request)
        {
            try
            {
                var pv = PhamViLoi(PV_SUA, request?.DuAnId, request?.Id); if (pv != null) throw new Exception(pv);   // 10/12/2026 phạm vi dự án (ChamCongNhanSuDuAnController.PhamVi.cs)
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.InsertOrUpdate(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo($"{HttpContext.User?.Identity?.Name} / ChamCongNhanSuDuAn InsertOrUpdate", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi ChamCongNhanSuDuAn InsertOrUpdate", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("delete-list")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult DeleteList(List<GetThongTinChamCongPost> request)
        {
            try
            {
                foreach (var x in request ?? new()) { var pv = PhamViLoi(PV_SUA, x.DuAnId); if (pv != null) throw new Exception(pv); }   // 10/12/2026 phạm vi dự án (ChamCongNhanSuDuAnController.PhamVi.cs)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / DeleteList", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("delete-list-cham-cong")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult DeleteList_ChamCong(DeleteListRequest request)
        {
            try
            {
                var pv = PhamViLoi(PV_SUA, null, null, request?.Ids); if (pv != null) throw new Exception(pv);   // 10/12/2026 phạm vi dự án (ChamCongNhanSuDuAnController.PhamVi.cs)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteList_ChamCong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / DeleteList_ChamCong", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteList_ChamCong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("bang-cham-cong-export")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult BangChamCongExport(GetThongTinChamCongRequest request)
        {
            try
            {
                // 10/12/2026 — quyền NONE trước đây cho MỌI tài khoản đăng nhập xuất bảng chấm công mọi dự án → cần quyền Xem màn này (như lưới) + phạm vi dự án
                if (!AttributePermission.CoQuyen(HttpContext, "chamcongnhansuchinhly", ActionType.XEM))
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Bạn chưa có quyền xem Chấm công sản lượng."));
                { var pv = PhamViLoi(PV_XEM, request.DuAnId); if (pv != null) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, pv)); }
                if (request.NgayChamCong == null)
                {
                    return Ok(new ApiResponse(
                        false,
                        (int)MODELS.COMMON.StatusCode.BadRequest,
                        "Vui lòng chọn tháng chấm công"));
                }

                var result = _service.BangChamCongExport(request);

                if (result.Error)
                {
                    throw new Exception(result.Message);
                }

                var data = result.Data as List<MODELBangChamCong> ?? new List<MODELBangChamCong>();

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

                workbook.Save(exportFullPath, SaveFormat.Xlsx);

                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = exportPath + "/" + exportFileName,
                    Message = "Xuất dữ liệu thành công"
                }));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity.Name} / Lỗi Export", ex);

                return Ok(new ApiResponse(
                    false,
                    (int)MODELS.COMMON.StatusCode.InternalError,
                    ex.Message));
            }
        }

        [HttpPost, Route("get-du-an-by-nhan-su-chinh-ly-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListDuAnByNhanSuChinhLyId_Combobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListDuAnByNhanSuChinhLyId_Combobox(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    var pvDa = DuAnTrongPhamVi();   // 10/12/2026 phạm vi dự án: người chỉ quản lý theo phân công chỉ thấy dự án được giao
                    if (pvDa != null && result.Data != null) result.Data = result.Data.Where(x => x.Value != null && pvDa.Contains(x.Value)).ToList();
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListDuAnByNhanSuChinhLyId_Combobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("get-noi-lam-viec-by-du-an-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListNoiLamViecByDuAnId_Combobox(GetByIdRequest request)
        {
            try
            {
                // 10/12/2026: chưa chọn dự án (mở màn) → danh sách rỗng, không ghi lỗi «Mã không được rỗng» (PROD 45 lần/7 ngày: ceo, thaoltt88)
                if (request?.Id == null || request.Id == Guid.Empty) return Ok(new ApiOkResponse(new List<object>()));
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListNoiLamViecByDuAnId_Combobox(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListNoiLamViecByDuAnId_Combobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
