using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.TOCHUC;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 03/12/2026 — api/cauhinhhethong/chung-*: tab «Cấu hình chung» (HT_CAUHINH_CHUNG). Dùng chung quyền trang Cấu hình hệ thống.
    public partial class CauHinhHeThongController
    {
        private IActionResult ChungBat(System.Func<IToChucService, MODELS.BaseResponse<object>> f)
        {
            try
            {
                var kq = f(HttpContext.RequestServices.GetRequiredService<IToChucService>());
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        // 06/12/2026: khoá ZALO_* (khoá bí mật / token Zalo OA) chỉ đọc/ghi qua api/cauhinhhethong/zalo-* (CEO, che khoá) — không qua API chung
        private static bool LaKhoaZalo(ToChucRequest? r) => (r?.Loai ?? "").StartsWith("ZALO", System.StringComparison.OrdinalIgnoreCase);
        [HttpPost, Route("chung-doc")][AttributePermission(Action = ActionType.XEM)] public IActionResult ChungDoc(ToChucRequest r) => LaKhoaZalo(r)
            ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Cấu hình Zalo OA xem ở mục Zalo OA (chỉ CEO).")) : ChungBat(s => s.CauHinhChungDoc(r ?? new()));
        [HttpPost, Route("chung-luu")][AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult ChungLuu(ToChucRequest r)
        {
            // 05/12/2026: các khoá uỷ quyền (HOSO_UYQUYEN — hồ sơ dùng chung) chỉ CEO được lưu (TC_CHUACHI đã kiểm trong SP)
            if (LaKhoaZalo(r)) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Cấu hình Zalo OA sửa ở mục Zalo OA (chỉ CEO)."));
            if ((r?.Loai ?? "").StartsWith("HOSO_UYQUYEN", System.StringComparison.OrdinalIgnoreCase) && !string.Equals(User?.Identity?.Name, "ceo", System.StringComparison.OrdinalIgnoreCase))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chỉ CEO được uỷ quyền hồ sơ dùng chung."));
            return ChungBat(s => s.CauHinhChungLuu(r ?? new()));
        }
        // 12/12/2026 đa đơn vị: chọn đơn vị ở Cấu hình chung — danh sách đơn vị + khoá đặt riêng; XOA (về giá trị chung). Thủ tục tự kiểm ceo / admin / CEO đơn vị.
        [HttpPost, Route("chung-dv")][AttributePermission(Action = ActionType.XEM)] public IActionResult ChungDv(ToChucRequest r) => ChungBat(s => s.CauHinhChungDonVi(r ?? new()));
        // 12/12/2026 tối: màu giao diện ngày lễ tự bật trước / sau ngày lễ bao nhiêu ngày (khoá THEME_NGAYLE, admin sửa ở Cấu hình chung).
        // Mọi người đăng nhập đọc được (FE Common.NgayLeKhoang gọi bằng token người đang mở trang, nhớ 10 phút) — chỉ trả 3 con số, mặc định 15 / 5 / 15 giây
        // (Giay: ngày trước / sau ngày lễ chỉ hiện màu lễ bấy nhiêu giây mỗi ngày rồi về màu của người dùng).
        [HttpPost, Route("ngayle-doc")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult NgayLeDoc()
        {
            int truoc = 15, sau = 5, giay = 15;
            try
            {
                var kq = HttpContext.RequestServices.GetRequiredService<IToChucService>().CauHinhChungDoc(new ToChucRequest { Loai = "THEME_NGAYLE" });
                var ch = kq.Error ? null : kq.Data?.GetType().GetProperty("CauHinh")?.GetValue(kq.Data);
                string? giaTri = null;
                if (ch is System.Collections.Generic.IDictionary<string, object> d1 && d1.TryGetValue("GiaTri", out var g1)) giaTri = g1?.ToString();
                else if (ch != null) giaTri = ch.GetType().GetProperty("GiaTri")?.GetValue(ch)?.ToString();
                if (!string.IsNullOrWhiteSpace(giaTri))
                {
                    var j = System.Text.Json.JsonDocument.Parse(giaTri).RootElement;
                    if (j.TryGetProperty("Truoc", out var t) && t.TryGetInt32(out var ti)) truoc = ti;
                    if (j.TryGetProperty("Sau", out var s) && s.TryGetInt32(out var si)) sau = si;
                    if (j.TryGetProperty("Giay", out var gy) && gy.TryGetInt32(out var gi)) giay = gi;
                }
            }
            catch { }
            return Ok(new ApiOkResponse(new { Truoc = System.Math.Clamp(truoc, 0, 45), Sau = System.Math.Clamp(sau, 0, 45), Giay = System.Math.Clamp(giay, 3, 120) }));
        }
        // 04/12/2026: «Gửi ngay» thông báo tổng hợp chưa chi (chuông + email) — chỉ ceo (người uỷ quyền theo dõi)
        [HttpPost, Route("chung-chuachi")][AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult ChungChuaChi()
        {
            try
            {
                if (!string.Equals(User?.Identity?.Name, "ceo", System.StringComparison.OrdinalIgnoreCase)) throw new System.Exception("Chỉ CEO được gửi ngay thông báo chưa chi.");
                var kq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.IChuaChiService>().Chay("GUINGAY");
                return Ok(new ApiOkResponse(kq));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
