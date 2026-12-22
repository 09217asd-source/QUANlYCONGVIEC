using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.NHANSUNHANH;
using System.IdentityModel.Tokens.Jwt;

namespace BE.Controllers.QUANLYNHANSU
{
    // 07/12/2026 — «Hồ sơ của tôi»: api/thongtinnhansu/hscn-{doc|luu|lichsu|phuchoi|huy}. Chỉ cần đăng nhập (NONE):
    // người = tài khoản trong token. Đang «làm thay» (uỷ quyền) thì vẫn là hồ sơ của NGƯỜI THẬT (sb_thuchien_id) — hồ sơ cá nhân
    // không sửa hộ qua uỷ quyền. Không nhận Id hồ sơ từ client; SP sp_HR_NSN_CuaToi tự tìm hồ sơ + kiểm trường được tự sửa.
    // Phòng Nhân sự duyệt đề xuất: nsn-tusua-ds (XEM) / nsn-tusua-duyet, nsn-tusua-tuchoi (CAPNHAT) — quyền màn Thông tin nhân sự.
    public partial class ThongTinNhanSuController
    {
        private IActionResult HscnBat(string lenh, NhanSuNhanhRequest? r)
        {
            var that = User.Claims.FirstOrDefault(c => c.Type == "sb_thuchien_id")?.Value;
            var id = string.IsNullOrEmpty(that) ? User.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name)?.Value : that;
            if (!System.Guid.TryParse(id, out var tk)) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Phiên đăng nhập không hợp lệ — đăng nhập lại."));
            var user = User.Claims.FirstOrDefault(c => c.Type == "sb_thuchien_user")?.Value;
            if (string.IsNullOrEmpty(user)) user = HttpContext.User.Identity?.Name ?? "";
            return lenh == "luong" ? NsnBat(s => s.CuaToiLuong(tk, user), "hscn-luong") : NsnBat(s => s.CuaToi(tk, user, lenh, r ?? new()), "hscn-" + lenh);
        }
        [HttpPost, Route("hscn-doc")][AttributePermission(Action = ActionType.NONE)] public IActionResult HscnDoc() => HscnBat("doc", null);
        [HttpPost, Route("hscn-luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult HscnLuu(NhanSuNhanhRequest r) => HscnBat("luu", r);
        [HttpPost, Route("hscn-lichsu")][AttributePermission(Action = ActionType.NONE)] public IActionResult HscnLichSu() => HscnBat("lichsu", null);
        [HttpPost, Route("hscn-phuchoi")][AttributePermission(Action = ActionType.NONE)] public IActionResult HscnPhucHoi(NhanSuNhanhRequest r) => HscnBat("phuchoi", r);
        // 11/12/2026: 3 thẻ lương / thưởng năm / ngày tăng lương — chỉ số của chính người thật (không theo uỷ quyền làm thay)
        [HttpPost, Route("hscn-luong")][AttributePermission(Action = ActionType.NONE)] public IActionResult HscnLuong() => HscnBat("luong", null);
        [HttpPost, Route("hscn-huy")][AttributePermission(Action = ActionType.NONE)] public IActionResult HscnHuy(NhanSuNhanhRequest r) => HscnBat("huy", r);

        [HttpPost, Route("nsn-tusua-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnTuSuaDs() => NsnBat(s => s.TuSuaDuyet("ds", new()), "nsn-tusua-ds");
        [HttpPost, Route("nsn-tusua-duyet")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnTuSuaDuyet(NhanSuNhanhRequest r) => NsnBat(s => s.TuSuaDuyet("duyet", r ?? new()), "nsn-tusua-duyet");
        [HttpPost, Route("nsn-tusua-tuchoi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnTuSuaTuChoi(NhanSuNhanhRequest r) => NsnBat(s => s.TuSuaDuyet("tuchoi", r ?? new()), "nsn-tusua-tuchoi");
    }
}
