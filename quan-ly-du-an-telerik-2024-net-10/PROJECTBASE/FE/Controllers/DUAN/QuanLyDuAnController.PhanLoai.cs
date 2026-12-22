using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 03/12/2026 — POST /QuanLyDuAn/LuuPhanLoai {DuAnId, Json:[{Ten, PhanLoai}]} → BE api/quanlyduan/luu-phan-loai (quyền cập nhật Quản lý dự án).
    // Gọi từ bộ nhập DMCN (site.js) ngay sau khi Lưu quy trình thành công.
    public partial class QuanLyDuAnController
    {
        [HttpPost]
        public async Task<IActionResult> LuuPhanLoai()
        {
            try
            {
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("quanlyduan/luu-phan-loai", thamSo);
                return Json(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = r.Data?.ToString() });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
