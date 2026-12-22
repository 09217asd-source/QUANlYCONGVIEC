using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.VITRIVIECLAM.Requests;
using REPONSITORY.QUANLYNHANSU.VITRIVIECLAM;

namespace BE.Controllers.QUANLYNHANSU
{
    [Route("api/[controller]")]
    [ApiController]
    public partial class ViTriViecLamController : BaseController<ViTriViecLamController>
    {
        IVITRIVIECLAMService _service;

        public ViTriViecLamController(IVITRIVIECLAMService service)
        {
            _service = service;
        }

        private IActionResult Execute<T>(Func<BaseResponse<T>> action, string tenChucNang)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = action();
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi " + tenChucNang), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-tree")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetTree()
        {
            return Execute(() => _service.GetTree(), "GetTree");
        }

        [HttpPost, Route("get-nhan-su")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetNhanSu(GetViTriViecLamRequest request)
        {
            return Execute(() => _service.GetNhanSu(request), "GetNhanSu");
        }

        [HttpPost, Route("get-hop-dong")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetHopDong(GetViTriViecLamRequest request)
        {
            return Execute(() => _service.GetHopDong(request), "GetHopDong");
        }

        [HttpPost, Route("get-du-an")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetDuAn(GetViTriViecLamRequest request)
        {
            return Execute(() => _service.GetDuAn(request), "GetDuAn");
        }

        [HttpPost, Route("phan-cong")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult PhanCong(PostPhanCongViTriViecLamRequest request)
        {
            return Execute(() => _service.PhanCong(request), "PhanCong");
        }
    }
}
