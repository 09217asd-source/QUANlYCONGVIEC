using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.NGHIEPVU.KetQuaChamCong.Requests;
using MODELS;
using REPONSITORY.NGHIEPVU.KetQuaChamCong;

namespace BE.Controllers.NGHIEPVU.NHOMQUANLYNHANSU.KETQUACHAMCONG
{
    [Route("api/[controller]")]
    [ApiController]
    public class KetQuaChamCongController : BaseController<KetQuaChamCongController>
    {
        IKetQuaChamCongService _service;

        public KetQuaChamCongController(IKetQuaChamCongService service)
        {
            _service = service;
        }

        /// <summary>
        /// Lấy danh sách dữ liệu
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("get-list-paging")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListPaging(GetListKetQuaChamCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListPaging(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPaging"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>
        /// Xem chi tiết dữ liệu
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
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
                    LogInfo(HttpContext.User.Identity.Name + " / GetById", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForCombobox(GetAllKetQuaChamCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForCombobox(request);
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
    }
}
