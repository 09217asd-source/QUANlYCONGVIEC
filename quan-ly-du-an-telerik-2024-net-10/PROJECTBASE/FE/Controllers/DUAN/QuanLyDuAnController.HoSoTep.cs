using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 05/12/2026 — Hồ sơ chung › «Tất cả tệp»: xem / tải tệp lưu trong DB (Kho tài liệu, đính kèm dùng chung KT_DINHKEM, quyết định nhân sự, chứng từ lương tải lên)
    // GET /QuanLyDuAn/TepDb?nguon=KHO|KTDK|QDNS|CHITRA&id=...[&tai=1] → BE api/quanlyduan/tep-db (BE kiểm quyền xem nguồn như khi liệt kê).
    // tai=1: tải về (attachment); không có: mở trong trình duyệt (inline — ảnh, PDF xem được ngay).
    public partial class QuanLyDuAnController
    {
        [HttpGet]
        public async Task<IActionResult> TepDb(string nguon, Guid id, string? tai = null)
        {
            try
            {
                var taiVe = tai is "1" or "true" or "True";
                var r = await PostAPIAsync("quanlyduan/tep-db", new { Nguon = nguon, Id = id, Tai = taiVe });
                if (!r.Status || r.Data == null) return Content(r.Message ?? "Không tải được tệp.", "text/plain; charset=utf-8");
                var d = Newtonsoft.Json.Linq.JObject.Parse(r.Data.ToString()!);
                var ten = (string?)d["TenFile"] ?? "tep";
                var loai = (string?)d["LoaiFile"] ?? "application/octet-stream";
                var b = Convert.FromBase64String((string?)d["NoiDungBase64"] ?? "");
                if (taiVe) return File(b, loai, ten);   // tai=1 → tải về
                Response.Headers["Content-Disposition"] = "inline; filename*=UTF-8''" + Uri.EscapeDataString(ten);
                return File(b, loai);
            }
            catch (Exception ex) { return Content("Không tải được tệp: " + ex.Message, "text/plain; charset=utf-8"); }
        }

        // 05/12/2026 — Gắn một tệp vào nhiều đối tượng (HT_HOSO_LIENKET, phase33). BE kiểm quyền thêm/cập nhật Hồ sơ dự án hoặc Dự án + quyền xem tệp gốc.
        private async Task<IActionResult> CauNoiHoSo(string duong, object thamSo)
        {
            try
            {
                var r = await PostAPIAsync("quanlyduan/" + duong, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        [HttpPost] public Task<IActionResult> TepTimDoiTuong(string loai, string? q) => CauNoiHoSo("tep-tim-doi-tuong", new { Loai = loai, TuKhoa = q });
        [HttpPost] public Task<IActionResult> TepGan([FromBody] System.Text.Json.JsonElement thamSo) => CauNoiHoSo("tep-gan", thamSo);
        [HttpPost] public Task<IActionResult> TepBoGan(Guid id) => CauNoiHoSo("tep-bo-gan", new { Id = id });
        // 05/12/2026 — phase33e: loại bổ sung của dự án (nhiều loại → hồ sơ mẫu theo mọi loại)
        [HttpPost] public Task<IActionResult> DuAnLoai(Guid duAnId) => CauNoiHoSo("duan-loai", new { DuAnId = duAnId });
        [HttpPost] public Task<IActionResult> DuAnLoaiLuu([FromBody] System.Text.Json.JsonElement thamSo) => CauNoiHoSo("duan-loai-luu", thamSo);
        [HttpPost] public Task<IActionResult> TepLienKet(Guid id) => CauNoiHoSo("tep-lien-ket", new { Id = id });
        [HttpPost] public Task<IActionResult> TepNhacXem(Guid id) => CauNoiHoSo("tep-nhac-xem", new { Id = id });   // 06/12: nhắc người nhận chưa xem
        [HttpPost] public Task<IActionResult> TepDaXem(Guid id, string kieu) => CauNoiHoSo("tep-da-xem", new { Id = id, Kieu = kieu == "TAI" ? "TAI" : "XEM" });   // 06/12: lượt xem / tải tệp được chia sẻ
        [HttpPost] public Task<IActionResult> TepDsChiaSe() => CauNoiHoSo("tep-ds-chia-se", new { });   // 06/12: danh sách lượt chia sẻ còn hiệu lực (xuất Excel)
        [HttpPost] public Task<IActionResult> TepLichSuChiaSe(Guid id) => CauNoiHoSo("tep-lich-su-chia-se", new { Id = id });   // 06/12: lịch sử chia sẻ đã thu hồi   // tệp đang gắn / chia sẻ ở đâu (thu hồi)
        // 05/12/2026 — xoá mềm hồ sơ (thùng rác) / phục hồi: chỉ CEO hoặc người được CEO uỷ quyền (BE kiểm)
        [HttpPost] public Task<IActionResult> TepXoa([FromBody] System.Text.Json.JsonElement thamSo) => CauNoiHoSo("tep-xoa", thamSo);
        // 06/12/2026 — HUỶ VĨNH VIỄN (chỉ tài khoản ceo — BE kiểm): BE xoá dòng + tệp ở wwwroot BE; tệp nằm ở wwwroot FE («uploads/…», vd ảnh CCCD) FE xoá tại đây
        [HttpPost]
        public async Task<IActionResult> TepXoaVinhVien([FromBody] System.Text.Json.JsonElement thamSo)
        {
            try
            {
                var r = await PostAPIAsync("quanlyduan/tep-xoa-vinh-vien", thamSo);
                var duLieu = r.Data?.ToString();
                if (r.Status && !string.IsNullOrEmpty(duLieu))
                {
                    var env = HttpContext.RequestServices.GetService(typeof(Microsoft.AspNetCore.Hosting.IWebHostEnvironment)) as Microsoft.AspNetCore.Hosting.IWebHostEnvironment;
                    var goc = env?.WebRootPath;
                    var ds = Newtonsoft.Json.Linq.JObject.Parse(duLieu)["TepFE"] as Newtonsoft.Json.Linq.JArray;
                    if (!string.IsNullOrWhiteSpace(goc) && ds != null)
                    {
                        var goc0 = System.IO.Path.GetFullPath(goc).TrimEnd(System.IO.Path.DirectorySeparatorChar) + System.IO.Path.DirectorySeparatorChar;
                        foreach (var x in ds)
                        {
                            var u = ((string?)x ?? "").Replace('\\', '/').TrimStart('~').TrimStart('/');
                            if (!u.StartsWith("uploads/", StringComparison.OrdinalIgnoreCase) || u.Contains("..")) continue;
                            var f = System.IO.Path.GetFullPath(System.IO.Path.Combine(goc0, u.Replace('/', System.IO.Path.DirectorySeparatorChar)));
                            try { if (f.StartsWith(goc0, StringComparison.OrdinalIgnoreCase) && System.IO.File.Exists(f)) System.IO.File.Delete(f); } catch { }
                        }
                    }
                }
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        [HttpPost] public Task<IActionResult> TepPhucHoi(Guid id) => CauNoiHoSo("tep-phuc-hoi", new { Id = id });
        // 06/12/2026 — phục hồi tệp đã xoá ngay ở màn gốc (khối đính kèm chung UploadFileBase)
        [HttpPost] public Task<IActionResult> TepDaXoaTheo(Guid id) => CauNoiHoSo("tep-daxoa-theo", new { Id = id });
        [HttpPost] public Task<IActionResult> TepPhucHoiGoc(Guid id) => CauNoiHoSo("tep-phuc-hoi-goc", new { Id = id });
    }
}
