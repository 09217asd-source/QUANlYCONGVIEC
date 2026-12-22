using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.CAYHOSODUAN.Requests;
using REPONSITORY.DUAN.CAYHOSODUAN;

namespace BE.Controllers.DUAN
{
    [Route("api/[controller]")]
    [ApiController]
    public class CayHoSoDuAnController : BaseController<CayHoSoDuAnController>
    {
        private readonly ICAYHOSODUANService _service;

        public CayHoSoDuAnController(ICAYHOSODUANService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list-du-an")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListDuAn(GetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListDuAn(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListDuAn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-loai-ho-so-by-du-an-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListLoaiHoSoByDuAnId(POSTGetListLoaiHoSoByDuAnIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListLoaiHoSoByDuAnId(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListLoaiHoSoByDuAnId"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-tai-lieu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListTaiLieu(POSTGetListTaiLieuPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListTaiLieu(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListTaiLieu"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // Toàn bộ tệp của dự án: mọi tài khoản gọi được, dữ liệu lọc theo quyền xem từng chức năng
        [HttpPost, Route("get-tat-ca-tep")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetTatCaTep(POSTGetListTaiLieuPagingRequest request)
        {
            try
            {
                var quyen = new List<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen>();
                var claim = User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
                if (Guid.TryParse(claim, out var userId))
                {
                    var taiKhoanService = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>();
                    var phanQuyen = taiKhoanService.GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
                    if (!phanQuyen.Error && phanQuyen.Data != null) quyen = phanQuyen.Data;
                }
                bool Co(string ten, Func<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen, bool> dk) =>
                    quyen.Any(x => string.Equals(x.ControllerName, ten, StringComparison.OrdinalIgnoreCase) && dk(x));

                // Xoá tệp hồ sơ dùng chung quyền với chức năng Hồ sơ dự án (delete-list-tep-dinh-kem)
                var result = _service.GetTatCaTep(request, ten => Co(ten, x => x.IsXem), Co("hosoduancontroller", x => x.IsCapNhat));
                if (result.Error) throw new Exception(result.Message);
                if (!string.IsNullOrEmpty(result.Message))
                    LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Tệp dự án: " + result.Message), new Exception(result.Message));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi GetTatCaTep"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Không tải được danh sách tệp."));
            }
        }
    }
}
