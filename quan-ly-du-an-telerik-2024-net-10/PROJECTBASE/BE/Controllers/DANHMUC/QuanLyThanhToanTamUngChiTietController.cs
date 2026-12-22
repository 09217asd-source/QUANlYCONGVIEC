using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests;
using REPONSITORY.DANHMUC.QUANLYTHANHTOANTAMUNG.CHITIET;

namespace BE.Controllers.DANHMUC
{
    [Route("api/[controller]")]
    [ApiController]
    public class QuanLyThanhToanTamUngChiTietController : BaseController<QuanLyThanhToanTamUngChiTietController>
    {
        private readonly IQUANLYTHANHTOANTAMUNG_CHITIETService _service;

        public QuanLyThanhToanTamUngChiTietController(IQUANLYTHANHTOANTAMUNG_CHITIETService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list-paging")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlythanhtoantamung")]   // 10/12/2026: trước NONE — dùng chung quyền phiếu cha (mọi tài khoản đang có Xem/Thêm/Cập nhật nên không ai mất quyền; bị thu hẹp quyền riêng thì chặn được)
        public IActionResult GetList(PostThanhToanTamUngChiTietGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetList(request);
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

        [HttpPost, Route("insert")]
        [AttributePermission(Action = ActionType.THEMMOI, HoacAction = ActionType.CAPNHAT, Controller = "quanlythanhtoantamung")]   // 10/12/2026: trước NONE — dùng chung quyền phiếu cha (mọi tài khoản đang có Xem/Thêm/Cập nhật nên không ai mất quyền; bị thu hẹp quyền riêng thì chặn được)
        public IActionResult Insert(PostThanhToanTamUngChiTietRequest request)
        {
            try
            {
                KhoaPhieuTaiChinh.KiemTraPhieu(HttpContext, "tttu", new[] { request.QuanLyThanhToanTamUngId }); // 10/12/2026: khoá phiếu theo quy tắc chủ dự án (Helper/KhoaPhieuTaiChinh)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Insert(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / Insert", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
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

        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlythanhtoantamung")]   // 10/12/2026: trước NONE — dùng chung quyền phiếu cha (mọi tài khoản đang có Xem/Thêm/Cập nhật nên không ai mất quyền; bị thu hẹp quyền riêng thì chặn được)
        public IActionResult Update(PostThanhToanTamUngChiTietRequest request)
        {
            try
            {
                KhoaPhieuTaiChinh.KiemTraDong(HttpContext, "tttu", new Guid?[] { request.Id }); KhoaPhieuTaiChinh.KiemTraPhieu(HttpContext, "tttu", new[] { request.QuanLyThanhToanTamUngId }); // 10/12/2026: khoá phiếu theo quy tắc chủ dự án (Helper/KhoaPhieuTaiChinh)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Update(request);
                if (result.Error)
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
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("delete-list")]
        [AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.XOA, Controller = "quanlythanhtoantamung")]   // 10/12/2026: trước NONE — dùng chung quyền phiếu cha (mọi tài khoản đang có Xem/Thêm/Cập nhật nên không ai mất quyền; bị thu hẹp quyền riêng thì chặn được)
        public IActionResult DeleteList(DeleteListRequest request)
        {
            try
            {
                KhoaPhieuTaiChinh.KiemTraDong(HttpContext, "tttu", request.Ids?.Select(x => (Guid?)x)); // 10/12/2026: khoá phiếu theo quy tắc chủ dự án (Helper/KhoaPhieuTaiChinh)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / DeleteList", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("sao-chep-tu-chi-tiet-tam-ung")]
        [AttributePermission(Action = ActionType.THEMMOI, HoacAction = ActionType.CAPNHAT, Controller = "quanlythanhtoantamung")]   // 10/12/2026: trước NONE — dùng chung quyền phiếu cha (mọi tài khoản đang có Xem/Thêm/Cập nhật nên không ai mất quyền; bị thu hẹp quyền riêng thì chặn được)
        public IActionResult SaoChepChiTietTuTamUng(SaoChepChiTietTuTamUngRequest request)
        {
            try
            {
                KhoaPhieuTaiChinh.KiemTraPhieu(HttpContext, "tttu", new Guid?[] { request.ThanhToanTamUngId }); // 10/12/2026: khoá phiếu theo quy tắc chủ dự án (Helper/KhoaPhieuTaiChinh)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaoChepChiTietTuTamUng(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / SaoChepChiTietTuTamUng", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaoChepChiTietTuTamUng"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
