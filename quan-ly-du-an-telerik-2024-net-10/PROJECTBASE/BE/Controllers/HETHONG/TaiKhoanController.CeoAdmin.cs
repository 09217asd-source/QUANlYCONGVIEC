using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.HETHONG.TAIKHOAN.Requests;

namespace BE.Controllers.HETHONG
{
    // 10/12/2026 — chủ dự án: «ceo có quyền reset lại mật khẩu của tài khoản admin» → chọn «Chỉ reset MK admin».
    // ceo KHÔNG có quyền màn Tài khoản (quản trị chỉ admin); hai lệnh dưới đây chỉ cho ceo/admin THẬT (không «làm thay»)
    // và đích CỐ ĐỊNH là tài khoản 'admin' (không nhận Id từ ngoài) → không mở reset cho tài khoản khác.
    // Dùng lại service reset sẵn có (sp_HT_TaiKhoan_ResetMatKhau: mật khẩu tạm + IsFirstLogin=1 + mở khoá + nhật ký HT_TAIKHOAN_KHOA_LS).
    public partial class TaiKhoanController
    {
        private System.Guid? IdTaiKhoanAdmin()
        {
            var tk = _service.GetByUserName(new GetByUserNameRequest { UserName = "admin" });
            return tk == null || tk.Error || tk.Data == null || tk.Data.Id == System.Guid.Empty ? null : tk.Data.Id;
        }

        [HttpPost, Route("ceo-reset-matkhau-admin")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CeoResetMatKhauAdmin()
        {
            try
            {
                if (!AttributePermission.LaAdminCeoThat(HttpContext)) throw new System.Exception("Chỉ ceo / admin (không «làm thay») được đặt lại mật khẩu tài khoản admin.");
                var id = IdTaiKhoanAdmin() ?? throw new System.Exception("Không tìm thấy tài khoản admin.");
                var result = _service.ResetMatKhauAdmin(id);
                if (result.Error) throw new System.Exception(result.Message);
                LogInfo(HttpContext.User.Identity?.Name + " / CeoResetMatKhauAdmin " + id, null);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi CeoResetMatKhauAdmin"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ceo-xem-matkhau-admin")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CeoXemMatKhauAdmin()
        {
            try
            {
                if (!AttributePermission.LaAdminCeoThat(HttpContext)) throw new System.Exception("Chỉ ceo / admin (không «làm thay») được xem mật khẩu tạm của tài khoản admin.");
                var id = IdTaiKhoanAdmin() ?? throw new System.Exception("Không tìm thấy tài khoản admin.");
                var result = _service.XemMatKhauTam(id);
                if (result.Error) throw new System.Exception(result.Message);
                LogInfo(HttpContext.User.Identity?.Name + " / CeoXemMatKhauAdmin " + id, null);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi CeoXemMatKhauAdmin"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
