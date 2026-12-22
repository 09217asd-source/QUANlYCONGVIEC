using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.LaiLoDuAn;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace FE.Controllers.DUAN
{
    // 16/12/2026 — «Kế hoạch thực hiện dự án»: GET /KeHoachChiPhi/ThucHien?duAnId=&ve= (Views/DuAn/KeHoachChiPhi/ThucHien.cshtml, wwwroot/js/sb-kh-nguonluc.js)
    // POST /KeHoachChiPhi/ThucHienApi/{doc|lichsu|lap|luu|huy|trinh|duyet|tralai|taisan|nhansu|thucte} → BE api/kehoachchiphi/khnl-*. Quyền màn Kế hoạch chi phí; người chủ trì có quyền dự án mình (BE kiểm thật).
    public partial class KeHoachChiPhiController
    {
        private static readonly Dictionary<string, string> _apiThucHien = new(StringComparer.OrdinalIgnoreCase)
        {
            ["doc"] = "kehoachchiphi/khnl-doc",
            ["lichsu"] = "kehoachchiphi/khnl-lich-su",
            ["lap"] = "kehoachchiphi/khnl-lap",
            ["luu"] = "kehoachchiphi/khnl-luu",
            ["huy"] = "kehoachchiphi/khnl-huy",
            ["trinh"] = "kehoachchiphi/khnl-trinh",
            ["duyet"] = "kehoachchiphi/khnl-duyet",
            ["tralai"] = "kehoachchiphi/khnl-tra-lai",
            ["taisan"] = "kehoachchiphi/khnl-tai-san",
            ["nhansu"] = "kehoachchiphi/khnl-nhan-su",
            ["thucte"] = "kehoachchiphi/khnl-thuc-te",
        };

        [HttpGet]
        public IActionResult ThucHien(Guid? duAnId, string? ve)
        {
            if (duAnId == null || duAnId == Guid.Empty) return RedirectToAction("Index");
            var q = GetPhanQuyen();
            bool chuTri = LaChuTriDuAn(duAnId);
            if (!q.IsXem && !chuTri) return RedirectToAction("Index");
            ViewBag.DuAnId = duAnId.Value.ToString().ToUpperInvariant();
            ViewBag.DuocSua = QuyenChiPhiDuAn("CapNhat", q.IsCapNhat, duAnId) || ChuTriDuocSua().Contains(duAnId.Value);
            // chỉ nhận đường dẫn nội bộ
            ViewBag.VeUrl = !string.IsNullOrWhiteSpace(ve) && ve.StartsWith("/") && !ve.StartsWith("//") && ve.IndexOfAny(new[] { '\\', '"', '<', '>', '\'' }) < 0 ? ve : Url.Action("Index", "KeHoachChiPhi");
            return View("~/Views/DuAn/KeHoachChiPhi/ThucHien.cshtml");
        }

        [HttpPost]
        public async Task<IActionResult> ThucHienApi(string id)
        {
            object kq;
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_apiThucHien.TryGetValue(id, out var api)) throw new Exception("Chức năng không hợp lệ.");
                string nd;
                using (var sr = new StreamReader(Request.Body)) nd = await sr.ReadToEndAsync();
                var r = await PostAPIAsync(api, string.IsNullOrWhiteSpace(nd) ? new LaiLoDuAnRequest() : JsonConvert.DeserializeObject<LaiLoDuAnRequest>(nd) ?? new LaiLoDuAnRequest());
                var dl = r.Data?.ToString();
                kq = new { Success = r.Status, Message = r.Status ? "" : r.Message, Result = string.IsNullOrEmpty(dl) ? null : (object)new JRaw(dl) };
            }
            catch (Exception ex) { kq = new { Success = false, ex.Message, Result = (object?)null }; }
            return Content(JsonConvert.SerializeObject(kq), "application/json; charset=utf-8");
        }

        private static readonly HashSet<string> _tepThucHien = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa", "dinh-kem-luu", "dinh-kem-phuchoi", "dinh-kem-xoa" };

        /// <summary>Báo giá / hợp đồng thuê thiết bị của một dòng kế hoạch: kho tệp chung KT_DINHKEM, ép loại KHNLT; BE (DinhKemQuyen) xét quyền + dự án của dòng.</summary>
        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> ThucHienTep(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_tepThucHien.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string nd;
                using (var sr = new StreamReader(Request.Body)) nd = await sr.ReadToEndAsync();
                var o = JObject.Parse(string.IsNullOrWhiteSpace(nd) ? "{}" : nd);
                o["RefType"] = "KHNLT";
                var r = await PostAPIAsync("ketoan-tienich/" + id.ToLowerInvariant(), System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(o.ToString(Formatting.None)));
                var dl = r.Data?.ToString();
                return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(dl) ? null : (object)new JRaw(dl) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, ex.Message }); }
        }
    }
}
