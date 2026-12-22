using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using FE.Models;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    // 06/12/2026 — Phân công nhanh ngay trên danh sách dự án (không mở popup).
    // Đọc danh sách nhân sự đã phân công của một dự án (cùng API popup Sửa: DA_PHANCONGDUAN_GETBYPOST);
    // lưu dùng lại action Post sẵn có (DuAnId + PhanCongNhanSu). Cùng quyền màn Phân công dự án — không tạo quyền mới.
    public partial class PhanCongDuAnController
    {
        // 06/12/2026 — phân quyền phân công theo dự án + lịch sử: POST /PhanCongDuAn/PhanCongApi/{lệnh} → BE phancongduan/phancong-{lệnh}
        private static readonly HashSet<string> _pcLenh = new(StringComparer.OrdinalIgnoreCase) { "quyen", "ls", "q-ds", "tk", "q-cap", "q-thu", "batbuoc", "bando", "nsinfo", "thanhphan" };   // 09/12: thanhphan = đếm đủ thành phần lao động (chỉ đọc)

        [HttpPost]
        public async Task<IActionResult> PhanCongApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_pcLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                ResponseData r = await PostAPIAsync("phancongduan/phancong-" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [HttpGet]
        public JsonResult PhanCongNhanh(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DA_PHANCONGDUAN_GETBYPOST, new { Id = id });
                if (!response.Status || response.Data == null)
                    return Json(new { IsSuccess = false, Message = response.Message ?? "Không đọc được dự án" });
                var obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString()) ?? new PostQuanLyDuAnRequest();
                return Json(new { IsSuccess = true, Data = obj.PhanCongNhanSuCombobox ?? new List<MODELCombobox>() });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi đọc phân công: " + ex.Message });
            }
        }
    }
}
