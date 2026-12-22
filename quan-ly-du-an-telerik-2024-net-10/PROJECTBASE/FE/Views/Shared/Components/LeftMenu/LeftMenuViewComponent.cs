using FE.Helpers;
using Microsoft.AspNetCore.Mvc;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.VAITRO.Dtos;
using Newtonsoft.Json;

namespace PROJECTBASE.Views.Shared.Components.LeftMenu
{
    public class LeftMenuViewComponent : ViewComponent
    {
        ICacheService _cacheService;

        public LeftMenuViewComponent()
        {
            _cacheService = new InMemoryCache();
        }

        public IViewComponentResult Invoke()
        {
            var userName = HttpContext.User.Identity?.Name?.Trim();
            var model = new LeftMenuViewModel
            {
                IsAdministrator = FE.Helpers.Common.LaToanQuyen(userName)   // 12/12/2026: admin hoặc «Toàn quyền như admin»
                                // 12/12/2026 P0-3: bỏ viết cứng «hieutc» → người được admin phân quyền Sửa «Menu & chức năng» (menucontroller, xét bên dưới)
                                // 07/12/2026: bỏ ceo (toàn quyền hệ thống chỉ admin) — trước đó: || FE.Helpers.Common.LaCeo(userName)
            };

            if (string.IsNullOrWhiteSpace(userName))
            {
                return View("Default", model);
            }

            var cacheKey = userName.ToLowerInvariant();
            // 03/12/2026: bộ đệm hết hạn thì tự nạp lại / dùng bản dự phòng (FE.Helpers.MenuTai) — menu không còn bị trống
            var cachedMenu = FE.Helpers.MenuTai.Doc(cacheKey, "menu");
            var cachedHeaders = FE.Helpers.MenuTai.Doc(cacheKey, "grouprole");

            if (!string.IsNullOrWhiteSpace(cachedMenu))
            {
                model.MenuItems = JsonConvert.DeserializeObject<List<MODELMenu>>(cachedMenu)?
                    .Where(item => item != null && item.IsShowMenu)
                    .OrderBy(item => item.Sort)
                    .ToList() ?? new List<MODELMenu>();
            }

            if (!string.IsNullOrWhiteSpace(cachedHeaders))
            {
                model.MenuHeaders = JsonConvert.DeserializeObject<List<MODELNhomQuyen>>(cachedHeaders)?
                    .Where(header => header != null)
                    .OrderBy(header => header.Sort)
                    .ToList() ?? new List<MODELNhomQuyen>();
            }

            var cachedRole = _cacheService.Get<string>($"{cacheKey}_role");
            // 12/12/2026 P0-3: người quản trị menu (quyền Sửa «Menu & chức năng», admin cấp ở /VaiTro — PROD hiện chỉ hieutc) thấy menu như admin
            if (!model.IsAdministrator && !string.IsNullOrWhiteSpace(cachedRole))
            {
                try
                {
                    model.IsAdministrator = (JsonConvert.DeserializeObject<List<MODELPhanQuyen>>(cachedRole) ?? new())
                        .Any(x => x?.ControllerName != null && x.ControllerName.Equals("menucontroller", StringComparison.OrdinalIgnoreCase) && x.IsCapNhat);
                }
                catch { }
            }

            // 07/12/2026 — «menu trái không ẩn được chức năng khi phân quyền»: danh mục vẫn giữ quyền Xem cho mọi người vì API đọc
            // (ô chọn) dùng chung (go_quyen_quantri_danhmuc_hethong_07-12.sql) → menu (chỉ xét Xem) vẫn hiện cả nhóm Danh mục.
            // Nay: mục thuộc nhóm «Danh mục…» (và nhóm con) chỉ hiện khi có Thêm / Sửa / Xoá màn đó = người quản lý danh mục; chỉ Xem thì
            // dùng qua ô chọn («＋ Thêm» trong ô chọn), không chiếm menu. Không đổi quyền, BE vẫn kiểm. Chưa nạp quyền → giữ như cũ.
            if (!model.IsAdministrator && !string.IsNullOrWhiteSpace(cachedRole) && model.MenuItems.Count > 0)
            {
                try
                {
                    var quanLy = (JsonConvert.DeserializeObject<List<MODELPhanQuyen>>(cachedRole) ?? new())
                        .Where(x => x?.ControllerName != null && (x.IsThem || x.IsCapNhat || x.IsXoa))
                        .Select(x => x.ControllerName.Trim()).ToHashSet(StringComparer.OrdinalIgnoreCase);
                    var nhomDm = model.MenuHeaders.Where(h => (h.TenGoi ?? "").Trim().StartsWith("Danh mục", StringComparison.OrdinalIgnoreCase)).Select(h => h.Id).ToHashSet();
                    foreach (var h in model.MenuHeaders) if (h.ParentId != null && nhomDm.Contains(h.ParentId.Value)) nhomDm.Add(h.Id);
                    model.MenuItems = model.MenuItems.Where(m => !nhomDm.Contains(m.NhomQuyenId) || quanLy.Contains((m.ControllerName ?? "").Trim())).ToList();
                }
                catch { /* quyền đọc lỗi: giữ menu như cũ */ }
            }
            // 07/12/2026 — «chức năng nào cùng tính chất thì cho vào cùng một view theo tab và cho phân quyền từng tab»: các màn cùng một nhóm tab
            // (Helpers/NhomTab.cs) trong CÙNG một nhóm menu gộp thành MỘT mục = màn đầu tiên (theo thứ tự tab) người dùng được xem, đổi tên theo nhóm.
            // Màn đó tự vẽ thanh tab gồm các màn cùng nhóm có quyền Xem (site.js sbTabNhom). Chỉ đổi cách hiện menu, quyền giữ nguyên.
            try
            {
                // 08/12/2026 — «khôi phục các chức năng trong nhóm menu Tài chính»: nhóm menu Tài chính (và nhóm con)
                // KHÔNG gộp tab ở menu trái — mỗi chức năng Tài chính (Tạm ứng, Thanh toán TƯ, Đề nghị TT, Thu, Chi,
                // Chứng từ, Theo dõi thu…) hiện thành một mục riêng như trước. Thanh tab trong màn vẫn giữ (site.js).
                var nhomTC = model.MenuHeaders.Where(h => (h.TenGoi ?? "").Trim().Equals("Tài chính", StringComparison.OrdinalIgnoreCase)).Select(h => h.Id).ToHashSet();
                foreach (var h in model.MenuHeaders) if (h.ParentId != null && nhomTC.Contains(h.ParentId.Value)) nhomTC.Add(h.Id);
                var daGop = new List<object>();   // 15/12/2026: mục bị gộp (đã lọc quyền) — bảng tìm Ctrl+K vẫn tìm / mở được, menu không hiện lại
                foreach (var nhom in FE.Helpers.NhomTab.DanhSach)
                {
                    var thuTu = nhom.Tabs.Select(t => FE.Helpers.NhomTab.Chuan(t.Url)).ToList();
                    // 11/12: SYS_MENU «Hồ sơ dự án» Action = khohoso (lối vào kho hồ sơ có hạn) vẫn tính là /HoSoDuAn/Index để gộp với «Hồ sơ mẫu» như cũ
                    int Vt(MODELMenu m) => thuTu.IndexOf(FE.Helpers.NhomTab.Chuan("/" + m.Controller + "/"
                        + (string.Equals(m.Action, "khohoso", StringComparison.OrdinalIgnoreCase) ? "index" : m.Action)));
                    foreach (var cum in model.MenuItems.Where(m => Vt(m) >= 0 && !nhomTC.Contains(m.NhomQuyenId)).GroupBy(m => m.NhomQuyenId).Where(g => g.Count() > 1).ToList())
                    {
                        var giu = cum.OrderBy(Vt).First();
                        giu.Sort = cum.Min(m => m.Sort);
                        giu.TenGoi = nhom.Ten;
                        var bo = cum.Where(m => !ReferenceEquals(m, giu)).ToHashSet();
                        foreach (var t in nhom.Tabs.Where(t => bo.Any(m => FE.Helpers.NhomTab.Chuan("/" + m.Controller + "/" + m.Action) == FE.Helpers.NhomTab.Chuan(t.Url))))
                            daGop.Add(new { ten = t.Ten == "" ? bo.First(m => FE.Helpers.NhomTab.Chuan("/" + m.Controller + "/" + m.Action) == FE.Helpers.NhomTab.Chuan(t.Url)).TenGoi : t.Ten, href = FE.Helpers.NhomTab.Chuan(t.Url), icon = t.Icon == "" ? "" : "fa-" + t.Icon, nhom = nhom.Ten });
                        model.MenuItems = model.MenuItems.Where(m => !bo.Contains(m)).OrderBy(m => m.Sort).ToList();
                    }
                }
                ViewBag.DaGop = System.Text.Json.JsonSerializer.Serialize(daGop);
            }
            catch { /* lỗi gộp: giữ menu như cũ */ }

            ViewBag.ThemCongViec =!string.IsNullOrWhiteSpace(cachedRole)
                && JsonConvert.DeserializeObject<List<MODELPhanQuyen>>(cachedRole).Any(x => x.ControllerName == "quanlycongvieccontroller" && x.IsThem);

            // 08/12/2026 (A2) — người CHỦ TRÌ dự án (không có XEM hệ thống → BE không cấp menu «Quản lý dự án») vẫn cần lối vào màn.
            // Hiện MỘT mục đứng riêng «Quản lý dự án» (Default.cshtml) khi: là chủ trì ≥1 dự án VÀ menu chưa có sẵn mục này (người có XEM đã có).
            try
            {
                bool daCoMuc = model.MenuItems.Any(m => string.Equals(m.Controller, "QuanLyDuAn", StringComparison.OrdinalIgnoreCase)
                    && string.Equals(m.Action, "Index", StringComparison.OrdinalIgnoreCase));
                ViewBag.ChuTriDuAn = !model.IsAdministrator && !daCoMuc && VaoDanhSachTheoVaiTro(cacheKey);
            }
            catch { ViewBag.ChuTriDuAn = false; }

            return View("Default", model);
        }

