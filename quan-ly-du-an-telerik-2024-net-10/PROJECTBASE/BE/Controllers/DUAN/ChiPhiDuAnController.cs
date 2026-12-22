using BE.Helper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.ChiPhiDuAn.Dtos;
using MODELS.DUAN.ChiPhiDuAn.Requests;
using MODELS.DUAN.QUANLYDUAN.Requests;
using REPONSITORY.DUAN.ChiPhiDuAn;
using System.Data;

namespace BE.Controllers.DUAN
{
    [Route("api/[controller]")]
    [ApiController]
    public partial class ChiPhiDuAnController : BaseController<ChiPhiDuAnController>
    {
        IChiPhiDuAnService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public ChiPhiDuAnController(IChiPhiDuAnService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(GetListChiPhiDuAnRequest request)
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

        [HttpPost, Route("get-du-an-by-id")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetByPost(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDuAnById(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDuAnById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-du-an-by-id-new")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetDuAnByIdNew(GetDuAnByIdNewRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDuAnByIdNew(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDuAnByIdNew"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-combo-box-du-an-da-duyet")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetComboBoxDuAnCoKeHoachDaDuyet(GetAllRequest request)
        {
            try
            {
                var result = _service.GetComboBoxDuAnCoKeHoachDaDuyet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(KeHoachChiPhiController.LocTheoPhanCap(HttpContext, result.Data)));   // 12/12/2026 — phân cấp chi phí
                }
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxDuAnCoKeHoachDaDuyet"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export-new")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ExportNew(GetDuAnByIdNewRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDataExport(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                var data = result.Data;

                string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\DuAn\ChiPhiDuAnNew.docx");

                Aspose.Words.Document doc;
                using (var templateStream = new FileStream(templateFullPath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                {
                    doc = new Aspose.Words.Document(templateStream);
                }

                // Xóa sạch Header, Footer và hình mờ nền (Watermark marker) có sẵn trong template
                foreach (Aspose.Words.Section sec in doc.Sections)
                {
                    sec.HeadersFooters.Clear();
                }

                Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                #region MAP THÔNG TIN
                ///DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                string[] fieldNames = data.GetType().GetProperties().Select(p => p.Name).ToArray();
                List<string> values = new List<string>();
                foreach (var fieldName in fieldNames)
                {
                    ///LẤY GIÁ TRỊ TƯƠNG ỨNG VỚI THUỘC TÍNH
                    var value = data.GetType().GetProperty(fieldName)?.GetValue(data)?.ToString() ?? string.Empty;
                    values.Add(value);
                }
                string[] fieldValues = values.ToArray();

                DataTable tableChiTiet = ConvertListModelToDataTable<ModelChiPhiDuAnExportBangChiTiet>
                (
                    tableName: "ChiTiet", ///Đặt theo tên field trong file
                    listItem: data.BangChiTiet ?? new List<ModelChiPhiDuAnExportBangChiTiet>()
                );

                DataTable tablePhatSinh = ConvertListModelToDataTable<ModelChiPhiDuAnExportKhoanPhatSinh>
                (
                    tableName: "PhatSinh", ///Đặt theo tên field trong file
                    listItem: data.KhoanPhatSinhs ?? new List<ModelChiPhiDuAnExportKhoanPhatSinh>()
                );

                DataSet ds = new DataSet();
                ds.Tables.Add(tableChiTiet);
                ds.Tables.Add(tablePhatSinh);

                doc.MailMerge.CleanupOptions =
                    Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions |
                    Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedFields |
                    Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                doc.MailMerge.ExecuteWithRegions(ds);
                doc.MailMerge.Execute(fieldNames, fieldValues);
                #endregion

                string base64 = "";

                using (MemoryStream ms = new MemoryStream())
                {
                    doc.Save(ms, Aspose.Words.SaveFormat.Docx);
                    base64 = Convert.ToBase64String(ms.ToArray());
                }

                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = base64,
                    Message = "Xuất dữ liệu thành công"
                }));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDataExport"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("cap-nhat-chi-phi")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult CapNhatChiPhi(PostChiPhiDuAnRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.CapNhatChiPhi(request);

                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / CapNhatChiPhi", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CapNhatChiPhi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #region TỰ CHI DỰ ÁN
        [HttpPost, Route("tu-chi/get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListTuChi(GetListTuChiRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListTuChi(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListTuChi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tu-chi/get-by-post")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetTuChiByPost(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetTuChiByPost(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTuChiByPost"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tu-chi/insert")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult InsertTuChi(PostTuChiRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.InsertTuChi(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo(HttpContext.User.Identity.Name + " / InsertTuChi", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi InsertTuChi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tu-chi/update")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult UpdateTuChi(PostTuChiRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.UpdateTuChi(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo(HttpContext.User.Identity.Name + " / UpdateTuChi", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateTuChi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tu-chi/delete-list")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult DeleteListTuChi(DeleteListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteListTuChi(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo(HttpContext.User.Identity.Name + " / DeleteListTuChi", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteListTuChi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion
    }
}
