using BE.Helper;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DANHMUC.DANHMUCNHANH;
using MODELS.COMMON;
using MODELS.DANHMUC.CALAMVIEC.Dtos;
using MODELS.DANHMUC.CALAMVIEC.Request;
using REPONSITORY.DANHMUC.CALAMVIEC;

namespace BE.Controllers.DANHMUC
{
    [Route("api/[controller]")]
    [ApiController]
    public class CaLamViecController : BaseController<CaLamViecController>
    {
        ICALAMVIECService _service;

        public CaLamViecController(ICALAMVIECService service)
        {
            _service = service;
        }


        [HttpPost, Route("get-all-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForCombobox(GetAllCaLamViecRequest request)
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
    
        // ===== Danh mục gọn (30/11/2026) =====
        [HttpPost, Route("danh-sach")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DanhSach()
        {
            try
            {
                var result = _service.DanhSach();
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DanhSach"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("them")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult Them(DMCaLamViecRow request)
        {
            try
            {
                var result = _service.Luu(request);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Them"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("sua")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult Sua(DMCaLamViecRow request)
        {
            try
            {
                var result = _service.Luu(request);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Sua"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("xoa")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult Xoa(DeleteRequest request)
        {
            try
            {
                var result = _service.Xoa(request);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Xoa"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
