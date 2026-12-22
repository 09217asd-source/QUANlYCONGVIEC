using BE.Helper;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using REPONSITORY.DUAN.GHINHANCHIPHITHUCTEDUAN;

namespace BE.Controllers.DUAN
{
    [Route("api/[controller]")]
    [ApiController]
    public class GhiNhanChiPhiThucTeDuAnController : BaseController<GhiNhanChiPhiThucTeDuAnController>
    {
        private readonly IGhiNhanChiPhiThucTeDuAnService _service;

        public GhiNhanChiPhiThucTeDuAnController(IGhiNhanChiPhiThucTeDuAnService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(GetListGhiNhanChiPhiThucTeDuAnRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GhiNhanChiPhiThucTeDuAn GetList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("ghi-nhan-chi-phi-thuc-te-du-an-chi-tiet-get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GhiNhanChiPhiThucTeDuAn_ChiTiet_GetList(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GhiNhanChiPhiThucTeDuAn_ChiTiet_GetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GhiNhanChiPhiThucTeDuAn GhiNhanChiPhiThucTeDuAn_ChiTiet_GetList", ex);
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
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GhiNhanChiPhiThucTeDuAn GetById", ex);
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
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetByPost(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GhiNhanChiPhiThucTeDuAn GetByPost", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("insertorupdate")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult InsertOrUpdate(PostGhiNhanChiPhiThucTeDuAnRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.InsertOrUpdate(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo($"{HttpContext.User?.Identity?.Name} / GhiNhanChiPhiThucTeDuAn InsertOrUpdate", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GhiNhanChiPhiThucTeDuAn InsertOrUpdate", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-dong-ke-hoach-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDongKeHoachById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDongKeHoachById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GhiNhanChiPhiThucTeDuAn GetDongKeHoachById", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("get-dong-ke-hoach-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDongKeHoachForCombobox(GetDongKeHoachRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDongKeHoachForCombobox(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForCombobox"), ex);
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
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo($"{HttpContext.User?.Identity?.Name} / GhiNhanChiPhiThucTeDuAn DeleteList", new Exception($"Count: {request.Ids?.Count}"));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GhiNhanChiPhiThucTeDuAn DeleteList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("delete-list-chi-tiet")]
        [AttributePermission(Action = ActionType.XOA)]   // 10/12/2026: trước là NONE — mọi tài khoản XOÁ CỨNG được khoản chi thực tế (FE không gọi)
        public IActionResult DeleteListChiTiet(DeleteListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteListChiTiet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo($"{HttpContext.User?.Identity?.Name} / GhiNhanChiPhiThucTeDuAn DeleteListChiTiet", new Exception($"Count: {request.Ids?.Count}"));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GhiNhanChiPhiThucTeDuAn DeleteListChiTiet", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
