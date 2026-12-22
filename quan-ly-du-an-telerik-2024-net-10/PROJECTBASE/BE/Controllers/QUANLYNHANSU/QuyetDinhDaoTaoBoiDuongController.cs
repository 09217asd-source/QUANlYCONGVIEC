using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests;
using REPONSITORY.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG;
using System;

namespace BE.Controllers.QUANLYNHANSU
{
    [Route("api/[controller]")]
    [ApiController]
    public class QuyetDinhDaoTaoBoiDuongController : BaseController<QuyetDinhDaoTaoBoiDuongController>
    {
        private readonly IQUYETDINHDAOTAOBOIDUONGService _service;

        public QuyetDinhDaoTaoBoiDuongController(IQUYETDINHDAOTAOBOIDUONGService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(GetListQuyetDinhDaoTaoBoiDuongRequest request)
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
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GetList", ex);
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
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GetById", ex);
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
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GetByPost", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("insert")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult Insert(POSTQuyetDinhDaoTaoBoiDuongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Insert(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo($"{HttpContext.User?.Identity?.Name} / Insert", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi Insert", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult Update(POSTQuyetDinhDaoTaoBoiDuongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Update(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo($"{HttpContext.User?.Identity?.Name} / Update", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi Update", ex);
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
                LogInfo($"{HttpContext.User?.Identity?.Name} / DeleteList", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi DeleteList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-lopdaotao")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListLopDaoTao(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListLopDaoTao(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GetListLopDaoTao", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-nhansu")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListNhanSu(GetListNhanSuForDaoTaoRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListNhanSuForDaoTao(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GetListNhanSu", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
