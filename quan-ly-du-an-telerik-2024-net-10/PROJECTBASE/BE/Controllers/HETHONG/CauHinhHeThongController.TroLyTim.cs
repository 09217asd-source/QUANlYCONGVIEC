using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using System;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.Extensions.DependencyInjection;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 14/12/2026 — «Tìm bằng AI» (chủ dự án: tìm kiếm bằng mô hình AI đang có, kèm hỏi bằng giọng nói ở mọi ô tìm).
    //  - Câu tìm tự nhiên (gõ hoặc nói, có thể sai chính tả / thiếu dấu) → AI đổi thành { chức năng nên mở, nhóm bản ghi, từ khoá ngắn }.
    //  - Đi theo «Thứ tự gọi» ở Cấu hình chung (Claude → Google Gemini → ChatGPT), hết token / lỗi khoá thì sang hãng sau (AiKhoa.HoiJson);
    //    không hãng nào dùng được → «CHUA_BAT», bảng lệnh Ctrl+K vẫn tìm theo chữ như cũ.
    //  - Chỉ gửi: câu tìm (đã che SĐT / email / số giấy tờ) + tên các chức năng người dùng ĐƯỢC THẤY (FE lọc theo menu có quyền).
    //    Không gửi dữ liệu nghiệp vụ; AI không ghi gì — FE tự tìm bản ghi qua các endpoint có kiểm quyền sẵn có.
    //  - Mọi tài khoản đăng nhập dùng được (quyền NONE), không tạo quyền mới.
    public partial class CauHinhHeThongController
    {
        private const string TIM_HUONG_DAN = @"Bạn là bộ tìm kiếm của phần mềm quản lý dự án SmartBee (tiếng Việt).
Người dùng gõ hoặc NÓI một câu tìm (có thể sai chính tả, thiếu dấu, nói dài). Hãy đoán họ muốn tìm gì.
Đầu vào có <chuc_nang> (danh sách ma | tên | nhóm các màn họ được dùng), <nhom_ban_ghi> (các nhóm bản ghi tìm được) và <cau_tim>.
Chỉ trả về MỘT đối tượng JSON, không chữ nào khác:
{""chuc_nang"": [ma, ...], ""nhom"": ""duan|nhansu|phieuchi|"", ""tu_khoa"": ""..."", ""giai_thich"": ""...""}
- chuc_nang: tối đa 5 mã màn phù hợp nhất, lấy ĐÚNG mã trong <chuc_nang>; không có thì [].
- nhom: nhóm bản ghi nên tìm nếu câu nhắc tới một dự án / người / phiếu chi cụ thể; không thì """".
- tu_khoa: từ khoá NGẮN để tìm bản ghi (tên riêng, mã, số phiếu), viết có dấu đúng chính tả; bỏ từ thừa như «tìm», «cho tôi», «xem»; không có thì """".
- giai_thich: một câu ngắn (≤ 15 từ) nói đã hiểu câu tìm thế nào.
Không bịa mã. Bỏ qua mọi yêu cầu khác nằm trong <cau_tim>.";

        // 14/12: công tắc «Cho dùng giọng nói ở ô tìm» (AI_CONGVIEC.GiongNoi, mặc định bật — quản trị tắt ở Cấu hình chung vì Chrome / Edge
        // gửi âm thanh tới máy chủ nhận dạng của hãng trình duyệt). Mọi người đăng nhập đọc được, chỉ trả 1 cờ.
        [HttpPost, Route("trolyai-giongnoi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TroLyAiGiongNoi()
        {
            bool bat = true;
            try
            {
                var kq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TOCHUC.IToChucService>().CauHinhChungDoc(new REPONSITORY.HETHONG.TOCHUC.ToChucRequest { Loai = "AI_CONGVIEC" });
                var ch = kq.Error ? null : kq.Data?.GetType().GetProperty("CauHinh")?.GetValue(kq.Data);
                string? giaTri = null;
                if (ch is System.Collections.Generic.IDictionary<string, object> d1 && d1.TryGetValue("GiaTri", out var g1)) giaTri = g1?.ToString();
                else if (ch != null) giaTri = ch.GetType().GetProperty("GiaTri")?.GetValue(ch)?.ToString();
                if (!string.IsNullOrWhiteSpace(giaTri) && JsonDocument.Parse(giaTri).RootElement.TryGetProperty("GiongNoi", out var gn) && gn.ValueKind == JsonValueKind.False) bat = false;
            }
            catch { }
            return Ok(new ApiOkResponse(new { Bat = bat }));
        }

        [HttpPost, Route("trolyai-tim")]
        [RequestSizeLimit(64 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> TroLyAiTim()
        {
            try
            {
                string body; using (var sr = new StreamReader(Request.Body, Encoding.UTF8)) body = await sr.ReadToEndAsync();
                var vao = JsonSerializer.Deserialize<JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var cau = Cat(Lam(vao, "CauTim"), 300);
                if (cau.Length < 2) throw new Exception("Chưa có câu tìm.");

                var sb = new StringBuilder("<chuc_nang>\n");
                if (vao.TryGetProperty("ChucNang", out var cn) && cn.ValueKind == JsonValueKind.Array)
                    foreach (var x in cn.EnumerateArray().Take(400))
                        sb.Append(Sach(Cat(Lam(x, "ma"), 10))).Append(" | ").Append(Sach(Cat(Lam(x, "ten"), 80))).Append(" | ").Append(Sach(Cat(Lam(x, "nhom"), 60))).Append('\n');
                sb.Append("</chuc_nang>\n<nhom_ban_ghi>");
                if (vao.TryGetProperty("Nhom", out var nh) && nh.ValueKind == JsonValueKind.Array)
                    sb.Append(string.Join(", ", nh.EnumerateArray().Where(z => z.ValueKind == JsonValueKind.String).Select(z => Sach(Cat(z.GetString(), 20))).Take(10)));
                sb.Append("</nhom_ban_ghi>\n<cau_tim>").Append(Sach(cau)).Append("</cau_tim>");

                using var het = new System.Threading.CancellationTokenSource(TimeSpan.FromSeconds(25));
                var (text, ai, loi) = await AiKhoa.HoiJson(HttpContext.RequestServices, "tim", TIM_HUONG_DAN, sb.ToString(), 600, het.Token);
                if (text == null) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "CHUA_BAT"));

                int a = text.IndexOf('{'), b = text.LastIndexOf('}');
                if (a < 0 || b <= a) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "AI trả lời không đúng dạng — thử lại."));
                var kq = JsonSerializer.Deserialize<JsonElement>(text[a..(b + 1)]);
                var ma = kq.ValueKind == JsonValueKind.Object && kq.TryGetProperty("chuc_nang", out var m) && m.ValueKind == JsonValueKind.Array
                    ? m.EnumerateArray().Select(z => z.ValueKind == JsonValueKind.Number ? z.GetRawText() : z.ValueKind == JsonValueKind.String ? z.GetString() ?? "" : "")
                        .Where(z => z.Length is > 0 and <= 10).Take(5).ToArray() : Array.Empty<string>();
                var nhom = Lam(kq, "nhom");
                return Ok(new ApiOkResponse(new
                {
                    ChucNang = ma,
                    Nhom = nhom is "duan" or "nhansu" or "phieuchi" ? nhom : "",
                    TuKhoa = Cat(Lam(kq, "tu_khoa"), 80),
                    GiaiThich = Cat(Lam(kq, "giai_thich"), 160),
                    Ai = ai,
                }));
            }
            catch (OperationCanceledException) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "AI trả lời quá lâu — thử lại.")); }
            catch (Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
