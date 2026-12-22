using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 07/12/2026 — tab «Hồ sơ» Xem dự án (sb-duan-xem.js): theo dõi giấy tờ (người thực hiện / hạn / trạng thái, hàng loạt, import, lịch sử + phục hồi)
    // + khối lượng lưu trữ theo địa bàn. POST /TheoDoiDuAn/HstdApi/{hstd-doc|hstd-ghi} → BE api/hosoduan/hstd-* (BE xét quyền dùng chung
    // Xem / Cập nhật «Hồ sơ dự án» hoặc «Theo dõi dự án» — không tạo quyền mới). SQL DOCUMENTS/DuAn/hoso_theodoi_khoiluong_07-12.sql
    public partial class TheoDoiDuAnController
    {
        [HttpPost]
        public async Task<IActionResult> HstdApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (id != "hstd-doc" && id != "hstd-ghi") throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("hosoduan/" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // Quyền ghi của người đang xem (để ẩn nút ghi khi không có quyền — BE vẫn kiểm thật)
        // 07/12: ?duAnId= → người được giao quản lý dự án đó (chủ trì / quyền phân công / quản lý chấm công — BE hosoduan/hstd-quanly) mặc định XEM
        [HttpGet]
        public async Task<IActionResult> HstdQuyen(string? duAnId)
        {
            bool xemQuyen = (GetPhanQuyen("hosoduancontroller")?.IsXem ?? false) || (GetPhanQuyen("theodoiduancontroller")?.IsXem ?? false)
                || (GetPhanQuyen("chamcongnhansuchinhlycontroller")?.IsXem ?? false), quanLy = false;
            if (!xemQuyen && Guid.TryParse(duAnId, out var da) && da != Guid.Empty)
            {
                try
                {
                    var r = await PostAPIAsync("hosoduan/hstd-quanly", new { ThaoTac = "QL", Json = Newtonsoft.Json.JsonConvert.SerializeObject(new { DuAnId = da }) });
                    var t = r.Status ? r.Data?.ToString() : null;
                    quanLy = !string.IsNullOrEmpty(t) && (Newtonsoft.Json.Linq.JObject.Parse(t).GetValue("QuanLy", StringComparison.OrdinalIgnoreCase)?.ToObject<bool>() ?? false);
                }
                catch { quanLy = false; }
            }
            return Json(new { IsSuccess = true, Data = new { QuanLy = quanLy, Sua = HstdSua(), Xem = xemQuyen || quanLy, Tien = HstdTien() } });
        }
        private bool HstdSua() => (GetPhanQuyen("hosoduancontroller")?.IsCapNhat ?? false) || (GetPhanQuyen("theodoiduancontroller")?.IsCapNhat ?? false)
            || (GetPhanQuyen("chamcongnhansuchinhlycontroller")?.IsCapNhat ?? false);
        private bool HstdTien() => (GetPhanQuyen("chamcongnhansuchinhlycontroller")?.IsXem ?? false) || (GetPhanQuyen("bangluongchinhlycontroller")?.IsXem ?? false)
            || (GetPhanQuyen("chiphiduancontroller")?.IsXem ?? false);
    }
}
