using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.TOCHUC;

namespace BE.Controllers.QUANLYNHANSU
{
    // 03/12/2026 — Khai báo tổ chức: api/thongtinnhansu/tochuc-*. DÙNG CHUNG quyền màn «Thông tin nhân sự» (và phân hệ Nhân sự qua X-SB-PH):
    // xem = XEM, lưu = CAPNHAT — không tạo quyền mới. SQL: DOCUMENTS/HeThong/tochuc_hosoquyettoan_03-12.sql
    public partial class ThongTinNhanSuController
    {
        private IActionResult TcBat(System.Func<IToChucService, MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f(HttpContext.RequestServices.GetRequiredService<IToChucService>());
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "thongtinnhansu/" + ten + ": " + ex.Message)); }
        }
        [HttpPost, Route("tochuc-doc")][AttributePermission(Action = ActionType.XEM)] public IActionResult ToChucDoc(ToChucRequest r) => TcBat(s => s.Doc(r ?? new()), "tochuc-doc");
        [HttpPost, Route("tochuc-luu")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult ToChucLuu(ToChucRequest r) => TcBat(s => s.Luu(r ?? new()), "tochuc-luu");
        [HttpPost, Route("tochuc-sinh-nhat")][AttributePermission(Action = ActionType.NONE)] public IActionResult ToChucSinhNhat() => TcBat(s => s.SinhNhatToi(), "tochuc-sinh-nhat");   // 03/12: chỉ dữ liệu của chính mình
        [HttpPost, Route("tochuc-nhac-ngay")][AttributePermission(Action = ActionType.NONE)] public IActionResult ToChucNhacNgay() => TcBat(s => s.NhacNgayTruoc(), "tochuc-nhac-ngay");   // 03/12: chỉ của chính mình
        [HttpPost, Route("tochuc-thieu-gio")][AttributePermission(Action = ActionType.NONE)] public IActionResult ToChucThieuGio(ToChucRequest r) => TcBat(s => s.ThieuGio(r ?? new()), "tochuc-thieu-gio");   // 06/12: của tôi / người tôi quản lý (SP kiểm phạm vi)
        [HttpPost, Route("tochuc-lich-su")][AttributePermission(Action = ActionType.XEM)] public IActionResult ToChucLichSu(ToChucRequest r) => TcBat(s => s.LichSu(r ?? new()), "tochuc-lich-su");
    }
}
