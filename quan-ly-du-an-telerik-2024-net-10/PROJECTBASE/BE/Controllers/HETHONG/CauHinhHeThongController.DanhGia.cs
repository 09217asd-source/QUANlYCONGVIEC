using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.THONGBAOCAPNHAT;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 12/12/2026 — Đánh giá / góp ý chức năng: api/cauhinhhethong/dg-* — mọi tài khoản đăng nhập gửi + xem góp ý của mình;
    // danh sách / thống kê cần quyền Xem, xử lý + trả lời cần quyền Sửa «Đánh giá & góp ý chức năng» (SP kiểm: fn_HT_DanhGia_Quyen, admin luôn được).
    // Báo tức thời qua hub sẵn có như Thông báo nhanh / Xin cấp quyền (Action TBNHANH; client lọc người nhận rồi gọi tbn-cua-toi).
    public partial class CauHinhHeThongController
    {
        private IActionResult DgBat(System.Func<IDanhGiaChucNangService, MODELS.BaseResponse<object>> f)
        {
            try
            {
                var kq = f(HttpContext.RequestServices.GetRequiredService<IDanhGiaChucNangService>());
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        private MODELS.BaseResponse<object> DgDay(IDanhGiaChucNangService s, MODELS.BaseResponse<System.Collections.Generic.Dictionary<string, object?>> kq)
        {
            if (kq.Error) return new MODELS.BaseResponse<object> { Error = true, Message = kq.Message };
            kq.Data.TryGetValue("NguoiNhan", out var nn); kq.Data.TryGetValue("Id", out var id);
            var nhan = nn?.ToString() ?? "";
            if (nhan.Trim(',').Length > 0) Day(new MODELS.BASE.MODELNotification { NguoiNhan = nhan, NguoiGui = s.NguoiDangNhap, Action = "TBNHANH", Message = id?.ToString() ?? "DANHGIA" });
            kq.Data.Remove("NguoiNhan");
            return new MODELS.BaseResponse<object> { Data = kq.Data };
        }
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dg-mo")] public IActionResult DgMo(DanhGiaChucNangRequest r) => DgBat(s => s.Mo(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dg-gui"), RequestSizeLimit(12 * 1024 * 1024)] public IActionResult DgGui(DanhGiaChucNangRequest r) => DgBat(s => DgDay(s, s.Gui(r ?? new())));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dg-danhsach")] public IActionResult DgDanhSach(DanhGiaChucNangRequest r) => DgBat(s => s.DanhSach(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dg-thongke")] public IActionResult DgThongKe(DanhGiaChucNangRequest r) => DgBat(s => s.ThongKe(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dg-chitiet")] public IActionResult DgChiTiet(DanhGiaChucNangRequest r) => DgBat(s => s.ChiTiet(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dg-anh")] public IActionResult DgAnh(DanhGiaChucNangRequest r) => DgBat(s => s.Anh(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dg-xuly")] public IActionResult DgXuLy(DanhGiaChucNangRequest r) => DgBat(s => DgDay(s, s.XuLy(r ?? new())));
    }
}
