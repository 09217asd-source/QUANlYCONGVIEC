using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.QuanLyHeThong
{
    // 06/12/2026 — POST /CauHinhHeThong/SoDoQuyen → BE api/cauhinhhethong/sodo-quyen (tab «Sơ đồ phân quyền», quyền Xem trang Cấu hình hệ thống; SuaVaiTro = Cập nhật trang Vai trò → hiện thêm/bỏ người; 07/12 SuaQuyenRieng = tài khoản thật ceo/admin → «Quyền riêng»)
    public partial class CauHinhHeThongController
    {
        [HttpPost]
        public async Task<IActionResult> SoDoQuyen()
        {
            try
            {
                if (!(GetPhanQuyen()?.IsXem ?? false)) throw new Exception("Bạn chưa có quyền xem cấu hình hệ thống.");
                var r = await PostAPIAsync("cauhinhhethong/sodo-quyen", new { });
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, SuaVaiTro = GetPhanQuyen("VaiTroController")?.IsCapNhat ?? false, SuaQuyenRieng = FE.Controllers.HETHONG.VaiTroController.LaQuanTriQuyenRieng(GetUserThat()?.UserName), Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
