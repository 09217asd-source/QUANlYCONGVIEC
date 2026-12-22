using Aspose.Cells;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.HOSODUAN.Requests;
using REPONSITORY.DUAN.HOSODUAN;
namespace BE.Controllers.DUAN;

[Route("api/[controller]")]
[ApiController]
public partial class HoSoDuAnController : BaseController<HoSoDuAnController>
{
    private readonly IHOSODUANService _service;
    private readonly IWebHostEnvironment _webHostEnvironment;

    public HoSoDuAnController(IHOSODUANService service, IWebHostEnvironment webHostEnvironment)
    {
        _service = service;
        _webHostEnvironment = webHostEnvironment;
    }

    [HttpPost, Route("get-list")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetList(PostHoSoDuAnGetListRequest request)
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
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
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetById(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetById"), ex);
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

    [HttpPost, Route("insert")]
    [AttributePermission(Action = ActionType.THEMMOI)]
    public IActionResult Insert(PostHoSoDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.Insert(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Insert", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("update")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult Update(PostHoSoDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.Update(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Update", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("delete")]
    [AttributePermission(Action = ActionType.XOA)]
    public IActionResult Delete(DeleteRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.Delete(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Delete", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Delete"), ex);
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

    #region TỆP ĐÍNH KÈM
    [HttpPost, Route("get-list-tep-dinh-kem")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListTepDinhKem(PostHoSoDuAn_TepDinhKemGetListRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListTepDinhKem(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList Hồ sơ dự án - tệp đính kèm"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("insert-tep-dinh-kem")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult InsertTepDinhKem(PostHoSoDuAn_TepDinhKemRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.InsertTepDinhKem(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / InsertTepDinhKem", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert Hồ sơ dự án - tệp đính kèm"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("update-tep-dinh-kem")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult UpdateTepDinhKem(PostHoSoDuAn_TepDinhKemRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.UpdateTepDinhKem(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / UpdateTepDinhKem", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update Hồ sơ dự án - tệp đính kèm"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("delete-list-tep-dinh-kem")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult DeleteListTepDinhKem(DeleteListRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.DeleteListTepDinhKem(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / DeleteListTepDinhKem", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Xoá Hồ sơ dự án - tệp đính kèm"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("export-tep-dinh-kem")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ExportExcel(PostHoSoDuAn_TepDinhKemGetListRequest request)
    {
        try
        {
            var result = _service.GetListExportTepDinhKem(request);
            if (result.Error)
            {
                return BadRequest(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotFound, result.Message));
            }
            else
            {
                #region Xuất excel

                var model = result.Data;
                var datas = model.TepDinhKem;
                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\DuAn\HoSoDuAnDinhKem.xlsx");
                var folderId = Guid.NewGuid().ToString();
                string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\Files\Temp\DuAn\HoSoDuAn");
                string exportSourcePath = Path.Combine(exportPathMap, folderId);
                string exportFileName = String.Format("HoSoDuAnDinhKem_{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));


                if (!Directory.Exists(exportSourcePath))
                {
                    Directory.CreateDirectory(exportSourcePath);
                }


                string exportFullPath = Path.Combine(exportSourcePath, exportFileName);

                System.IO.File.Copy(templateFullPath, exportFullPath, true);

                WorkbookDesigner designer = new()
                {
                    Workbook = new Workbook(exportFullPath)
                };
                Worksheet worksheet = designer.Workbook.Worksheets[0];

                //Get the cells collection.
                Cells cells = worksheet.Cells;

                int stt = 1;
                foreach (var item in datas)
                {
                    item.STT = stt;
                    stt++;
                }

                if (datas.Count == 0)
                {
                    var range = cells.CreateRange("A5:C5");
                    range.Merge();
                    BE.Helper.FormatAsposeCell.FormatTextAlignCenterRange(ref range);
                    range.Value = "Không có dữ liệu";
                }
                else
                {
                    worksheet.Replace("<<DuAn>>", model.DuAn);
                    // Specify the DataSource
                    designer.SetDataSource("Individual", datas);
                    // Process the markers
                    designer.Process(false);
                }

                designer.Workbook.CalculateFormula();
                designer.Workbook.Save(exportFullPath);

                // Copy file sang cùng một thư mục để nén
                foreach (var item in datas)
                {
                    if (!string.IsNullOrEmpty(item.Url))
                    {
                        string sourceFile = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\" + item.Url);
                        string destFile = Path.Combine(exportSourcePath, item.TenFile + item.TenMoRong);
                        System.IO.File.Copy(MODELS.COMMON.KhoTepDoc.DuongDoc(sourceFile, BE.Helper.KhoTep.KhoTepPhucVu.ThuMucDem) ?? sourceFile, destFile, true);   // 16/12/2026: tệp đã tối ưu → bản giải nén
                    }
                }
                string staticFolder = DateTime.Now.ToString("yyyy-MM-dd_HH-mm-ss");
                string savePath = Path.Combine(exportPathMap, staticFolder);
                string zipSavePath = Path.Combine(savePath, "HoSoDuAn-" + model.MaDuAn + ".zip");
                if (!Directory.Exists(savePath))
                {
                    Directory.CreateDirectory(savePath);
                }
                System.IO.Compression.ZipFile.CreateFromDirectory(exportSourcePath, zipSavePath);
                System.GC.Collect();
                Directory.Delete(exportSourcePath, true);

                #endregion
                //SysLog
                string exportPath = Path.Combine("Files/Temp/DuAn/HoSoDuAn", staticFolder, "HoSoDuAn-" + model.MaDuAn + ".zip");
                LogInfo(HttpContext.User.Identity.Name + " / Xuất danh sách tệp đính kèm hồ sơ dự án", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = exportPath,
                    Message = "Xuất dữ liệu thành công"
                }));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi xuất danh sách tệp đính kèm hồ sơ dự án"), ex);

            return Ok(new ApiOkResponse(new
            {
                Status = false,

                Message = ex.Message
            }));
        }
    }
    #endregion
}
