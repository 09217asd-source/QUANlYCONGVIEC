using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.THONGKE.BAOCAONHANSUCONGVIEC.Dtos;
using MODELS.THONGKE.BAOCAONHANSUCONGVIEC.Requests;
using REPONSITORY.THONGKE.BAOCAONHANSUCONGVIEC;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class BaoCaoNhanSuCongViecController : BaseController<BaoCaoNhanSuCongViecController>
    {
        IBaoCaoNhanSuCongViecService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;
        public BaoCaoNhanSuCongViecController(IBaoCaoNhanSuCongViecService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ExportData(GetBaoCaoNhanSuCongViecRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.ThongKeSoGioCongNhanVienSoVoiCongTy(request);

                if (result.Error)
                    throw new Exception(result.Message);

                var datas = result.Data as List<ModelBaoCaoNhanSuCongViec>;

                string exportPath = @"Files/Temp/ThongKe/";
                string exportFileName = string.Format("BaoCaoNhanViecCongViec_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\Files\Temp\ThongKe");
                if (!Directory.Exists(exportPathMap))
                {
                    Directory.CreateDirectory(exportPathMap);
                }

                string exportFullPath = Path.Combine(exportPathMap, exportFileName);
                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\QuanLiCongViec\BaoCaoNhanVienCongViec.xlsx");
                System.IO.File.Copy(templateFullPath, exportFullPath, true);
                Aspose.Cells.WorkbookDesigner designer = new Aspose.Cells.WorkbookDesigner();
                designer.Workbook = new Aspose.Cells.Workbook(exportFullPath);
                Aspose.Cells.Worksheet worksheet = designer.Workbook.Worksheets[0];
                designer.SetDataSource("Individual", datas);

                if (datas == null || datas.Count == 0)
                {
                    worksheet.Cells.DeleteRow(8); // Xóa dòng marker nếu không có dữ liệu (row 9, 0-based index là 8)
                }

                // Process the markers
                designer.Process(true);

                #region MERGE Ô STT VÀ HỌ TÊN
                if (datas != null && datas.Count > 0)
                {
                    int startRow = 8; // Dòng 9 trong Excel (0-based)
                    int i = 0;

                    // Tạo style màu đỏ cho chênh lệch > 0
                    Aspose.Cells.Style redStyle = designer.Workbook.CreateStyle();
                    redStyle.Font.Color = System.Drawing.Color.Red;
                    redStyle.Font.IsBold = true;
                    Aspose.Cells.StyleFlag flagColor = new Aspose.Cells.StyleFlag() { FontColor = true, FontBold = true };

                    while (i < datas.Count)
                    {
                        int j = i + 1;
                        while (j < datas.Count && datas[j].NhanSu == datas[i].NhanSu)
                        {
                            j++;
                        }

                        int mergeRowCount = j - i;
                        if (mergeRowCount > 1)
                        {
                            worksheet.Cells.Merge(startRow + i, 0, mergeRowCount, 1); // Cột A: STT
                            worksheet.Cells.Merge(startRow + i, 1, mergeRowCount, 1); // Cột B: Họ và tên
                        }

                        i = j;
                    }

                    // Xử lý cột chênh lệch (Cột I - index 8)
                    for (int k = 0; k < datas.Count; k++)
                    {
                        var cell = worksheet.Cells[startRow + k, 8];
                        double chenhLech = datas[k].ChenhLech ?? 0;
                        if (chenhLech > 0)
                        {
                            cell.SetStyle(redStyle, flagColor);
                        }
                        else if (chenhLech < 0)
                        {
                            cell.PutValue(Math.Abs(chenhLech));
                        }
                    }
                }
                #endregion

                #region XỬ LÝ HEADER TỪ NGÀY - ĐẾN NGÀY
                string tieudethongke = "THỐNG KÊ CÔNG VIỆC";
                if (request.TuNgay.HasValue)
                {
                    if (request.DenNgay.HasValue)
                    {
                        tieudethongke = "THỐNG KÊ CÔNG VIỆC TỪ NGÀY " + request.TuNgay.Value.ToString("dd/MM/yyyy") + " ĐẾN NGÀY " + request.DenNgay.Value.ToString("dd/MM/yyyy");
                    }
                    else
                    {
                        tieudethongke = "THỐNG KÊ CÔNG VIỆC TỪ NGÀY " + request.TuNgay.Value.ToString("dd/MM/yyyy");
                    }
                }
                else
                {
                    if (request.DenNgay.HasValue)
                    {
                        tieudethongke = "THỐNG KÊ CÔNG VIỆC" + " ĐẾN NGÀY " + request.DenNgay.Value.ToString("dd/MM/yyyy");
                    }
                    else
                    {
                        tieudethongke = "THỐNG KÊ CÔNG VIỆC";
                    }
                }
                worksheet.Replace("<<tieudethongke>>", tieudethongke);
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
    }
}
