using FE.Helpers;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 06/12/2026 — Theo Google Sheet vận hành, sheet «BC cuối mỗi tháng» (DOCUMENTS/RaSoat_LuongGoogleSheet_06-12.md mục 8):
    //  /QuanLyCongViec/ViecCuoiThang — việc chốt cuối tháng theo người, hạn, xử lý trễ, đếm lỗi (không tự trừ thưởng).
    // Cầu nối POST /QuanLyCongViec/CuoiThangApi/{lệnh}: người có quyền DUYỆT «Quản lý công việc» → BE cuoithang-ql (xem tất cả, sửa mẫu,
    // đánh dấu hộ, bỏ lỗi); còn lại → cuoithang-doc / cuoithang-ghi (chỉ việc của mình). Không tạo quyền mới.
    public partial class QuanLyCongViecController
    {
        private static readonly HashSet<string> _ctDoc = new(StringComparer.OrdinalIgnoreCase) { "ds", "ls" };
        private static readonly HashSet<string> _ctGhi = new(StringComparer.OrdinalIgnoreCase) { "xong" };
        private static readonly HashSet<string> _ctQl = new(StringComparer.OrdinalIgnoreCase) { "boloi", "mau-ds", "mau-luu", "cauhinh-luu" };

        public IActionResult ViecCuoiThang()
        {
            var chan = ChanTrangCon("quanlycongviec_vieccuoithangcontroller"); if (chan != null) return chan;   // 12/12: xét theo dòng menu riêng
            var q = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            ViewBag.LaQuanLy = q.IsDuyet || FE.Helpers.Common.LaCeo(GetUserName()); // 06/12: tách admin — chỉ ceo có đặc quyền (cờ ADMIN_LA_CEO tắt)
            return View("~/Views/DuAn/QuanLyCongViec/ViecCuoiThang.cshtml", q);
        }

        [HttpPost]
        public async Task<IActionResult> CuoiThangApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_ctDoc.Contains(id) && !_ctGhi.Contains(id) && !_ctQl.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý công việc.");
                var o = await SbCauNoiJson.DocBody(Request);
                // ceo (admin theo cờ ADMIN_LA_CEO, đã tắt 06/12): SQL tự coi là quản lý kể cả qua cổng thường; người có quyền Duyệt đi cổng quản lý
                bool ql = q.IsDuyet;
                if (_ctQl.Contains(id) && !ql && !FE.Helpers.Common.LaCeo(GetUserName()))
                    throw new Exception("Cần quyền duyệt Quản lý công việc.");
                string nhom = ql ? "cuoithang-ql" : (_ctGhi.Contains(id) ? "cuoithang-ghi" : (_ctDoc.Contains(id) ? "cuoithang-doc" : "cuoithang-ql"));
                var r = await PostAPIAsync("quanlycongviec/" + nhom + "/" + id, SbCauNoiJson.ThanhJson(o));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }
    }
}
