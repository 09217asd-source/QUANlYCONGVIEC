using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 06/12/2026 — Hộp «Có gì mới» (sb-capnhat.js): phiên bản mới + chức năng mới được phân quyền + hướng dẫn.
    // Cầu nối POST /Home/CnApi/{lay|daxem} → BE api/cauhinhhethong/capnhat-{id}. Mọi người dùng đăng nhập; BE chỉ đọc/ghi của chính mình.
    public partial class HomeController
    {
        private static readonly HashSet<string> _cnApi = new(StringComparer.OrdinalIgnoreCase) { "lay", "daxem" };
        // 06/12/2026 — Thông báo nhanh (sb-tbnhanh.js): POST /Home/TbnApi/{id} → BE api/cauhinhhethong/tbn-{id}; quyền gửi kiểm ở BE/SP.
        private static readonly HashSet<string> _tbnApi = new(StringComparer.OrdinalIgnoreCase) { "doi-tuong", "cua-toi", "da-doc", "da-gui", "thu-hoi", "gui", "quyen-lay", "quyen-luu" };

        [HttpPost]
        public Task<IActionResult> TbnApi(string id) => CauNoi(id, _tbnApi, "cauhinhhethong/tbn-");

        // 07/12/2026 — Xin cấp quyền (sb-xinquyen.js): POST /Home/XqApi/{chucnang|gui|danhsach|huy|xuly} → BE api/cauhinhhethong/xq-{id}.
        // Mọi người dùng đăng nhập xin / xem / huỷ của mình; danh sách chờ + duyệt chỉ admin (FE chặn trước, SP chặn lần nữa 52206).
        // Luôn theo TÀI KHOẢN THẬT (không «làm thay»): xin quyền cho chính mình, duyệt bằng chính admin.
        private static readonly HashSet<string> _xqApi = new(StringComparer.OrdinalIgnoreCase) { "chucnang", "gui", "danhsach", "huy", "xuly" };

        [HttpPost]
        public async Task<IActionResult> XqApi(string id)
        {
            HttpContext.Items["sb_khonglamthay"] = true;
            if (string.Equals(id, "xuly", StringComparison.OrdinalIgnoreCase) && !FE.Helpers.Common.LaToanQuyen(GetUserThat()?.UserName))
                return Json(new { IsSuccess = false, Message = "Chỉ tài khoản admin được duyệt yêu cầu cấp quyền." });
            var kq = await CauNoi(id, _xqApi, "cauhinhhethong/xq-");
            // duyệt xong → xoá bộ nhớ quyền + menu FE của người được cấp (lần mở trang kế tiếp đã có quyền)
            if (string.Equals(id, "xuly", StringComparison.OrdinalIgnoreCase) && kq is ContentResult c && !string.IsNullOrEmpty(c.Content))
                try { var j = Newtonsoft.Json.Linq.JObject.Parse(c.Content); if ((bool?)j["IsSuccess"] == true) foreach (var t in (j["Data"]?["TaiKhoan"] as Newtonsoft.Json.Linq.JArray) ?? new()) FE.Controllers.HETHONG.VaiTroController.XoaNhoQuyenFe(t["UserName"]?.ToString()); } catch { }
            return kq;
        }

        [HttpPost]
        public Task<IActionResult> CnApi(string id) => CauNoi(id, _cnApi, "cauhinhhethong/capnhat-");

        private async Task<IActionResult> CauNoi(string id, HashSet<string> choPhep, string tienTo)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !choPhep.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync(tienTo + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
