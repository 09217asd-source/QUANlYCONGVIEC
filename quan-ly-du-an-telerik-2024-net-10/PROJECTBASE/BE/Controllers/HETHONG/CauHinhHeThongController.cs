using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.HETHONG.CAUHINHHETHONG.Requests;
using MODELS.BASE;
using MODELS.HETHONG.HUONGDAN;
using REPONSITORY.HETHONG.CAUHINHHETHONG;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    [Route("api/[controller]")]
    [ApiController]
    public partial class CauHinhHeThongController : BaseController<CauHinhHeThongController>
    {
        ICAUHINHHETHONGService _service;

        public CauHinhHeThongController(ICAUHINHHETHONGService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-by-post")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetByPost()
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetByPost();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetByPost"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult Update(PostCauHinhHeThongRequest request)
        {
            try
            {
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

        // ===================== TÀI LIỆU HƯỚNG DẪN SỬ DỤNG =====================
        // Đọc: mọi tài khoản đã đăng nhập (không gắn AttributePermission). Ghi: CHỈ tài khoản admin / ceo.
        private bool DuocSuaHuongDan()
        {
            var u = (HttpContext.User?.Identity?.Name ?? "").Trim().ToLower();
            return u == "admin" || u == "ceo" || global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(HttpContext);   // 12/12/2026: + «Toàn quyền như admin»
        }
        private IActionResult KetQua<TData>(BaseResponse<TData> result, string tacVu)
        {
            try
            {
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi " + tacVu), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        private IActionResult KhongQuyen() =>
            Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chỉ tài khoản admin hoặc ceo được thêm, sửa, xóa tài liệu hướng dẫn. Bạn chỉ có quyền xem."));

        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("huongdan-get-list")]
        public IActionResult HuongDanGetList(PostHuongDanGetListRequest request)
        {
            if (request?.DaXoa == true && !DuocSuaHuongDan()) return KhongQuyen();
            return KetQua(_service.HuongDanGetList(request ?? new PostHuongDanGetListRequest()), "HuongDanGetList");
        }

        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("huongdan-get-by-ma")]
        public IActionResult HuongDanGetByMa(PostHuongDanMaRequest request) => KetQua(_service.HuongDanGetByMa(request), "HuongDanGetByMa");

        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("huongdan-save")]
        public IActionResult HuongDanSave(PostHuongDanSaveRequest request)
        {
            if (!DuocSuaHuongDan()) return KhongQuyen();
            var r = KetQua(_service.HuongDanSave(request), "HuongDanSave");
            LogInfo(HttpContext.User.Identity?.Name + " / HuongDanSave " + request?.Ma, new Exception(request?.GhiChu));
            return r;
        }

        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("huongdan-delete")]
        public IActionResult HuongDanDelete(PostHuongDanMaRequest request) =>
            DuocSuaHuongDan() ? KetQua(_service.HuongDanDelete(request), "HuongDanDelete") : KhongQuyen();

        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("huongdan-khoi-phuc")]
        public IActionResult HuongDanKhoiPhuc(PostHuongDanKhoiPhucRequest request) =>
            DuocSuaHuongDan() ? KetQua(_service.HuongDanKhoiPhuc(request), "HuongDanKhoiPhuc") : KhongQuyen();

        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("huongdan-phien-ban")]
        public IActionResult HuongDanPhienBan(PostHuongDanMaRequest request) =>
            DuocSuaHuongDan() ? KetQua(_service.HuongDanPhienBan(request), "HuongDanPhienBan") : KhongQuyen();
    }
}
