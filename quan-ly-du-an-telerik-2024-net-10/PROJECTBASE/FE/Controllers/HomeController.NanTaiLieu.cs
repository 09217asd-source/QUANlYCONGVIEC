using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    /* 06/12/2026 — CHỈNH SỬA & LƯU TỆP TÀI LIỆU (ảnh JPG/PNG, PDF nhiều trang) từ trình xem tệp chung (site.js sbNanTep → wwwroot/js/sb-nan-tep.js).
       Cầu nối tới BE api/uploadfile/nan-* (BE kiểm quyền: người tạo hồ sơ chứa tệp / CEO / người được uỷ quyền hồ sơ / quản trị).
       Không thêm controller, không thêm quyền: action trong HomeController (cùng nơi /Home/Download, /Home/XemTep). */
    public partial class HomeController
    {
        private async Task<IActionResult> CauNan(string duong, object thamSo)
        {
            try
            {
                var r = await PostAPIAsync("uploadfile/" + duong, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        private static string TepNan(string? file) => DuongTepBE(file ?? "") ?? "";
        // PostAPIAsync gửi bằng System.Text.Json → trả lại JsonElement (không gửi JObject của Newtonsoft); chuẩn hoá đường dẫn tệp như /Home/Download
        private static System.Text.Json.JsonElement ThanNan(System.Text.Json.JsonElement than)
        {
            var o = Newtonsoft.Json.Linq.JObject.Parse(than.GetRawText());
            o["File"] = TepNan((string?)o["File"]);
            using var d = System.Text.Json.JsonDocument.Parse(o.ToString(Newtonsoft.Json.Formatting.None));
            return d.RootElement.Clone();
        }

        [HttpPost] public Task<IActionResult> NanQuyen(string file) => CauNan("nan-quyen", new { File = TepNan(file) });
        [HttpPost] public Task<IActionResult> NanMo(string file) => CauNan("nan-mo", new { File = TepNan(file) });
        [HttpPost] public Task<IActionResult> NanGoc(string file, int trang) => CauNan("nan-goc", new { File = TepNan(file), Trang = trang });
        [HttpPost] public Task<IActionResult> NanXemTruoc([FromBody] System.Text.Json.JsonElement than) => CauNan("nan-xem-truoc", ThanNan(than));
        [HttpPost] public Task<IActionResult> NanLuu([FromBody] System.Text.Json.JsonElement than) => CauNan("nan-luu", ThanNan(than));
        [HttpPost] public Task<IActionResult> NanPhienBan(string file) => CauNan("nan-phien-ban", new { File = TepNan(file) });
        [HttpPost] public Task<IActionResult> NanPhucHoi(string file, int phienBan) => CauNan("nan-phuc-hoi", new { File = TepNan(file), PhienBan = phienBan });

        /// <summary>Ảnh một trang để kéo 4 góc (BE vẽ trang PDF / thu nhỏ ảnh, JPEG).</summary>
        [HttpGet]
        public Task<IActionResult> NanTrang(string file, int trang, CancellationToken huy) =>
            LuongBE("uploadfile/nan-trang?file=" + Uri.EscapeDataString(TepNan(file)) + "&trang=" + trang, null, huy);
    }
}
