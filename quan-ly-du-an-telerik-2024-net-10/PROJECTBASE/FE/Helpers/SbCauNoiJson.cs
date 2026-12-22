using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Helpers
{
    // 06/12/2026 — Dùng chung cho các cầu nối FE → BE «cổng JSON» (Giao nhận xe / Mua & giao thiết bị / Theo dõi thu / Việc chốt cuối tháng):
    // đọc body JSON thô, đóng gói kết quả BE về dạng { IsSuccess, Message, Data } (Data giữ nguyên JSON, không đổi kiểu số/ngày).
    public static class SbCauNoiJson
    {
        public static async Task<Newtonsoft.Json.Linq.JObject> DocBody(HttpRequest req)
        {
            string body; using (var sr = new StreamReader(req.Body)) body = await sr.ReadToEndAsync();
            try { return Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body); }
            catch { return new Newtonsoft.Json.Linq.JObject(); }
        }

        public static System.Text.Json.JsonElement ThanhJson(Newtonsoft.Json.Linq.JObject o) =>
            System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(o.ToString(Newtonsoft.Json.Formatting.None));

        public static ContentResult Tra(bool ok, string? message, object? data)
        {
            var duLieu = data?.ToString();
            return new ContentResult
            {
                ContentType = "application/json; charset=utf-8",
                Content = Newtonsoft.Json.JsonConvert.SerializeObject(new
                {
                    IsSuccess = ok, Message = ok ? "" : message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu)
                })
            };
        }

        public static JsonResult Loi(string message) => new JsonResult(new { IsSuccess = false, Message = message });
    }
}
