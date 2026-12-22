using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 04/12/2026 — Đề xuất mua hàng trong phân hệ Kế toán (mẫu QuanLyTamUng): /KeToan/DeXuatMuaHang (+ /KeToan/QuanLyDeXuatMuaHang).
    // POST /KeToan/DxmhApi/{id} (JSON) → BE api/dexuat-muahang/{id}. Quyền phân hệ Kế toán: Xem / Thêm-Sửa / Duyệt (cả huỷ) / Xóa (admin toàn quyền; ceo theo vai trò từ 07/12).
    public partial class KeToanController
    {
        public IActionResult DeXuatMuaHang() => ManPhanHe("DeXuatMuaHang");
        public IActionResult QuanLyDeXuatMuaHang() => RedirectToAction(nameof(DeXuatMuaHang), new { sbph = "ketoan" });

        private static readonly HashSet<string> _dxmhXem = new(StringComparer.OrdinalIgnoreCase) { "danh-sach", "chi-tiet", "danh-muc" };

        [HttpPost]
        public async Task<IActionResult> DxmhApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_dxmhXem.Contains(id) && id is not ("luu" or "trang-thai" or "xoa")) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                var quanTri = FE.Helpers.Common.LaToanQuyen(GetUserName()); // 07/12: chỉ admin toàn quyền, ceo theo vai trò — khớp BE (BE nay tự kiểm quyền Kế toán)
                if (!quanTri && (q == null || !q.IsXem)) throw new Exception("Bạn chưa được cấp quyền phân hệ Kế toán.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                if (!quanTri)
                {
                    if (id == "luu" && !(q!.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền thêm/sửa đề xuất mua hàng.");
                    if (id == "xoa" && !q!.IsXoa) throw new Exception("Bạn không có quyền xóa đề xuất mua hàng.");
                    if (id == "trang-thai")
                    {
                        var hanh = thamSo.ValueKind == System.Text.Json.JsonValueKind.Object && thamSo.TryGetProperty("Hanh", out var h) ? h.GetString() ?? "" : "";
                        // 07/12: huỷ cũng cần DUYỆT (khớp BE QuyenTrangThaiDxmhAttribute — BE nay tự kiểm, không chỉ FE)
                        if (hanh is "duyet" or "tra-ve" or "huy") { if (!q!.IsDuyet) throw new Exception(hanh == "huy" ? "Bạn không có quyền huỷ đề xuất mua hàng (cần quyền Duyệt)." : "Bạn không có quyền duyệt đề xuất mua hàng."); }
                        else if (!(q!.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền cập nhật đề xuất mua hàng.");
                    }
                }
                var r = await PostAPIAsync("dexuat-muahang/" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new
                {
                    IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu)
                }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