        /// <summary>
        /// 08/12/2026 (A2) — người đăng nhập có VÀO được danh sách Quản lý dự án theo VAI TRÒ không = CHỦ TRÌ ∪ QUẢN LÝ CHẤM CÔNG ≥1 dự án
        /// (BE quanlyduan/co-vao-ds-chutri, trùng vị ngữ cổng ngoại lệ ChuTriQuyen). Nhớ 1 phút (MemoryCache.Default, khoá «&lt;user&gt;_chutri_vaods»); chưa có thì gọi BE một lần.
        /// Lỗi / BE chậm → coi như KHÔNG (ẩn mục, không vỡ menu). Không áp cho chế độ «làm thay» (khoá khác) — chấp nhận.
        /// </summary>
        private bool VaoDanhSachTheoVaiTro(string cacheKey)
        {
            try
            {
                var nho = _cacheService.Get<string>(cacheKey + "_chutri_vaods");
                if (string.IsNullOrEmpty(nho))
                {
                    var token = FE.Helpers.Common.Token(_cacheService.Get<string>(cacheKey + "_info"));
                    if (string.IsNullOrWhiteSpace(token)) return false;
                    using var client = FE.Helpers.Common.TaoClient();
                    client.BaseAddress = new Uri(FE.Helpers.Common.CauHinh("BEUrl"));
                    client.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", token);
                    using var noiDung = new StringContent("{}", System.Text.Encoding.UTF8, "application/json");
                    var kq = client.PostAsync(FE.Constants.URL_API.QUANLYDUAN_COVAODSCHUTRI, noiDung).GetAwaiter().GetResult();
                    if (!kq.IsSuccessStatusCode) return false;
                    var body = kq.Content.ReadAsStringAsync().GetAwaiter().GetResult();
                    // BE (System.Text.Json) trả { success, statusCode, message, result: true/false } — FE đọc trường «result»
                    var tok = Newtonsoft.Json.Linq.JObject.Parse(body).GetValue("result", StringComparison.OrdinalIgnoreCase);
                    nho = (tok != null && tok.Type == Newtonsoft.Json.Linq.JTokenType.Boolean && tok.ToObject<bool>()) ? "1" : "0";
                    _cacheService.Set(cacheKey + "_chutri_vaods", nho, 1);
                }
                return nho == "1";
            }
            catch { return false; }
        }
    }
}
