using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // Giai đoạn 3 (30/11/2026): Kỹ năng · Kỳ đánh giá · Tuyển dụng — thuộc phân hệ Nhân sự (quyền theo ThongTinNhanSu).
    // Proxy 1 cửa: JS gửi JSON tới /ThongTinNhanSu/G3Api/{id}, chuyển nguyên sang BE api/nhansu3/{route}.
    public partial class ThongTinNhanSuController
    {
        private static readonly Dictionary<string, (string Url, bool Ghi)> _g3 = new(StringComparer.OrdinalIgnoreCase)
        {
            ["kynang-danhmuc"] = ("nhansu3/kynang-danhmuc", false),
            ["kynang-danhmuc-luu"] = ("nhansu3/kynang-danhmuc-luu", true),
            ["kynang-matran"] = ("nhansu3/kynang-matran", false),
            ["kynang-luu"] = ("nhansu3/kynang-luu", true),
            ["ky-list"] = ("nhansu3/ky-list", false),
            ["ky-tinh"] = ("nhansu3/ky-tinh", false),   // Ghi=true kiểm quyền bên dưới
            ["ky-chot"] = ("nhansu3/ky-chot", true),
            ["td-dulieu"] = ("nhansu3/td-dulieu", false),
            ["td-dot-luu"] = ("nhansu3/td-dot-luu", true),
            ["td-uv-luu"] = ("nhansu3/td-uv-luu", true),
            ["td-uv-chuyen"] = ("nhansu3/td-uv-chuyen", true),
            ["td-uv-taonhansu"] = ("nhansu3/td-uv-taonhansu", true),
            ["ns-thongke"] = ("nhansu3/ns-thongke", false),   // 02/12/2026: thống kê + cảnh báo nhân sự ở máy chủ (sp_HR_NhanSu_ThongKe) — thay tải toàn bộ hồ sơ
            ["ns-tongquan"] = ("nhansu3/ns-tongquan", false),   // 06/12/2026: Tổng quan nhân sự theo tháng (sp_HR_NhanSu_TongQuan, chỉ đọc) — /ThongTinNhanSu/TongQuanNhanSu
            ["ns-macc-ds"] = ("nhansu3/ns-macc-ds", false),          // 11/12/2026: rà mã nhân sự ↔ mã chấm công (tab «Mã NS ↔ chấm công»)
            ["ns-macc-ls"] = ("nhansu3/ns-macc-ls", false),
            ["ns-macc-ap"] = ("nhansu3/ns-macc-ap", true),
            ["ns-macc-phuchoi"] = ("nhansu3/ns-macc-phuchoi", true),
            ["ns-macc-may-bo"] = ("nhansu3/ns-macc-may-bo", false),   // 11/12 chiều: bỏ gán mã máy — quyền «Quản lý chấm công» kiểm ở SP
            ["ns-macc-rb"] = ("nhansu3/ns-macc-rb", false),   // 11/12 tối: ràng buộc mã (kiểm / lịch sử / đổi nhóm, đuôi / mã máy theo khoảng) — quyền kiểm ở SP
        };
        private MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen Quyen3() => GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();

        public IActionResult KyNang() => View("~/Views/QuanLyNhanSu/GiaiDoan3/KyNang.cshtml", Quyen3());
        public IActionResult KyDanhGia() => View("~/Views/QuanLyNhanSu/GiaiDoan3/KyDanhGia.cshtml", Quyen3());
        public IActionResult TuyenDung() => View("~/Views/QuanLyNhanSu/GiaiDoan3/TuyenDung.cshtml", Quyen3());

        [HttpPost]
        public async Task<IActionResult> G3Api(string id)
        {
            object kq;
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_g3.TryGetValue(id, out var api)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = string.IsNullOrWhiteSpace(body) ? new Dictionary<string, object>() : (System.Text.Json.JsonSerializer.Deserialize<Dictionary<string, object>>(body) ?? new());
                var q = Quyen3();
                bool ghi = api.Ghi || (id.Equals("ky-tinh", StringComparison.OrdinalIgnoreCase) && thamSo.TryGetValue("Ghi", out var g) && g?.ToString()?.ToLowerInvariant() == "true");
                if (ghi && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn chỉ có quyền xem chức năng này.");
                var response = await PostAPIAsync(api.Url, thamSo);
                var duLieu = response.Data?.ToString();
                // 12/12/2026 P1-5 (tab con «Chi phí nhân sự» = SYS_MENU thongtinnhansu_tongquannhansu_chiphicontroller): không có quyền tab → bỏ mọi số chi phí
                // khỏi dữ liệu trả về (không chỉ ẩn trên giao diện) — khoá ChiPhi / TongChiPhi / Chi / ChiNS0x / ChiKHAC ở mọi cấp
                if (id.Equals("ns-tongquan", StringComparison.OrdinalIgnoreCase) && !string.IsNullOrEmpty(duLieu)
                    && !FE.Helpers.Common.CoTab(User?.Identity?.Name, "thongtinnhansu_tongquannhansu_chiphicontroller"))
                {
                    var goc = JToken.Parse(duLieu);
                    if (goc is JContainer jc) foreach (var pr in jc.Descendants().OfType<JProperty>().Where(x => System.Text.RegularExpressions.Regex.IsMatch(x.Name, "^(Tong)?Chi(Phi|KHAC|Khac|NS\\d\\d)?$")).ToList()) pr.Remove();
                    duLieu = goc.ToString(Formatting.None);
                }
                kq = new { IsSuccess = response.Status, Message = response.Status ? "" : response.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new JRaw(duLieu) };
            }
            catch (Exception ex) { kq = new { IsSuccess = false, Message = ex.Message, Data = (object?)null }; }
            return Content(JsonConvert.SerializeObject(kq), "application/json; charset=utf-8");
        }
    }
}
