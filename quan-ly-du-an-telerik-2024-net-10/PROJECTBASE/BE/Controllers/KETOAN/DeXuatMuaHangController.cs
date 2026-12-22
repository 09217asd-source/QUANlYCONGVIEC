using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.KETOAN;

namespace BE.Controllers.KETOAN
{
    // api/dexuat-muahang/* (04/12/2026) — Đề xuất mua hàng (bảng DM_DEXUATMUAHANG có sẵn). FE gọi qua /KeToan/DxmhApi/{id}
    // (KeToanController.DeXuatMuaHang.cs) — FE kiểm quyền Thêm/Sửa/Duyệt/Xóa phân hệ Kế toán trước khi chuyển tiếp, như api/ketoan-tienich.
    [Route("api/dexuat-muahang")]
    [ApiController]
    public class DeXuatMuaHangController : BaseController<DeXuatMuaHangController>
    {
        private readonly IDeXuatMuaHangService _svc;
        public DeXuatMuaHangController(IDeXuatMuaHangService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("dexuat-muahang/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        // 07/12/2026 — BỊT LỖ HỔNG: trước đây mọi lệnh để Action = NONE (chỉ FE chặn) → ai có JWT cũng gọi thẳng BE duyệt / xoá đề xuất.
        // Nay xét quyền màn Kế toán ở BE (Controller = "ketoan", không quyền mới; X-SB-PH vẫn áp như các màn khác):
        // xem = XEM · lưu = THÊM hoặc CẬP NHẬT · trang-thai: gửi / đặt hàng / nhận hàng = THÊM hoặc CẬP NHẬT, duyệt / trả về / huỷ = DUYỆT · xoá = XOÁ.
        // Ngoại lệ «Dự án của tôi» (BE/Helper/DaCuaToiQuyen.cs, header X-SB-DACT): chi tiết / lưu / gửi phiếu CỦA CHÍNH DỰ ÁN đó; không bao giờ duyệt / xoá.
        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.XEM, Controller = "ketoan")] public IActionResult DanhSach(DeXuatMuaHangRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("chi-tiet")][AttributePermission(Action = ActionType.XEM, Controller = "ketoan")] public IActionResult ChiTiet(DeXuatMuaHangRequest r) => Bat(() => _svc.ChiTiet(r ?? new()), "chi-tiet");
        [HttpPost, Route("danh-muc")][AttributePermission(Action = ActionType.XEM, Controller = "ketoan")] public IActionResult DanhMuc(DeXuatMuaHangRequest r) => Bat(() => _svc.DanhMuc(r ?? new()), "danh-muc");
        [HttpPost, Route("luu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")] public IActionResult Luu(DeXuatMuaHangRequest r) => Bat(() => _svc.Luu(r ?? new()), "luu");
        [HttpPost, Route("trang-thai")][QuyenTrangThaiDxmh(Controller = "ketoan")] public IActionResult TrangThai(DeXuatMuaHangRequest r) => Bat(() => _svc.TrangThai(r ?? new()), "trang-thai");
        [HttpPost, Route("xoa")][AttributePermission(Action = ActionType.XOA, Controller = "ketoan")] public IActionResult Xoa(DeXuatMuaHangRequest r) => Bat(() => _svc.Xoa(r ?? new()), "xoa");
    }

    /// <summary>07/12/2026 — quyền lệnh trang-thai theo thao tác trong thân lệnh: duyet / tra-ve / huy cần DUYỆT; gui / dat-hang / nhan-hang cần THÊM hoặc CẬP NHẬT.
    /// Thao tác lạ → DUYỆT (chặt nhất; service tự từ chối thao tác không hợp lệ).</summary>
    public class QuyenTrangThaiDxmhAttribute : AttributePermission
    {
        protected override (ActionType Chinh, ActionType Hoac) ThaoTac(Microsoft.AspNetCore.Mvc.Filters.ActionExecutingContext context)
        {
            var hanh = context.ActionArguments.Values.OfType<DeXuatMuaHangRequest>().FirstOrDefault()?.Hanh?.Trim().ToLowerInvariant() ?? "";
            return hanh is "gui" or "dat-hang" or "nhan-hang" ? (ActionType.CAPNHAT, ActionType.THEMMOI) : (ActionType.DUYET, ActionType.NONE);
        }
    }
}
