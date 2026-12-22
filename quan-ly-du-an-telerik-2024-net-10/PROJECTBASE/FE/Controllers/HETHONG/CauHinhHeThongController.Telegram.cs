using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace FE.Controllers.QuanLyHeThong
{
    // 13/12/2026 — ĐỒNG BỘ THÔNG BÁO CÁ NHÂN SANG TELEGRAM 1-1 (DOCUMENTS/ClaudeMemory/telegram-thongbao-1312.md)
    //  POST /CauHinhHeThong/TelegramApi/{cauhinh-doc|cauhinh-luu|dangnhap|dangxuat|thulai|lienket|nguoinhan|tudongbo|xoa|guibu|danhba} → BE api/cauhinhhethong/telegram-*
    //  Quyền kiểm ở BE: cấu hình = admin / ceo / chức năng SYS_MENU «cauhinhhethong_telegramcontroller»; mọi lệnh chỉ quản trị (người nhận do quản trị quản lý).
    public partial class CauHinhHeThongController
    {
        private static readonly string[] _tgLenh = { "cauhinh-doc", "cauhinh-luu", "dangnhap", "dangxuat", "thulai", "lienket", "nguoinhan", "tudongbo", "xoa", "guibu", "danhba" };

        [HttpPost]
        [RequestSizeLimit(64 * 1024)]
        public async Task<IActionResult> TelegramApi(string id)
        {
            try
            {
                if (string.IsNullOrEmpty(id) || !_tgLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("cauhinhhethong/telegram-" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
