using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.QUANLYBANHANG.XUATNHAPTONKHO.Requests;
using REPONSITORY.QUANLYBANHANG.XUATNHAPTONKHO;

namespace BE.Controllers.QUANLYBANHANG
{
    [Route("api/[controller]")]
    [ApiController]
    public class XuatNhapTonKhoController : BaseController<XuatNhapTonKhoController>
    {
        IXUATNHAPTONKHOService _service;
        IWebHostEnvironment _webHostEnvironment;

        public XuatNhapTonKhoController(IXUATNHAPTONKHOService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("export")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult Export(POSTXuatNhapTonKhoRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    return BadRequest(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState)));
                }
                var result = _service.GetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }

                #region Xuất excel trên desktop
                var datas = result.Data;

                string exportPath = @"File/Temp/ThongKe/";
                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\QuanLyBanHang\BangXuatNhapTonKho.xlsx");
                string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\ThongKe");
                string exportFileName = string.Format("BangXuatNhapTonKho_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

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
                worksheet.Replace("<<TuNgay>>", request.TuNgay?.ToString("dd/MM/yyyy") ?? "");
                worksheet.Replace("<<DenNgay>>", request.DenNgay?.ToString("dd/MM/yyyy") ?? "");
                worksheet.Replace("<<LoiNhuanChu>>", NumberToText(datas.Sum(x => x.ThanhTienTon)) ?? "");

                // Process the markers
                designer.Process(false);
                designer.Workbook.CalculateFormula();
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
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Export"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        string NumberToText(double inputNumber, bool suffix = false)
        {
            string[] unitNumbers = { "không", "một", "hai", "ba", "bốn", "năm", "sáu", "bảy", "tám", "chín" };
            string[] placeValues = { "", "nghìn", "triệu", "tỷ" };

            bool isNegative = false;
            string result = "";

            if (inputNumber < 0)
            {
                isNegative = true;
                inputNumber = -inputNumber;
            }

            string sNumber = ((long)inputNumber).ToString();
            int positionDigit = sNumber.Length;
            int placeValue = 0;

            if (positionDigit == 0)
            {
                result = unitNumbers[0];
            }
            else
            {
                while (positionDigit > 0)
                {
                    int ones = -1, tens = -1, hundreds = -1;

                    ones = int.Parse(sNumber.Substring(positionDigit - 1, 1));
                    positionDigit--;

                    if (positionDigit > 0)
                    {
                        tens = int.Parse(sNumber.Substring(positionDigit - 1, 1));
                        positionDigit--;

                        if (positionDigit > 0)
                        {
                            hundreds = int.Parse(sNumber.Substring(positionDigit - 1, 1));
                            positionDigit--;
                        }
                    }

                    string group = "";

                    if ((ones > 0) || (tens > 0) || (hundreds > 0) || (placeValue == 3))
                        group = placeValues[placeValue] + " " + group;

                    placeValue++;
                    if (placeValue > 3) placeValue = 1;

                    // ones
                    if ((ones == 1) && (tens > 1))
                        group = "mốt " + group;
                    else if ((ones == 5) && (tens > 0))
                        group = "lăm " + group;
                    else if (ones > 0)
                        group = unitNumbers[ones] + " " + group;

                    // tens
                    if (tens < 0)
                    {
                        result = group + result;
                        break;
                    }
                    else
                    {
                        if ((tens == 0) && (ones > 0))
                            group = "lẻ " + group;
                        else if (tens == 1)
                            group = "mười " + group;
                        else if (tens > 1)
                            group = unitNumbers[tens] + " mươi " + group;
                    }

                    // hundreds
                    if (hundreds < 0)
                    {
                        result = group + result;
                        break;
                    }
                    else
                    {
                        if ((hundreds > 0) || (tens > 0) || (ones > 0))
                            group = unitNumbers[hundreds] + " trăm " + group;
                    }

                    result = " " + group + result;
                }
            }

            result = result.Trim();
            if (isNegative)
                result = "Âm " + result;

            if (suffix)
                result += " đồng chẵn";

            return System.Globalization.CultureInfo.CurrentCulture.TextInfo.ToTitleCase(result.Trim() + " Đồng");
        }
    }
}
