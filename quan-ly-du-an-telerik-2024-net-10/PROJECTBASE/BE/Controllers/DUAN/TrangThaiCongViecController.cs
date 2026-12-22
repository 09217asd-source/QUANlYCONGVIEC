using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.TRANGTHAICONGVIEC.Request;
using REPONSITORY.DUAN.TRANGTHAICONGVIEC;
using REPONSITORY.HETHONG;

namespace BE.Controllers.DUAN
{
    [ApiController]
    [Route("api/[controller]")]
    public class TrangThaiCongViecController : BaseController<TrangThaiCongViecController>
    {
        private ITRANGTHAICONGVIECService _service;
        private INotificationHub _notificationHub;
        public TrangThaiCongViecController(ITRANGTHAICONGVIECService service, INotificationHub notificationHub)
        {
            _service = service;
            _notificationHub = notificationHub;
        }

        [HttpPost, Route("get-list-cong-viec")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListCongViec(PostTrangThaiCongViecGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.GetListCongViec(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception e)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get list công việc"), e);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
            }
        }

        [HttpPost, Route("get-list-trang-thai")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListTrangThai(PostTrangThaiCongViecGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.GetListTrangThaiCongViec(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception e)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get list công việc"), e);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
            }
        }

        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult Update(PostTrangThaiCongViecRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.UpdateTrangThaiCongViec(request);


                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    _notificationHub.SendMessage(new MODELNotification
                    {
                        NguoiNhan = result.Data.NguoiAssignTo,
                        NguoiGui = HttpContext.User.Identity.Name,
                        Message = "Bạn được assign một task mới"
                    });
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi update "), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update-congviec")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult UpdateCongViecByTrangThai(PostCongViecByTrangThaiRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.UpdateCongViecByTrangThai(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi update "), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("check-role")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CheckRole(GetListPagingRequest temp)
        {
            try
            {
                var result = _service.CheckRoleUser();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi kiểm tra quyền"), ex);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get by id"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }

        }
    }
}
