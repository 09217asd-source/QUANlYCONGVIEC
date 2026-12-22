using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;

using REPONSITORY.DUAN.THONGKEKETQUACONGVIEC;
using REPONSITORY.HETHONG;

namespace BE.Controllers.DUAN;

[Route("api/[controller]")]
[ApiController]
public class ThongKeKetQuaCongViecController : BaseController<ThongKeKetQuaCongViecController>
{
	private readonly ITHONGKEKETQUACONGVIECService _service;
    private INotificationHub _notificationHub;

    public ThongKeKetQuaCongViecController(ITHONGKEKETQUACONGVIECService service, INotificationHub notificationHub)
	{
		_service = service;
        _notificationHub = notificationHub;
    }


    #region ThongKeKetQuaCongViec
    [HttpPost, Route("get-ket-qua")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ThongKeKetQuaCongViec(GetByYearRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.ThongKeKetQuaCongViec(request);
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
    [HttpPost, Route("get-ket-qua-phong")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ThongKeKetQuaCongViecP(GetByYearRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.ThongKeKetQuaCongViecP(request);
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
    #endregion

    #region ThongKeKetQuaCongViecTuan
    [HttpPost, Route("get-ket-qua-tuan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ThongKeKetQuaCongViecTuan(GetByThangYearRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.ThongKeKetQuaCongViecTuan(request);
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

    [HttpPost, Route("get-ket-qua-tuan-phong")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ThongKeKetQuaCongViecTuanP(GetByThangYearRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.ThongKeKetQuaCongViecTuanP(request);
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
    #endregion
}
