using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 12/12/2026 — Đánh giá / góp ý chức năng (sb-danhgia-cn.js): POST /Home/DgApi/{mo|gui|danhsach|thongke|chitiet|anh|xuly} → BE api/cauhinhhethong/dg-{id}.
    // Mọi người dùng đăng nhập gửi / xem góp ý của mình; danh sách quản lý / thống kê / xử lý: BE-SP kiểm quyền «Đánh giá & góp ý chức năng» (admin luôn được).
    // Luôn theo TÀI KHOẢN THẬT (không «làm thay»): góp ý là ý kiến của chính người đang dùng.
    public partial class HomeController
    {
        private static readonly HashSet<string> _dgApi = new(StringComparer.OrdinalIgnoreCase) { "mo", "gui", "danhsach", "thongke", "chitiet", "anh", "xuly" };

        [HttpPost]
        [RequestSizeLimit(12 * 1024 * 1024)]
        public Task<IActionResult> DgApi(string id)
        {
            HttpContext.Items["sb_khonglamthay"] = true;
            return CauNoi(id, _dgApi, "cauhinhhethong/dg-");
        }
    }
}
