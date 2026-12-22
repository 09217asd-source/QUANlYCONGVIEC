using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Requests;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests;
using REPONSITORY.QUANLYTAISAN;

namespace BE.Controllers.QUANLYTAISAN
{
    [Route("api/[controller]")]
    [ApiController]
    public class TaiSanDangQuanLyController : BaseController<TaiSanDangQuanLyController>
    {
        IThongTinTaiSanService _service;

        public TaiSanDangQuanLyController(IThongTinTaiSanService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(PostThongTinTaiSanGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListTaiSanDangQuanLy(request);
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
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("xac-nhan-tai-san")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult XacNhanTaiSan(POSTXacNhanThongTinTaiSanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.XacNhanTaiSan(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / XacNhanTaiSan", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi XacNhanTaiSan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("chuyen-giao-tai-san")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult ChuyenGiaoTaiSan(POSTChuyenGiaoTaiSanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ChuyenGiaoTaiSan(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ChuyenGiaoTaiSan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForCombobox()
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllTaiSanDangQuanLyForCombobox();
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

        // VỊ TRÍ TÀI SẢN (chỉ tài sản mình đang giữ)

        [HttpPost, Route("vi-tri")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ViTri()
        {
            try
            {
                var result = _service.ViTri(true);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ViTri"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("lich-su-vi-tri")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LichSuViTri(GetByIdRequest request)
        {
            try
            {
                var result = _service.LichSuViTri(request);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi LichSuViTri"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("luu-vi-tri")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LuuViTri(MODELS.QUANLYTAISAN.THONGTINTAISAN.Dtos.LuuViTriTaiSanRequest request)
        {
            try
            {
                var result = _service.LuuViTri(request, true);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi LuuViTri"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
