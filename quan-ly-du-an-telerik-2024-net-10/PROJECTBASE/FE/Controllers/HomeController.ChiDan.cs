using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 07/12/2026 — «Chỉ dẫn trực tiếp trên màn hình» (sb-chidan.js) + trợ lý Hỏi AI «thao tác hộ»: trả quyền HIỆU LỰC của CHÍNH người đăng nhập
    // (Xem / Thêm / Cập nhật / Xoá / Duyệt) với các mã quyền (ControllerName) được hỏi — dùng chung GetPhanQuyen (đã gồm vai trò, quyền riêng,
    // uỷ quyền «làm thay»), không tạo quyền mới, không đọc quyền người khác. Chỉ để ẨN bước / từ chối sớm ở FE; mọi thao tác ghi vẫn do BE kiểm thật.
    public partial class HomeController
    {
        [HttpGet]
        public IActionResult QuyenChiTiet(string ds)
        {
            var kq = new Dictionary<string, object>();
            foreach (var c in (ds ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                         .Select(x => x.ToLowerInvariant()).Distinct().Take(30))
            {
                if (!System.Text.RegularExpressions.Regex.IsMatch(c, "^[a-z0-9_]+controller$")) continue;
                var q = GetPhanQuyen(c);
                kq[c] = new { Xem = q?.IsXem == true, Them = q?.IsThem == true, CapNhat = q?.IsCapNhat == true, Xoa = q?.IsXoa == true, Duyet = q?.IsDuyet == true };
            }
            return Json(new { IsSuccess = true, Data = kq });
        }

        // 07/12/2026 — trợ lý «Hỏi AI» (mô hình Claude Haiku 5.5 ở BE: cauhinhhethong/trolyai-hoi). FE chỉ chuyển tiếp câu hỏi + danh sách chỉ dẫn
        // đã lọc quyền + đoạn tài liệu; BE chưa có khoá ANTHROPIC_API_KEY → Message «CHUA_BAT», sb-ai.js dùng luồng cũ (tài liệu hướng dẫn).
        [HttpPost]
        [RequestSizeLimit(256 * 1024)]
        public async Task<IActionResult> TroLyHoi()
        {
            try
            {
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("cauhinhhethong/trolyai-hoi", thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // 07/12/2026 Đợt 3 — NÓI để điểm danh: chỉ chuyển tiếp câu nói (đã nhận dạng trên trình duyệt) tới cauhinhhethong/trolyai-chamcong;
        // mô hình trả {tên như đã nói, trạng thái, giờ tăng ca} — sb-chamnhanh.js tự khớp tên với danh sách trên máy, hiện bảng xem trước để Xác nhận.
        [HttpPost]
        [RequestSizeLimit(32 * 1024)]
        public async Task<IActionResult> TroLyChamCong()
        {
            try
            {
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("cauhinhhethong/trolyai-chamcong", thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
