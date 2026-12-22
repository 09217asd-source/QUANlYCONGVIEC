using Microsoft.AspNetCore.Mvc;
using FE.Constants;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 05/12/2026 — popup Thêm/Sửa dự án: Tester / Code phối hợp / Test phối hợp (hình Drive «smartbee DA MỚI»).
    // POST /QuanLyDuAn/VaiTroApi?ghi=0|1 (json = {DuAnId | MaDuAn, Tester, CodePH:[], TestPH:[]}) → BE api/quanlyduan/vaitro | vaitro-ghi.
    public partial class QuanLyDuAnController
    {
        [HttpPost]
        public async Task<IActionResult> VaiTroApi(string json, int ghi = 0)
        {
            try
            {
                var r = await PostAPIAsync(ghi == 1 ? "quanlyduan/vaitro-ghi" : "quanlyduan/vaitro", new { Json = string.IsNullOrWhiteSpace(json) ? "{}" : json });
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // 09/12 — Danh mục Vai trò dự án (nhánh con Vị trí việc làm). tt = DOC | LUU | XOA (LUU/XOA tự kiểm quản trị ở SP).
        [HttpPost]
        public async Task<IActionResult> VaiTroDanhMuc(string json, string tt = "DOC")
        {
            try
            {
                var url = URL_API.QUANLYDUAN_VAITRO_DANHMUC + "?tt=" + Uri.EscapeDataString(string.IsNullOrWhiteSpace(tt) ? "DOC" : tt);
                var r = await PostAPIAsync(url, new { Json = string.IsNullOrWhiteSpace(json) ? "{}" : json });
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
