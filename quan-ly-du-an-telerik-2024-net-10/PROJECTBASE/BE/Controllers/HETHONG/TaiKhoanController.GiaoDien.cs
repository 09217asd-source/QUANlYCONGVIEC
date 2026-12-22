using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.HETHONG.TAIKHOAN.Requests;

namespace BE.Controllers.HETHONG
{
    // 11/12/2026 — giao diện từng tài khoản (theme/phông/cỡ chữ/nền/mật độ).
    // giaodien-luu: mọi tài khoản tự ghi của CHÍNH MÌNH (tên lấy từ token; đang «làm thay» thì bỏ qua, không ghi lên người khác).
    // giaodien-ds: quản trị xem ở TaiKhoan/Index — quyền Xem màn Tài khoản (dùng chung, không quyền mới).
    public partial class TaiKhoanController
    {
        [HttpPost, Route("giaodien-luu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GiaoDienLuu(TaiKhoanGiaoDienRequest request)
        {
            try
            {
                if (HttpContext.Items[UyQuyenLamThayMiddleware.KHOA] != null) return Ok(new ApiOkResponse(false));
                var ten = HttpContext.User?.Identity?.Name;
                var result = _service.GiaoDienLuu(ten, request);
                if (result.Error) throw new System.Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User?.Identity?.Name, "Lỗi GiaoDienLuu"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi lưu giao diện."));
            }
        }

        [HttpPost, Route("giaodien-ds")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GiaoDienDs()
        {
            try
            {
                var result = _service.GiaoDienDs();
                if (result.Error) throw new System.Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User?.Identity?.Name, "Lỗi GiaoDienDs"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // 11/12/2026 — người quản lý (uỷ quyền) của mọi tài khoản cho nút 👤+ (avatar + số); quyền Xem màn Tài khoản
        [HttpPost, Route("nguoiquanly-ds")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult NguoiQuanLyDsTatCa()
        {
            try
            {
                var result = _service.NguoiQuanLyDsTatCa();
                if (result.Error) throw new System.Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User?.Identity?.Name, "Lỗi NguoiQuanLyDsTatCa"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
