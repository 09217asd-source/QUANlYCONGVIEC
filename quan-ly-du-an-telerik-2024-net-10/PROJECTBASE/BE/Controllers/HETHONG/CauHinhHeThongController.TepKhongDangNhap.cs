using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    /// <summary>12/12/2026 — nhật ký tải tệp /Files/… thiếu đăng nhập (BE/Helper/TepSauDangNhap.cs, chế độ GhiNhatKy) cho quản trị xem trước khi chuyển sang «Chan».
    /// Quyền: admin / ceo thật, hoặc quyền Xem «Cập nhật &amp; Phục hồi hệ thống» (dùng chung, không tạo quyền mới).</summary>
    public partial class CauHinhHeThongController
    {
        [AttributePermission(Action = ActionType.NONE)]   // tự kiểm quyền bên dưới
        [HttpPost, Route("tep-khong-dangnhap")]
        public IActionResult TepKhongDangNhap(TepKhongDangNhapRequest? r)
        {
            if (!(AttributePermission.LaAdminCeoThat(HttpContext) || AttributePermission.CoQuyen(HttpContext, "cauhinhhethong_capnhathethongcontroller" /* = BE.Helper.CapNhat.CapNhatApi.MA_CHUC_NANG */, ActionType.XEM)))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chỉ quản trị hệ thống xem được nhật ký này."));
            var env = HttpContext.RequestServices.GetRequiredService<IWebHostEnvironment>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            return Ok(new ApiOkResponse(TepSauDangNhap.Doc(env, cfg, r?.Ngay)));
        }
    }

    public class TepKhongDangNhapRequest { public string? Ngay { get; set; } }
}
