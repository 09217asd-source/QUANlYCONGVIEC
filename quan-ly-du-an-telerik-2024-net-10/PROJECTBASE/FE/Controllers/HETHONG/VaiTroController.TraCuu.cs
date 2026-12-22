using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Linq;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.HETHONG
{
    // 03/12/2026 — POST /VaiTro/TraCuu/{danhmuc|nguoi|taikhoan|quyen} → BE api/vaitro/tracuu-* (quyền Xem trang Vai trò)
    public partial class VaiTroController
    {
        private static readonly HashSet<string> _traCuu = new(StringComparer.OrdinalIgnoreCase) { "macdinh", "macdinh-ghi", "danhmuc", "nguoi", "taikhoan", "quyen", "aicoquyen", "chepquyen", "chepquyen-phuchoi", "chepquyen-ls", "matran", "ganvaitro", "quyenrieng", "quyenrieng-luu", "quyenrieng-phuchoi", "rasoat", "rasoat-sua", "rasoat-phuchoi", "quyenrieng-ds", "nhomquyen-luu", "nhomquyen-phuchoi", "nhomquyen-ls", "mauvitri-ds", "mauvitri-ap", "sapxep-doc", "sapxep-luu", "sapxep-phuchoi", "sapxep-nhom", "trunglap", "nhommau", "luulo", "demtk", "taikhoan-ds", "nhatky", "sysmenu-ds" };   // 13/12 R4: + lịch sử thay đổi phân quyền, danh sách SYS_MENU (Xem)   // 13/12 R3: + danh sách tài khoản phân trang máy chủ (Xem)   // 13/12 R2: + lưu ma trận một lần (cần Cập nhật) + số TK theo vai trò
          // 09/12: + sắp xếp chức năng vào nhóm quyền (ghi chỉ admin) + phát hiện quyền trùng   // 07/12: + mẫu vị trí   // 07/12 lượt 4: + màn Phân quyền từng người (danh sách / vai trò chính + nhóm cộng dồn — ghi chỉ admin)   // 07/12: + rà soát / sửa nhóm quyền (chỉ ceo/admin)   // 07/12: + quyền riêng từng người (ghi: cần Cập nhật)   // 06/12: + thêm/bỏ người ở Sơ đồ phân quyền (cần Cập nhật)   // 06/12: + sao chép quyền (ghi: cần Cập nhật) + bảng quyền theo người
        [HttpPost]
        public async Task<IActionResult> TraCuu(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_traCuu.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                if (!(GetPhanQuyen()?.IsXem ?? false)) throw new Exception("Bạn chưa có quyền xem phân quyền.");
                if ((id.Equals("chepquyen", StringComparison.OrdinalIgnoreCase) || id.Equals("chepquyen-phuchoi", StringComparison.OrdinalIgnoreCase) || id.Equals("ganvaitro", StringComparison.OrdinalIgnoreCase) || id.StartsWith("quyenrieng-", StringComparison.OrdinalIgnoreCase) || id.StartsWith("rasoat-", StringComparison.OrdinalIgnoreCase) || id.Equals("macdinh-ghi", StringComparison.OrdinalIgnoreCase) || id.Equals("nhomquyen-luu", StringComparison.OrdinalIgnoreCase) || id.Equals("nhomquyen-phuchoi", StringComparison.OrdinalIgnoreCase) || id.Equals("mauvitri-ap", StringComparison.OrdinalIgnoreCase) || (id.StartsWith("sapxep-", StringComparison.OrdinalIgnoreCase) && !id.Equals("sapxep-doc", StringComparison.OrdinalIgnoreCase)) || id.Equals("nhommau", StringComparison.OrdinalIgnoreCase) || id.Equals("luulo", StringComparison.OrdinalIgnoreCase)) && !(GetPhanQuyen()?.IsCapNhat ?? false)) throw new Exception("Bạn chưa có quyền cập nhật phân quyền.");
                // 07/12/2026 chủ dự án: «chỉ có admin hoặc ceo mặc định được thực hiện thao tác phân quyền này» — xét tài khoản THẬT, không theo «làm thay»
                // 07/12/2026 lượt 4 chủ dự án: «admin thì được điều chỉnh lại toàn quyền hệ thống, bỏ quyền của ceo ra» → CHỈ admin ghi
                if ((id.StartsWith("quyenrieng-", StringComparison.OrdinalIgnoreCase) && !id.Equals("quyenrieng-ds", StringComparison.OrdinalIgnoreCase))
                    || id.StartsWith("rasoat-", StringComparison.OrdinalIgnoreCase) || id.Equals("macdinh-ghi", StringComparison.OrdinalIgnoreCase) || id.Equals("nhomquyen-luu", StringComparison.OrdinalIgnoreCase) || id.Equals("nhomquyen-phuchoi", StringComparison.OrdinalIgnoreCase) || id.Equals("mauvitri-ap", StringComparison.OrdinalIgnoreCase)
                    || (id.StartsWith("sapxep-", StringComparison.OrdinalIgnoreCase) && !id.Equals("sapxep-doc", StringComparison.OrdinalIgnoreCase)) || id.Equals("nhommau", StringComparison.OrdinalIgnoreCase))
                {
                    if (!LaQuanTriQuyenRieng(GetUserThat()?.UserName)) throw new Exception("Chỉ tài khoản admin được phân quyền từng người / sửa nhóm quyền.");
                    HttpContext.Items["sb_khonglamthay"] = true;   // BE nhận người gọi = tài khoản thật (SP chặn lần nữa: 52130/52140)
                }
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("vaitro/tracuu-" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                // 07/12/2026: đổi quyền riêng → xoá bộ nhớ quyền + menu FE của người bị đổi (lần mở trang kế tiếp đã đúng)
                if (r.Status && id.StartsWith("quyenrieng-", StringComparison.OrdinalIgnoreCase) && !string.IsNullOrEmpty(duLieu))
                    try { XoaNhoQuyenFe(Newtonsoft.Json.Linq.JObject.Parse(duLieu)["UserName"]?.ToString()); } catch { }
                // 07/12/2026: sửa nhóm quyền → xoá bộ nhớ quyền + menu FE của mọi người thuộc vai trò bị sửa
                if (r.Status && (id.StartsWith("rasoat-", StringComparison.OrdinalIgnoreCase) || id.Equals("macdinh-ghi", StringComparison.OrdinalIgnoreCase) || id.StartsWith("nhomquyen-", StringComparison.OrdinalIgnoreCase) || id.Equals("mauvitri-ap", StringComparison.OrdinalIgnoreCase)) && !string.IsNullOrEmpty(duLieu))
                    try { foreach (var t in (Newtonsoft.Json.Linq.JObject.Parse(duLieu)["TaiKhoan"] as Newtonsoft.Json.Linq.JArray) ?? new()) XoaNhoQuyenFe(t["UserName"]?.ToString()); } catch { }
                // 13/12/2026 R2: lưu ma trận quyền vai trò → menu + quyền mọi người đọc lại (như PostPhanQuyenVaiTro)
                if (r.Status && id.Equals("luulo", StringComparison.OrdinalIgnoreCase)) FE.Helpers.MenuTai.XoaNhoQuyenTatCa();
                // 09/12/2026: di dời chức năng vào nhóm quyền đổi cách gom menu của MỌI người → xoá toàn bộ bộ nhớ menu FE
                if (r.Status && id.StartsWith("sapxep-", StringComparison.OrdinalIgnoreCase) && !id.Equals("sapxep-doc", StringComparison.OrdinalIgnoreCase))
                    try { foreach (var k in System.Runtime.Caching.MemoryCache.Default.Select(x => x.Key).ToList()) if (k.IndexOf("_menu", StringComparison.OrdinalIgnoreCase) >= 0) System.Runtime.Caching.MemoryCache.Default.Remove(k); } catch { }
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        /// <summary>Phân quyền từng người / sửa nhóm quyền: chỉ tài khoản admin (07/12/2026 lượt 4 — trước đó ceo / admin)</summary>
        internal static bool LaQuanTriQuyenRieng(string? userName) => FE.Helpers.Common.LaToanQuyen(userName);

        /// <summary>Xoá bộ nhớ quyền + menu FE của một người (role, roleLT…, menu…) — như TaiKhoanController.UqXoaNhoFe</summary>
        internal static void XoaNhoQuyenFe(string? userName)   // 07/12: internal — dùng cả ở /Home/XqApi (duyệt xin quyền)
        {
            if (string.IsNullOrWhiteSpace(userName)) return;
            var u = userName.Trim();
            foreach (var k in System.Runtime.Caching.MemoryCache.Default.Select(x => x.Key).ToList())
            {
                if (!MODELS.COMMON.UserCacheKey.BelongsTo(k, u) && !k.StartsWith(u.ToLowerInvariant() + "_menu_", StringComparison.OrdinalIgnoreCase)) continue;
                if (k.Length <= u.Length + 1) continue;
                var duoi = k[(u.Length + 1)..];
                if (duoi.StartsWith("role", StringComparison.OrdinalIgnoreCase) || duoi.StartsWith("menu", StringComparison.OrdinalIgnoreCase)) System.Runtime.Caching.MemoryCache.Default.Remove(k);
            }
        }
    }
}
