using BE.Helper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.HETHONG.CAIDATBAOMAT.Requests;
using REPONSITORY.HETHONG.CAIDATBAOMAT;

namespace BE.Controllers.HETHONG;
[Route("api/[controller]")]
[ApiController]
public class CaiDatBaoMatController : BaseController<CaiDatBaoMatController>
{
    private readonly ICAIDATBAOMATService _service;

    public CaiDatBaoMatController(ICAIDATBAOMATService service)
    {
        _service = service;
    }

    [HttpPost, Route("get-session-time")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetSessionTime()
    {
        try
        {
            var result = _service.GetCaiDatBaoMat();
            if (result.Error)
            {
                return Ok(new ApiOkResponse(900));
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data.TimeOutSession));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSessionTime"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-by-post")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetByPost()
    {
        try
        {
            var result = _service.GetCaiDatBaoMat();
            if(result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch(Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetByPost"), ex);
            return Ok(new ApiResponse(false, (int) MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("update")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult Update(PostCaiDatBaoMatRequest request)
    {
        try
        {
            if(!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.Update(request);
            if(result.Error)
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
        catch(Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update"), ex);
            return Ok(new ApiResponse(false, (int) MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    #region BLOCK IP
    [HttpPost, Route("get-list-blockip")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListBlockIP(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListBlockIP(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListBlockIP"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("update-blockip")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult UpdateBlockIP(List<string> request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.PostBlockIP(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog 
                LogInfo(HttpContext.User.Identity.Name + " / PostBlockIP", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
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
    #endregion
}
