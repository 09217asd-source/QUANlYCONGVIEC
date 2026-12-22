using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 16/12/2026 — chủ dự án «bổ sung chức năng mới trình bày lại Nhân sự và Phân bổ, không ảnh hưởng chức năng / dữ liệu cũ»:
    //  /NhanSuDuAn/NhanSuMoi = «Nhân sự (New)» · /NhanSuDuAn/PhanBoMoi = «Phân bổ (New)» — cùng view + wwwroot/js/sb-phanviec-nhom.js.
    //  POST /NhanSuDuAn/PhanViecNhomApi/{lệnh} → BE NhanSuDuAn/pvnhom-{xem|ghi}-{lệnh}. Lưu giao việc / người: PhanBoApi, NhanLucApi sẵn có.
    public partial class NhanSuDuAnController
    {
        private static readonly HashSet<string> _pvNhomXem = new(StringComparer.OrdinalIgnoreCase) { "duan", "xem", "ls" };
        private static readonly HashSet<string> _pvNhomGhi = new(StringComparer.OrdinalIgnoreCase) { "nhom-luu", "viec-luu", "phuchoi" };

        private IActionResult ManPhanViecNhom(string tab, string ma)
        {
            var chan = ChanTrangCon(ma);
            if (chan != null) return chan;
            ViewBag.PvTab = tab;
            return View("~/Views/NhanSuDuAn/PhanViecNhom.cshtml", GetPhanQuyen());
        }
        public IActionResult NhanSuMoi() => ManPhanViecNhom("nguoi", "nhansuchinhly_nhansumoicontroller");
        public IActionResult PhanBoMoi() => ManPhanViecNhom("viec", "nhansuchinhly_phanbomoicontroller");

        [HttpPost]
        public async Task<IActionResult> PhanViecNhomApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                var loai = _pvNhomXem.Contains(id) ? "xem" : _pvNhomGhi.Contains(id) ? "ghi" : throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                var r = await PostAPIAsync($"NhanSuDuAn/pvnhom-{loai}-{id}", thamSo);
                var duLieu = r.Data?.ToString();
                Response.Headers["Cache-Control"] = "no-store";
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
