using FE.Helpers;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DUAN
{
    /// <summary>
    /// 13/12/2026 — Kế hoạch tài chính Đợt C: «Kế hoạch cá nhân» năm (hình 7). Trang /ChiPhiDuAn/KeHoachCaNhan?nam=&amp;tk=
    /// quyền theo dòng SYS_MENU chiphiduan_kehoachcanhancontroller (cấp sẵn mọi tài khoản qua vai trò nền; admin bật / tắt).
    /// Cầu nối POST /ChiPhiDuAn/KeHoachCaNhanApi/{doc|ds|ls|luu|trinh|duyet|tralai|mokhoa} → BE api/chiphiduan/tc-kehoach-canhan(-ghi|-duyet)/{lệnh}
    /// (BE kiểm quyền chức năng, SP kiểm người được xem / người duyệt).
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        public IActionResult KeHoachCaNhan() => ChanTrangCon("chiphiduan_kehoachcanhancontroller") ?? View("~/Views/DuAn/ChiPhiDuAn/KeHoachCaNhan.cshtml");

        private static readonly HashSet<string> _kcnDoc = new(StringComparer.OrdinalIgnoreCase) { "doc", "ds", "ls" };
        private static readonly HashSet<string> _kcnGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "trinh" };
        private static readonly HashSet<string> _kcnDuyet = new(StringComparer.OrdinalIgnoreCase) { "duyet", "tralai", "mokhoa" };

        [HttpPost]
        public async Task<IActionResult> KeHoachCaNhanApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                string duong = _kcnDoc.Contains(id) ? "tc-kehoach-canhan/" : _kcnGhi.Contains(id) ? "tc-kehoach-canhan-ghi/" : _kcnDuyet.Contains(id) ? "tc-kehoach-canhan-duyet/" : null;
                if (duong == null) throw new Exception("Chức năng không hợp lệ.");
                var o = await SbCauNoiJson.DocBody(Request);
                var r = await PostAPIAsync("chiphiduan/" + duong + id, SbCauNoiJson.ThanhJson(o));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }
    }
}
