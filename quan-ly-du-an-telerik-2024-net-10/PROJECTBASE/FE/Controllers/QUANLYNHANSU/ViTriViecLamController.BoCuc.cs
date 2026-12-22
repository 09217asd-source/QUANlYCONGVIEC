using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // 07/12/2026 — /ViTriViecLam › tab «Bố cục giao diện» (wwwroot/js/sb-bocuc.js SBBoCuc.quanLy): mẫu bố cục + gán theo vị trí / chức vụ / loại NV /
    // phòng ban / chung + lịch sử, phục hồi. Quyền dùng chung màn «Vị trí việc làm & nhân sự»: đọc = Xem, ghi = Sửa (BE AttributePermission + SP kiểm lại).
    // Mẫu chỉ xếp lại cái người dùng ĐÃ có quyền — không cấp quyền (xem HomeController.BoCuc.cs).
    public partial class ViTriViecLamController
    {
        private static readonly HashSet<string> _bcDocTT = new(StringComparer.OrdinalIgnoreCase) { "DS", "LS", "XEMTHU" };
        private static readonly HashSet<string> _bcGhiTT = new(StringComparer.OrdinalIgnoreCase) { "LUU_MAU", "XOA_MAU", "GAN", "PHUCHOI" };

        [HttpPost]
        public async Task<IActionResult> BoCucApi(string id)
        {
            try
            {
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var vao = JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var tt = ((string?)vao["ThaoTac"] ?? "").Trim().ToUpperInvariant();
                var q = GetPhanQuyen();
                string duong;
                if (id == "doc" && _bcDocTT.Contains(tt))
                {
                    if (!(q?.IsXem ?? false)) throw new Exception("Bạn chưa có quyền xem «Vị trí việc làm».");
                    duong = "vitrivieclam/bocuc-doc";
                }
                else if (id == "ghi" && _bcGhiTT.Contains(tt))
                {
                    if (!(q?.IsCapNhat ?? false)) throw new Exception("Bạn chưa có quyền sửa «Vị trí việc làm» — mẫu bố cục chỉ người có quyền này đổi được.");
                    duong = "vitrivieclam/bocuc-ghi";
                }
                else throw new Exception("Chức năng không hợp lệ.");
                var json = vao["Json"] is JObject jo ? jo.ToString(Formatting.None) : ((string?)vao["Json"] ?? "{}");
                var r = await PostAPIAsync(duong, new { ThaoTac = tt, Json = json });
                var d = r.Data?.ToString();
                return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(d) ? null : (object)new JRaw(d) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
