using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using Newtonsoft.Json.Linq;
using REPONSITORY.HETHONG;
using System.IO;
using System.Threading.Tasks;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 06/12/2026 — BẢN QUYỀN kiểm thẳng từ Google Apps Script (stateless) — REPONSITORY/HETHONG/BanQuyenService.cs.
    // api/cauhinhhethong/banquyen-trangthai: màn /License (chỉ xem; không có ô nhập). Dùng chung quyền trang Cấu hình hệ thống, không tạo quyền mới.
    // SercurityFilter cho qua «banquyen-*» khi đang chặn. Tên miền người dùng: header X-SB-Host hoặc «_host» trong thân lệnh (FE gửi kèm).
    public partial class CauHinhHeThongController
    {
        [HttpPost, Route("banquyen-trangthai")][AttributePermission(Action = ActionType.XEM)]
        public async Task<IActionResult> BanQuyenTrangThai()
        {
            try
            {
                JObject b; using (var sr = new StreamReader(Request.Body, System.Text.Encoding.UTF8)) { var t = await sr.ReadToEndAsync(); try { b = string.IsNullOrWhiteSpace(t) ? new JObject() : JObject.Parse(t); } catch { b = new JObject(); } }
                var host = Request.Headers["X-SB-Host"].ToString();
                if (string.IsNullOrWhiteSpace(host)) host = b["_host"]?.ToString() ?? "";
                var epHoiLai = b["kiemLai"]?.ToString().ToLowerInvariant() == "true";
                return Ok(new ApiOkResponse(HttpContext.RequestServices.GetRequiredService<IBanQuyenService>().TrangThai(host, epHoiLai)));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
