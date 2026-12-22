using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    // 11/12/2026 — màn «Địa giới hành chính» (Tỉnh/Thành · Quận/Huyện · Phường/Xã) trong «03. Danh mục dùng chung».
    // View Views/DanhMuc/_DiaGioi.cshtml + js/sb-dm-diagioi.js; dữ liệu POST /TinhThanh/DiaGioi/{ds|luu|xoa|phuchoi|ls} → BE api/tinhthanh/dg-* (BE kiểm quyền theo cấp).
    public partial class TinhThanhController
    {
        private IActionResult DiaGioiView(string cap)
        {
            var q = new Dictionary<string, object>();
            foreach (var (k, ctl) in new[] { ("tinh", "TinhThanhController"), ("huyen", "QuanHuyenController"), ("xa", "PhuongXaController") })
            {
                var p = GetPhanQuyen(ctl) ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
                q[k] = new { xem = p.IsXem, them = p.IsThem, sua = p.IsCapNhat, xoa = p.IsXoa };
            }
            ViewBag.DgCheDo = "diagioi"; ViewBag.DgQuyen = JsonConvert.SerializeObject(q);
            ViewBag.DgCap = Request.Query["cap"].ToString();
            ViewBag.DgUrl = "/TinhThanh/DiaGioi/";
            return View("~/Views/DanhMuc/_DiaGioi.cshtml", GetPhanQuyen());
        }

        [HttpPost]
        public Task<IActionResult> DiaGioi(string id, [FromBody] System.Text.Json.JsonElement thamSo) => DiaGioiApi.Goi(this, id, thamSo);
    }

    // Chuyển lệnh sang BE (dùng chung cho TinhThanh / TrangThaiTaiSan)
    internal static class DiaGioiApi
    {
        public static async Task<IActionResult> Goi<T>(BaseController<T> c, string id, System.Text.Json.JsonElement thamSo)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (id is not ("ds" or "luu" or "xoa" or "phuchoi" or "ls")) throw new Exception("Chức năng không hợp lệ.");
                var r = await c.PostAPIAsync("tinhthanh/dg-" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return c.Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return c.Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
