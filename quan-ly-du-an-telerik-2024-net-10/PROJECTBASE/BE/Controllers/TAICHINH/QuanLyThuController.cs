using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.TAICHINH.QUANLYTHU.Dtos;
using MODELS.TAICHINH.QUANLYTHU.Requests;
using REPONSITORY.TAICHINH.QUANLYTHU;

namespace BE.Controllers.DUAN;

[Route("api/[controller]")]
[ApiController]
[BE.Helper.BaoBienDongTaiChinh]
public partial class QuanLyThuController : BaseController<QuanLyThuController>
{
    private readonly IQUANLYTHUService _service;

    public QuanLyThuController(IQUANLYTHUService service)
    {
        _service = service;
    }

    [HttpPost, Route("get-list")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetList(PostQuanLyThuGetListPaging request)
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

    [HttpPost, Route("get-thong-ke-thu-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetThongKeThuDuAn(GetThongKeThuDuAnRequest request)
    {
        try
        {
            var result = _service.GetThongKeThuDuAn(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetThongKeThuDuAn"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("insert")]
    [AttributePermission(Action = ActionType.THEMMOI)]
    public IActionResult Insert(PostQuanLyThuRequest request)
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
    public IActionResult Update(PostQuanLyThuRequest request)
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
                LogInfo(HttpContext.User.Identity.Name + " / Delete", new Exception(TomTat(result.Data)));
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

    [HttpPost, Route("Duyet")]
    [AttributePermission(Action = ActionType.DUYET)]
    public IActionResult Duyet(DeleteListRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.Duyet(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Duyet", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Duyet"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("bo-duyet")]
    [AttributePermission(Action = ActionType.DUYET)]
    public IActionResult BoDuyet(DeleteListRequest request)
    {
        try
        {
            var result = _service.BoDuyet(request);
            if (result.Error) throw new Exception(result.Message);
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi BoDuyet"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("gui-duyet")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult GuiDuyet(DeleteListRequest request)
    {
        try
        {
            var result = _service.GuiDuyet(request);
            if (result.Error) throw new Exception(result.Message);
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GuiDuyet"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("tim-hop-dong")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TimHopDong(GetAllRequest request)
    {
        try
        {
            var result = _service.TimHopDong(request.TextSearch);
            if (result.Error) throw new Exception(result.Message);
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi TimHopDong"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("so-du-tai-khoan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult SoDuTaiKhoan(SoDuTaiKhoanRequest request)
    {
        try
        {
            var result = _service.SoDuTaiKhoan(request);
            if (result.Error) throw new Exception(result.Message);
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SoDuTaiKhoan"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("guithongtin")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GuiThongTin(QuanLyThuDuyetRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GuiThongTin(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Duyet", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Duyet"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    #region TỆP ĐÍNH KÈM
    [HttpPost, Route("get-list-chi-tiet")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListBieuMau(PostQuanLyThuChiTietGetListRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListChiTiet(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList Quản lý thu - chi tiết"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("insert-chi-tiet")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult InsertBieuMau(PostQuanLyThuChiTietRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.InsertChiTiet(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / InsertBieuMau", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert Quản lý thu - chi tiết"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("update-chi-tiet")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult UpdateBieuMau(PostQuanLyThuChiTietRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.UpdateChiTiet(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / UpdateBieuMau", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update Quản lý thu - chi tiết"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("delete-list-chi-tiet")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult DeleteListBieuMau(DeleteListRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.DeleteListChiTiet(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / DeleteListBieuMau", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Xoá Quản lý thu - chi tiết"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion
}
