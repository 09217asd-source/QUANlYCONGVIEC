using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Controllers;
using Microsoft.AspNetCore.Mvc.Infrastructure;
using Microsoft.Extensions.DependencyInjection;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;

namespace FE.Controllers.HETHONG
{
    // 13/12/2026 R4 (chủ dự án «Làm R4») — /VaiTro › Danh mục › «Rà soát màn thiếu chức năng»:
    // đối chiếu MÀN (action GET của FE có view biên dịch) với dòng SYS_MENU (sp_HT_SysMenu_DanhSach, BE tracuu-sysmenu-ds).
    //  · «Màn chưa có dòng chức năng» → admin không bật / tắt được quyền màn đó (nguyên tắc «mọi quyền do admin phân công»)
    //  · «Dòng chức năng không có màn» → quyền thao tác / tab / màn đã bỏ (chỉ báo, không tự sửa)
    // Chỉ đọc, quyền Xem trang Vai trò. Sửa: tab «Chức năng (SYS_MENU)».
    public partial class VaiTroController
    {
        private static readonly string[] _boQuaMan = { "account", "error", "baotri", "login", "banquyen" };

        [HttpPost]
        public async Task<IActionResult> RaSoatMan()
        {
            try
            {
                if (!(GetPhanQuyen()?.IsXem ?? false)) throw new Exception("Bạn chưa có quyền xem phân quyền.");
                var r = await PostAPIAsync("vaitro/tracuu-sysmenu-ds", new { });
                if (!r.Status) throw new Exception(r.Message);
                var sm = Newtonsoft.Json.Linq.JArray.Parse(r.Data?.ToString() ?? "[]");

                // view biên dịch: /Views/<…>/<Controller>/<Action>.cshtml → khoá controller/action (chữ thường)
                var view = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                foreach (var a in typeof(VaiTroController).Assembly.GetCustomAttributes<Microsoft.AspNetCore.Razor.Hosting.RazorCompiledItemAttribute>())
                {
                    var p = (a.Identifier ?? "").Trim('/').Split('/');
                    if (p.Length >= 3 && p[0].Equals("Views", StringComparison.OrdinalIgnoreCase) && p[^1].EndsWith(".cshtml", StringComparison.OrdinalIgnoreCase) && !p[^1].StartsWith("_"))
                        view.Add(p[^2] + "/" + p[^1][..^7]);
                }
                // action GET (không chỉ POST) có view cùng tên
                var adp = HttpContext.RequestServices.GetRequiredService<IActionDescriptorCollectionProvider>();
                var man = new Dictionary<string, (string Ctrl, string Act)>(StringComparer.OrdinalIgnoreCase);
                var ctrlCo = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                foreach (var d in adp.ActionDescriptors.Items.OfType<ControllerActionDescriptor>())
                {
                    ctrlCo.Add(d.ControllerName);
                    var post = d.ActionConstraints?.OfType<Microsoft.AspNetCore.Mvc.ActionConstraints.HttpMethodActionConstraint>().FirstOrDefault();
                    if (post != null && !post.HttpMethods.Contains("GET", StringComparer.OrdinalIgnoreCase)) continue;
                    if (_boQuaMan.Contains(d.ControllerName.ToLowerInvariant())) continue;
                    if (!view.Contains(d.ControllerName + "/" + d.ActionName)) continue;
                    man[(d.ControllerName + "/" + d.ActionName).ToLowerInvariant()] = (d.ControllerName, d.ActionName);
                }

                var theoCa = new HashSet<string>(StringComparer.OrdinalIgnoreCase); var theoTen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                foreach (var x in sm)
                {
                    string c = (string?)x["Controller"] ?? "", a = (string?)x["Action"] ?? "", ten = (string?)x["ControllerName"] ?? "";
                    if (c.Length > 0) theoCa.Add(c + "/" + (a.Length > 0 ? a : "index"));
                    theoTen.Add(ten);
                }
                static bool laPopup(string a) => System.Text.RegularExpressions.Regex.IsMatch(a, "popup|partial|modal|^show|detail|^_|tab$|^in|print|nhung|embed", System.Text.RegularExpressions.RegexOptions.IgnoreCase);
                var thieu = man.Values.Where(m =>
                {
                    string c = m.Ctrl.ToLowerInvariant(), a = m.Act.ToLowerInvariant();
                    return !theoCa.Contains(c + "/" + a) && !theoTen.Contains(c + "_" + a + "controller") && !(a == "index" && theoTen.Contains(c + "controller"));
                }).Select(m => new { Url = "/" + m.Ctrl + (m.Act.Equals("Index", StringComparison.OrdinalIgnoreCase) ? "" : "/" + m.Act), m.Ctrl, m.Act, GoiY = (m.Ctrl + (m.Act.Equals("Index", StringComparison.OrdinalIgnoreCase) ? "" : "_" + m.Act) + "controller").ToLowerInvariant(), Phu = laPopup(m.Act) })
                  .OrderBy(x => x.Phu).ThenBy(x => x.Url).ToList();
                var khongMan = sm.Where(x => (bool?)x["IsActived"] != false && !string.Equals((string?)x["Controller"], "tab", StringComparison.OrdinalIgnoreCase)
                        && !man.ContainsKey(((string?)x["Controller"] ?? "") + "/" + (((string?)x["Action"]) is { Length: > 0 } ac ? ac : "index")))
                    .Select(x => new { ControllerName = (string?)x["ControllerName"], TenGoi = (string?)x["TenGoi"], Nhom = (string?)x["Nhom"], SoVaiTro = (int?)x["SoVaiTro"] ?? 0,
                        Url = "/" + (string?)x["Controller"] + "/" + (string?)x["Action"], CoController = ctrlCo.Contains((string?)x["Controller"] ?? "") })
                    .OrderBy(x => x.Nhom).ThenBy(x => x.TenGoi).ToList();
                return Json(new { IsSuccess = true, Data = new { SoMan = man.Count, SoDong = sm.Count, SoTab = sm.Count(x => string.Equals((string?)x["Controller"], "tab", StringComparison.OrdinalIgnoreCase)), Thieu = thieu, KhongMan = khongMan } });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
