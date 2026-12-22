using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QuanLyHeThong
{
    // 03/12/2026 — POST /CauHinhHeThong/ChungApi/{doc|luu} → BE api/cauhinhhethong/chung-* (tab Cấu hình chung)
    public partial class CauHinhHeThongController
    {
        [HttpPost]
        public async Task<IActionResult> ChungApi(string id)
        {
            try
            {
                if (id != "doc" && id != "luu" && id != "chuachi" && id != "dv") throw new Exception("Chức năng không hợp lệ.");   // chuachi: gửi ngay tổng hợp chưa chi (BE chỉ cho ceo)
                var q = GetPhanQuyen();
                if (id == "doc" || id == "dv" ? !(q?.IsXem ?? false) : !(q?.IsCapNhat ?? false)) throw new Exception(id == "doc" ? "Bạn chưa có quyền xem cấu hình." : "Bạn chưa có quyền cập nhật cấu hình.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("cauhinhhethong/chung-" + id, thamSo);
                // 12/12 tối: vừa lưu số ngày màu ngày lễ (THEME_NGAYLE) → bỏ bộ nhớ 10 phút, trang kế tiếp đọc số mới
                if (id == "luu" && r.Status && thamSo.ValueKind == System.Text.Json.JsonValueKind.Object && thamSo.TryGetProperty("Loai", out var lo) && lo.ValueKind == System.Text.Json.JsonValueKind.String && lo.GetString() == FE.Helpers.Common.KHOA_NGAYLE) FE.Helpers.Common.NgayLeKhoangXoa();
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
