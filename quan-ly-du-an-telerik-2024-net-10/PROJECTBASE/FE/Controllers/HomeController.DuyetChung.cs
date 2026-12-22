using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 12/12/2026 — Luồng duyệt chung (site.js khối __sbDuyetChung): POST /Home/DcApi/{ds|xem|trangthai|duyet|tralai|guilai}
    // → BE api/cauhinhhethong/dc-{id} → sp_HT_DuyetChung. Mọi người dùng đăng nhập; SP kiểm người gửi / người duyệt.
    public partial class HomeController
    {
        private static readonly HashSet<string> _dcApi = new(StringComparer.OrdinalIgnoreCase) { "ds", "xem", "trangthai", "duyet", "tralai", "guilai" };

        [HttpPost]
        public Task<IActionResult> DcApi(string id) => CauNoi(id, _dcApi, "cauhinhhethong/dc-");
    }
}
