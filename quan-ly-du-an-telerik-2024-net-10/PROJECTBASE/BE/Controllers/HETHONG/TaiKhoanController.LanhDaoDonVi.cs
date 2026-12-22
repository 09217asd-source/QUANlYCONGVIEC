using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using System.Text.Json;

namespace BE.Controllers.HETHONG
{
    // 12/12/2026 — ĐA ĐƠN VỊ ĐỢT 4d: gán CEO / Ban giám đốc của đơn vị — api/taikhoan/lanhdao-donvi-{chon|ds|gan|bo|ls}.
    // Chỉ ceo / admin THẬT (không «làm thay») — như «Đặt lại mật khẩu admin»; gán / bỏ thủ tục còn kiểm ceo tập đoàn hoặc admin ở chế độ «xem tất cả».
    // SQL: DOCUMENTS/HeThong/dadonvi_dot4d_ceo_donvi_12-12.sql · service: TAIKHOANService.LanhDaoDonVi.cs
    public partial class TaiKhoanController
    {
        private IActionResult LddvBat(string lenh, JsonElement thamSo)
        {
            try
            {
                if (!AttributePermission.LaAdminCeoThat(HttpContext)) throw new System.Exception("Chỉ ceo / admin (không «làm thay») được quản lý lãnh đạo đơn vị.");
                var kq = _service.LanhDaoDonVi(lenh, thamSo, HttpContext.User.Identity?.Name);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi lanhdao-donvi-" + lenh), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("lanhdao-donvi-chon")][AttributePermission(Action = ActionType.NONE)] public IActionResult LddvChon([FromBody] JsonElement t) => LddvBat("chon", t);
        [HttpPost, Route("lanhdao-donvi-ds")][AttributePermission(Action = ActionType.NONE)] public IActionResult LddvDs([FromBody] JsonElement t) => LddvBat("ds", t);
        [HttpPost, Route("lanhdao-donvi-gan")][AttributePermission(Action = ActionType.NONE)] public IActionResult LddvGan([FromBody] JsonElement t) => LddvBat("gan", t);
        [HttpPost, Route("lanhdao-donvi-bo")][AttributePermission(Action = ActionType.NONE)] public IActionResult LddvBo([FromBody] JsonElement t) => LddvBat("bo", t);
        [HttpPost, Route("lanhdao-donvi-ls")][AttributePermission(Action = ActionType.NONE)] public IActionResult LddvLs([FromBody] JsonElement t) => LddvBat("ls", t);
    }
}
