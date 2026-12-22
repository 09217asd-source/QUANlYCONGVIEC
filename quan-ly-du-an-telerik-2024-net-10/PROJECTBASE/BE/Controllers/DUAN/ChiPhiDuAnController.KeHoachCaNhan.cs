using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 13/12/2026 — Kế hoạch tài chính Đợt C: Kế hoạch cá nhân năm (DOCUMENTS/TaiChinh/tc_kehoach_canhan_13-12.sql, sp_TC_KeHoachCaNhan).
    /// Quyền theo dòng SYS_MENU «chiphiduan_kehoachcanhancontroller» (cấp sẵn vai trò nền, admin bật / tắt): Xem = đọc, Thêm = lập / trình của mình.
    /// Duyệt / trả lại / mở khoá: SP tự kiểm (người quản lý trực tiếp hoặc CEO); xem người khác: SP kiểm (quản lý / CEO / «xem của mọi người»).
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        private static readonly HashSet<string> _kcnDoc = new(StringComparer.OrdinalIgnoreCase) { "doc", "ds", "ls" };
        private static readonly HashSet<string> _kcnGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "trinh" };
        private static readonly HashSet<string> _kcnDuyet = new(StringComparer.OrdinalIgnoreCase) { "duyet", "tralai", "mokhoa" };

        [HttpPost, Route("tc-kehoach-canhan/{lenh}")]
        [AttributePermission(Action = ActionType.XEM, Controller = "chiphiduan_kehoachcanhan")]
        public IActionResult TcKeHoachCaNhanDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r) => KcnGoi(lenh, r, _kcnDoc);

        [HttpPost, Route("tc-kehoach-canhan-ghi/{lenh}")]
        [AttributePermission(Action = ActionType.THEMMOI, Controller = "chiphiduan_kehoachcanhan")]
        public IActionResult TcKeHoachCaNhanGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r) => KcnGoi(lenh, r, _kcnGhi);

        [HttpPost, Route("tc-kehoach-canhan-duyet/{lenh}")]
        [AttributePermission(Action = ActionType.XEM, Controller = "chiphiduan_kehoachcanhan")]
        public IActionResult TcKeHoachCaNhanDuyet(string lenh, [FromBody] System.Text.Json.JsonElement? r) => KcnGoi(lenh, r, _kcnDuyet);

        private IActionResult KcnGoi(string lenh, System.Text.Json.JsonElement? r, HashSet<string> choPhep)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !choPhep.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = SpJsonCong.NguoiDung(this);
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            return SpJsonCong.Goi(this, "sp_TC_KeHoachCaNhan", lenh.ToLowerInvariant(), r, nguoi);
        }
    }
}
