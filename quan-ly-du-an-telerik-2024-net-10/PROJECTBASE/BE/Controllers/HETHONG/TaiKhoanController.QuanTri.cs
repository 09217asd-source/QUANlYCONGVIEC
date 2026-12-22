using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.HETHONG.TAIKHOAN.Requests;

namespace BE.Controllers.HETHONG
{
    // Quản trị tài khoản trong TaiKhoan/Index (08/12/2026): reset mật khẩu, xem mật khẩu tạm, khoá/mở khoá,
    // khoá theo nhân sự nghỉ, đồng bộ TK←NS, rà soát trùng/thiếu. Admin toàn quyền (có quyền Cập nhật tài khoản).
    public partial class TaiKhoanController
    {
        [HttpPost, Route("reset-matkhau-admin")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult ResetMatKhauAdmin(QuanTriTaiKhoanRequest request)
        {
            try
            {
                var result = _service.ResetMatKhauAdmin(request.Id);
                if (result.Error) throw new System.Exception(result.Message);
                LogInfo(HttpContext.User.Identity.Name + " / ResetMatKhauAdmin " + request.Id, null);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ResetMatKhauAdmin"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("xem-matkhau-tam")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult XemMatKhauTam(QuanTriTaiKhoanRequest request)
        {
            try
            {
                var result = _service.XemMatKhauTam(request.Id);
                if (result.Error) throw new System.Exception(result.Message);
                LogInfo(HttpContext.User.Identity.Name + " / XemMatKhauTam " + request.Id, null);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi XemMatKhauTam"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("khoa-mo")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhoaMo(QuanTriTaiKhoanRequest request)
        {
            try
            {
                var result = _service.KhoaMo(request.Id, request.HanhDong, request.LyDo);
                if (result.Error) throw new System.Exception(result.Message);
                LogInfo(HttpContext.User.Identity.Name + " / KhoaMo " + request.HanhDong + " " + request.Id, null);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi KhoaMo"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("khoa-theo-nghi")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhoaTheoNghi(QuanTriTaiKhoanRequest request)
        {
            try
            {
                var result = _service.KhoaTheoNghi(request != null && request.ChayThat);
                if (result.Error) throw new System.Exception(result.Message);
                LogInfo(HttpContext.User.Identity.Name + " / KhoaTheoNghi chayThat=" + (request != null && request.ChayThat), null);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi KhoaTheoNghi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("dongbo-tu-ns")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult DongBoTuNS(QuanTriTaiKhoanRequest request)
        {
            try
            {
                var result = _service.DongBoTuNS(request.Id);
                if (result.Error) throw new System.Exception(result.Message);
                LogInfo(HttpContext.User.Identity.Name + " / DongBoTuNS " + request.Id, null);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DongBoTuNS"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ra-soat-trung")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult RaSoatTrung()
        {
            try
            {
                var result = _service.RaSoatTrung();
                if (result.Error) throw new System.Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi RaSoatTrung"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // Gợi ý các hồ sơ nhân sự CÙNG TÊN để quản trị tự chọn gắn lại (không tự gắn theo tên).
        [HttpPost, Route("ganlai-ns-goiy")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GanLaiNSGoiY(QuanTriTaiKhoanRequest request)
        {
            try
            {
                var result = _service.GanLaiNSGoiY(request.Id);
                if (result.Error) throw new System.Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GanLaiNSGoiY"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // Gắn lại TAIKHOAN.NhanSuId về hồ sơ quản trị đã chọn (ghi nhật ký, giữ NhanSuId cũ để phục hồi).
        [HttpPost, Route("ganlai-ns")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult GanLaiNS(QuanTriTaiKhoanRequest request)
        {
            try
            {
                var result = _service.GanLaiNS(request.Id, request.NhanSuId);
                if (result.Error) throw new System.Exception(result.Message);
                LogInfo(HttpContext.User.Identity.Name + " / GanLaiNS TK=" + request.Id + " NS=" + request.NhanSuId, null);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GanLaiNS"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
