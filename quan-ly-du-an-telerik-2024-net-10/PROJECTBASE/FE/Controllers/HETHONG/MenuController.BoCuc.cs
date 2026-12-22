using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using MODELS.HETHONG.MENU.Requests;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.VAITRO.Dtos;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace FE.Controllers.HETHONG
{
    // 06/12/2026 — /Menu › tab «Bố cục menu» (sb-menu-sapxep.js): sắp xếp menu trái NGAY TRÊN dữ liệu sẵn có —
    //   mục = SYS_MENU (/Menu: tên, nhóm, thứ tự, hiện trên menu), nhóm gốc / nhóm con = PHANQUYEN_NHOMQUYEN (/NhomQuyen: tên, icon, thứ tự, nhóm cha),
    //   ai thấy mục nào vẫn do /VaiTro (quyền Xem). Không SQL / BE mới: đọc menu/get-all + nhomquyen/get-all, lưu bằng menu/update + nhomquyen/update
    //   (dựng lại đủ trường từ bản ghi hiện có, chỉ đổi trường bố cục) → menu cũ và menu mới cùng một nguồn.
    public partial class MenuController
    {
        [HttpPost]
        public async Task<IActionResult> BoCucApi(string id)
        {
            try
            {
                var q = GetPhanQuyen();
                if (id == "doc")
                {
                    if (!(q?.IsXem ?? false)) throw new Exception("Bạn chưa có quyền xem menu.");
                    var (menu, nhom) = await DocHet();
                    return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Data = new { Menu = menu, Nhom = nhom, Sua = q?.IsCapNhat ?? false } }), "application/json; charset=utf-8");
                }
                if (id != "luu") throw new Exception("Chức năng không hợp lệ.");
                if (!(q?.IsCapNhat ?? false)) throw new Exception("Bạn chưa có quyền cập nhật menu.");

                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var vao = JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var (dsMenu, dsNhom) = await DocHet();
                var loi = new List<string>(); int soMenu = 0, soNhom = 0;

                // 1) nhóm (gốc lớn / nhóm con): tên, icon, thứ tự, nhóm cha
                foreach (var n in (vao["Nhom"] as JArray ?? new JArray()).OfType<JObject>())
                {
                    var nid = (Guid?)n["Id"]; var cu = dsNhom.FirstOrDefault(x => x.Id == nid); if (cu == null) continue;
                    var cha = string.IsNullOrWhiteSpace((string?)n["ParentId"]) ? (Guid?)null : (Guid?)n["ParentId"];
                    if (cha == cu.Id) cha = null;
                    var r = await PostAPIAsync(URL_API.NHOMQUYEN_UPDATE, new MODELS.HETHONG.NHOMQUYEN.Requests.PostNhomQuyenRequest
                    {
                        Id = cu.Id, TenGoi = ((string?)n["TenGoi"] ?? cu.TenGoi)?.Trim(), Icon = (string?)n["Icon"] ?? cu.Icon,
                        ParentId = cha, Sort = (int?)n["Sort"] ?? cu.Sort, IsActived = cu.IsActived, IsEdit = true
                    });
                    if (r.Status) soNhom++; else loi.Add("Nhóm «" + cu.TenGoi + "»: " + r.Message);
                }
                // 2) mục menu: nhóm, thứ tự, tên, hiện trên menu — các trường khác (Controller, Action, quyền có) giữ nguyên bản ghi hiện có
                foreach (var m in (vao["Menu"] as JArray ?? new JArray()).OfType<JObject>())
                {
                    var ma = (string?)m["ControllerName"]; var cu = dsMenu.FirstOrDefault(x => string.Equals(x.ControllerName, ma, StringComparison.OrdinalIgnoreCase)); if (cu == null) continue;
                    var r = await PostAPIAsync(URL_API.MENU_UPDATE, new PostMenuRequest
                    {
                        ControllerName = cu.ControllerName, Controller = cu.Controller, Action = cu.Action,
                        TenGoi = ((string?)m["TenGoi"] ?? cu.TenGoi)?.Trim(), NhomQuyenId = (Guid?)m["NhomQuyenId"] ?? cu.NhomQuyenId,
                        CoXem = cu.CoXem, CoThem = cu.CoThem, CoCapNhat = cu.CoCapNhat, CoXoa = cu.CoXoa, CoDuyet = cu.CoDuyet, CoThongKe = cu.CoThongKe,
                        IsShowMenu = (bool?)m["IsShowMenu"] ?? cu.IsShowMenu, Sort = (int?)m["Sort"] ?? cu.Sort, IsActived = cu.IsActived, IsEdit = true
                    });
                    if (r.Status) soMenu++; else loi.Add("Mục «" + cu.TenGoi + "»: " + r.Message);
                }
                if (soMenu + soNhom > 0) FE.Helpers.MenuTai.LamMoi();   // mọi người nạp lại menu ở lần mở trang tiếp
                return Json(new { IsSuccess = loi.Count == 0, Message = string.Join("\n", loi.Take(10)), Data = new { SoMenu = soMenu, SoNhom = soNhom } });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        private async Task<(List<MODELMenu> menu, List<MODELNhomQuyen> nhom)> DocHet()
        {
            var r1 = await PostAPIAsync(URL_API.MENU_GETALL, new MODELS.GetAllRequest());
            if (!r1.Status) throw new Exception(r1.Message);
            var r2 = await PostAPIAsync(URL_API.NHOMQUYEN_GETALL, new MODELS.GetAllRequest());
            if (!r2.Status) throw new Exception(r2.Message);
            return (JsonConvert.DeserializeObject<List<MODELMenu>>(r1.Data?.ToString() ?? "[]") ?? new(),
                    JsonConvert.DeserializeObject<List<MODELNhomQuyen>>(r2.Data?.ToString() ?? "[]") ?? new());
        }
    }
}
