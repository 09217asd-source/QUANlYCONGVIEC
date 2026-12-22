using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.QUANLYTAISAN
{
    // 06/12/2026 — Theo Google Sheet vận hành («giao XE oto», «mua ts»): sổ giao nhận xe + giấy tờ xe có hạn, mua & giao thiết bị theo dự án.
    // SP cổng JSON dbo.sp_TS_GIAONHAN (DOCUMENTS/TaiSan/giaonhan_xe_muagiao_06-12.sql). Quyền màn «Thông tin tài sản» (không tạo quyền mới):
    //   api/thongtintaisan/gn-doc/{lệnh}: Xem · gn-ghi/{lệnh}: Cập nhật · gn-xoa/{lệnh}: Xoá.
    public partial class ThongTinTaiSanController
    {
        private static readonly HashSet<string> _gnDoc = new(StringComparer.OrdinalIgnoreCase) { "chon", "xe-ds", "gn-ds", "gt-ds", "mua-ds", "mua-tonghop", "ls" };
        private static readonly HashSet<string> _gnGhi = new(StringComparer.OrdinalIgnoreCase) { "gn-luu", "gt-luu", "mua-luu", "pb-luu" };
        private static readonly HashSet<string> _gnXoa = new(StringComparer.OrdinalIgnoreCase) { "gn-xoa", "gt-xoa", "mua-xoa", "pb-xoa" };

        private IActionResult GiaoNhanGoi(HashSet<string> cho, string lenh, System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !cho.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = SpJsonCong.NguoiDung(this);
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            return SpJsonCong.Goi(this, "sp_TS_GIAONHAN", lenh.ToLowerInvariant(), r, nguoi);
        }

        [HttpPost, Route("gn-doc/{lenh}")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GiaoNhanDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r) => GiaoNhanGoi(_gnDoc, lenh, r);

        [HttpPost, Route("gn-ghi/{lenh}")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult GiaoNhanGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r) => GiaoNhanGoi(_gnGhi, lenh, r);

        [HttpPost, Route("gn-xoa/{lenh}")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult GiaoNhanXoa(string lenh, [FromBody] System.Text.Json.JsonElement? r) => GiaoNhanGoi(_gnXoa, lenh, r);
    }
}
