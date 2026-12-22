using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 06/12/2026 — NHẬP NHANH SẢN LƯỢNG của người quản lý cho người lao động (wwwroot/js/sb-sanluong-nhanh.js).
    // POST /ChamCongNhanVien/SanLuongNhanhApi/{ds|tinh|ghi} → BE api/chamcongnhanvien/sanluong-{lệnh}; quyền theo dự án xét ở SQL
    // (cùng quyền chấm công nhanh — fn_CL_CHAMNHANH_Quyen). Lối vào: nút «Nhập nhanh» ở /ChamCongNhanSuDuAn + link ?slnhanh=1.
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _sanLuongLenhFe = new(StringComparer.OrdinalIgnoreCase) { "duan", "ds", "mau", "tinh", "ghi", "gia", "pc-ds", "pc-tim", "pc-gan", "pc-bo", "pc-chep", "pc-ls", "pc-phuchoi", "ss-tong", "ss-ds", "ss-kiem", "ss-khacphuc", "ss-giaitrinh", "ss-molai", "quyen", "anh" };   // 07/12 đợt 2: «anh» ảnh minh chứng đóng dấu giờ + GPS gắn dòng chấm công

        [HttpPost]
        [RequestSizeLimit(4 * 1024 * 1024)]
        public async Task<IActionResult> SanLuongNhanhApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_sanLuongLenhFe.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var d = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                return ChamNhanhTra(await PostAPIAsync("chamcongnhanvien/sanluong-" + id.ToLowerInvariant(), d));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
