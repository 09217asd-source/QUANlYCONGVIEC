using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DANHMUC.QUANLYTAMUNG.Requests;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests;
using REPONSITORY.DANHMUC.QUANLYTHANHTOANTAMUNG;
using REPONSITORY.HETHONG;

namespace BE.Controllers.DANHMUC;

[Route("api/[controller]")]
[ApiController]
[BE.Helper.BaoBienDongTaiChinh]
public partial class QuanLyThanhToanTamUngController : BaseController<QuanLyThanhToanTamUngController>
{
    private readonly IQUANLYTHANHTOANTAMUNGService _service;
    private INotificationHub _notificationHub;
    private readonly IWebHostEnvironment _webHostEnvironment;
    public QuanLyThanhToanTamUngController(IQUANLYTHANHTOANTAMUNGService service, INotificationHub notificationHub, IWebHostEnvironment webHostEnvironment)
    {
        _service = service;
        _notificationHub = notificationHub;
        _webHostEnvironment = webHostEnvironment;
    }

    [HttpPost, Route("get-list")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetList(GetListQuanLyThanhToanTamUngRequest request)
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

    [HttpPost, Route("insert")] [BE.Helper.TcBaoNgay]   // 14/12 Đ3: báo người kế tiếp ngay
    [AttributePermission(Action = ActionType.THEMMOI)]
    public IActionResult Insert(PostQuanLyThanhToanTamUngRequest request)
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

    [HttpPost, Route("update")] [BE.Helper.TcBaoNgay]   // 14/12 Đ3: báo người kế tiếp ngay
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult Update(PostQuanLyThanhToanTamUngRequest request)
    {
        try
        {
            KhoaPhieuTaiChinh.KiemTraPhieu(HttpContext, "tttu", new Guid?[] { request.Id }); // 10/12/2026: khoá phiếu theo quy tắc chủ dự án (Helper/KhoaPhieuTaiChinh)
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
            KhoaPhieuTaiChinh.KiemTraPhieu(HttpContext, "tttu", request.Ids?.Select(x => (Guid?)x)); // 10/12/2026: khoá phiếu theo quy tắc chủ dự án (Helper/KhoaPhieuTaiChinh)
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

    [HttpPost, Route("check-is-tra-ve")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult CheckIsTraVe(POSTQuanLyThanhToanTamUng_KiemTraTraVeRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.CheckIsTraVe(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / CheckIsTraVe", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CheckIsTraVe"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-list-tam-ung-chua-duoc-su-dung")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListTamUngChuaDuocSuDung(GetListQuanLyTamUngRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListTamUngChuaDuocSuDung(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / GetListTamUngChuaDuocSuDung", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListTamUngChuaDuocSuDung"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("xet-duyet")] [BE.Helper.TcBaoNgay]   // 14/12 Đ3: báo người kế tiếp ngay
    [AttributePermission(Action = ActionType.DUYET)]
    public IActionResult Duyet(PostQuanLyThanhToanTamUngRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.XetDuyet(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / XetDuyet", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi XetDuyet"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("gui-cho-nguoi-tiep-theo")] [BE.Helper.TcBaoNgay]   // 14/12 Đ3: báo người kế tiếp ngay
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult GuiChoNguoiTiepTheo(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GuiChoNguoiTiepTheo(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / GuiChoNguoiTiepTheo", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GuiChoNguoiTiepTheo"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-all-combobox-for-quan-ly-chi")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboboxForQuanLyChi(POSTGetAllThanhToanTamUngForComboboxRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllComboboxForQuanLyChi(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllComboboxForQuanLyChi"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
}
