using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;

using REPONSITORY.DUAN.THONGKEKETQUACONGVIECDUAN;
using REPONSITORY.HETHONG;

namespace BE.Controllers.DUAN;

[Route("api/[controller]")]
[ApiController]
public class ThongKeKetQuaCongViecDuanController : BaseController<ThongKeKetQuaCongViecDuanController>
{
	private readonly ITHONGKEKETQUACONGVIECDUANService _service;
    private INotificationHub _notificationHub;

    public ThongKeKetQuaCongViecDuanController(ITHONGKEKETQUACONGVIECDUANService service, INotificationHub notificationHub)
	{
		_service = service;
        _notificationHub = notificationHub;
    }


    #region ThongKeKetQuaCongViecDuan
    [HttpPost, Route("get-ket-qua-duan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ThongKeKetQuaCongViecDuan(GetByYearRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.ThongKeKetQuaCongViecDuan(request);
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
