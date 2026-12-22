using FE.Models;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.NGHIEPVU
{
    // 15/12/2026 — «Soạn báo cáo bằng AI» (nhóm Quản lý Việc, cạnh «Báo cáo nhanh»): soạn báo cáo / văn bản từ công việc đang xử lý theo mẫu
    // → sửa → lưu (lịch sử, phục hồi) → xuất Word / PDF → phát hành (chuông người nhận + gắn báo cáo dự án).
    // Quyền: SYS_MENU xulycongviec_soanbaocaocontroller (vai trò nền có sẵn) + xulycongviec_mausoanbaocaocontroller (quản lý mẫu); BE + SQL kiểm thật.
    // Lối vào: menu trái, QLCV Phân việc (nút «Soạn báo cáo»), dải «Việc của tôi còn», Báo cáo nhanh; chuông người nhận mở ?id=.
    // Đề xuất + quyết định chủ dự án: DOCUMENTS/CongViec/DeXuat_SoanBaoCao_AI_15-12.md
    public partial class XuLyCongViecController
    {
        private static readonly HashSet<string> _sbcLenh = new(StringComparer.OrdinalIgnoreCase)
        {
            "sbc-mau-ds", "sbc-mau-luu", "sbc-duan-tim", "sbc-nhan-tim", "sbc-gom", "sbc-tao", "sbc-luu", "sbc-ds", "sbc-ct",
            "sbc-ls", "sbc-ls-ct", "sbc-phuchoi", "sbc-xoa", "sbc-phathanh"
        };

        // người nhận bản đã phát hành mở bằng ?id= — SQL tự cho xem (chỉ đọc) dù không có dòng quyền
        public IActionResult SoanBaoCao(long? id)
            => (id.HasValue ? null : ChanTrangCon("xulycongviec_soanbaocaocontroller")) ?? View("~/Views/NghiepVu/XuLyCongViec/SoanBaoCao.cshtml");

        private async Task<System.Text.Json.JsonElement> SbcDocBody()
        {
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            return System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
        }

        private IActionResult SbcTra(ResponseData r)
        {
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
        }

        [HttpPost]
        [RequestSizeLimit(4 * 1024 * 1024)]
        public async Task<IActionResult> SoanBaoCaoApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_sbcLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                return SbcTra(await PostAPIAsync("quanlycongviec/soanbaocao-" + id.ToLowerInvariant(), await SbcDocBody()));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [HttpPost]
        [RequestSizeLimit(2 * 1024 * 1024)]
        public async Task<IActionResult> SoanBaoCaoAi()
        {
            try { return SbcTra(await PostAPIAsync("quanlycongviec/soanbaocao-ai", await SbcDocBody())); }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        /// <summary>Tải Word / PDF (GET để mở thẳng từ link / chuông).</summary>
        [HttpGet]
        public async Task<IActionResult> SoanBaoCaoXuat(long id, string dang = "docx")
        {
            try
            {
                var r = await PostAPIAsync("quanlycongviec/soanbaocao-xuat", new { Id = id, Dang = dang == "pdf" ? "pdf" : "docx" });
                if (!r.Status) throw new Exception(r.Message);
                var o = Newtonsoft.Json.Linq.JObject.Parse(r.Data?.ToString() ?? "{}");
                var ten = o["TenTep"]?.ToString() ?? "BaoCao.docx";
                var byt = Convert.FromBase64String(o["Data"]?.ToString() ?? "");
                return File(byt, dang == "pdf" ? "application/pdf" : "application/vnd.openxmlformats-officedocument.wordprocessingml.document", ten);
            }
            catch (Exception ex) { return Content("Không xuất được báo cáo: " + ex.Message, "text/plain; charset=utf-8"); }
        }
    }
}
