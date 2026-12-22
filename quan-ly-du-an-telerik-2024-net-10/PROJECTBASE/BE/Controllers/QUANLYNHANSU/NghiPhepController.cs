using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.NGHIPHEP.Dtos;
using MODELS.QUANLYNHANSU.NGHIPHEP.Requests;
using REPONSITORY.QUANLYNHANSU.NGHIPHEP;

namespace BE.Controllers.QUANLYNHANSU
{
    [Route("api/[controller]")]
    [ApiController]
    public class NghiPhepController : BaseController<NghiPhepController>
    {
        INGHIPHEPService _service;
        IWebHostEnvironment _webHostEnvironment;

        public NghiPhepController(INGHIPHEPService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }
        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(POSTNghiPhepGetListPagingRequest request)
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
        public IActionResult Insert(POSTNghiPhepRequest request)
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
                    LogInfo(HttpContext.User.Identity.Name + " / Insert", new Exception(TomTat(result.Data)));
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
        public IActionResult Update(POSTNghiPhepRequest request)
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
                    LogInfo(HttpContext.User.Identity.Name + " / Update", new Exception(TomTat(result.Data)));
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
                    LogInfo(HttpContext.User.Identity.Name + " / DeleteList", new Exception(TomTat(result.Data)));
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

        //[HttpPost, Route("get-thoi-gian-nghi-con-lai")]
        //[AttributePermission(Action = ActionType.XEM)]
        //public IActionResult GetThoiGianNghiConLai(POSTGetThoiGianNghiConLaiRequest request)
        //{
        //    try
        //    {
        //        if (!ModelState.IsValid)
        //        {
        //            throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
        //        }
        //        var result = _service.GetThoiGianNghiConLai(request);
        //        if (result.Error)
        //        {
        //            throw new Exception(result.Message);
        //        }
        //        else
        //        {
        //            //SysLog 
        //            LogInfo(HttpContext.User.Identity.Name + " / GetThoiGianNghiConLai", new Exception(TomTat(result.Data)));
        //            return Ok(new ApiOkResponse(result.Data));
        //        }
        //    }
        //    catch (Exception ex)
        //    {
        //        //SysLog             
        //        LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetThoiGianNghiConLai"), ex);
        //        return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        //    }
        //}

        [HttpPost, Route("gui-duyet")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult GuiDuyet(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GuiDuyet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / GuiDuyet", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GuiDuyet"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update-trang-thai-duyet-for-list")]
        [AttributePermission(Action = ActionType.DUYET)]
        public IActionResult UpdateTrangThaiDuyetForList(PostNghiPhepUpdateTrangThaiDuyetForListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.UpdateTrangThaiDuyetForList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / UpdateTrangThaiDuyetForList", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateTrangThaiDuyetForList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update-trang-thai-duyet-for-all")]
        [AttributePermission(Action = ActionType.DUYET)]
        public IActionResult UpdateTrangThaiDuyetForAll(PostNghiPhepUpdateTrangThaiDuyetForAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.UpdateTrangThaiDuyetForAll(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / UpdateTrangThaiDuyetForAll", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateTrangThaiDuyetForAll"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export-word")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ExportWord(GetByIdRequest request)
        {
            try
            {
                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\NhanSu\NghiPhep\TemplateDonXinNghiPhep.docx");
                string exportPath = @"File/Temp/NhanSu/NghiPhep/";
                string exportPathMap = Path.Combine(_webHostEnvironment.ContentRootPath, @"wwwroot\File\Temp\NhanSu\NghiPhep");
                string exportFileName = String.Format("DonXinNghiPhep_{0}.docx", DateTime.Now.ToString("yyyyMMddHHmmssffff"));

                if (!Directory.Exists(exportPathMap))
                {
                    Directory.CreateDirectory(exportPathMap);
                }

                string exportFullPatth = Path.Combine(exportPathMap, exportFileName);

                System.IO.File.Copy(templateFullPath, exportFullPatth, true);
                Aspose.Words.Document doc = new Aspose.Words.Document(templateFullPath);
                var result = _service.ExportWord(request); ;

                if (result.Error)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                #region Xuất word
                var data = result.Data as MODELNghiPhepExportWord;

                string[] fieldNames = new string[]
                {
                    "HoTen", "NgaySinh", "ChucVu", "PhongBan", "SoDienThoai", "ThoiGian", "LyDo",
                    "Ngay", "Thang", "Nam", "NguoiQuanLy"
                };

                object[] fieldValues =
                {
                    data.HoTen,
                    data.NgaySinh.ToString("dd/MM/yyyy"),
                    data.ChucVu,
                    data.PhongBan,
                    data.SoDienThoai,
                    data.ThoiGian,
                    data.LyDo,
                    DateTime.Now.ToString("dd"),
                    DateTime.Now.ToString("MM"),
                    DateTime.Now.ToString("yyyy"),
                    data.QuanLy_HoTen
                };

                Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;
                doc.MailMerge.Execute(fieldNames, fieldValues);
                #endregion

                doc.Save(exportFullPatth, Aspose.Words.SaveFormat.Docx);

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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi xuất word"), ex);
                return Ok(new ApiOkResponse(new
                {
                    Status = false,

                    Message = ex.Message
                }));
            }
        }
    }
}
