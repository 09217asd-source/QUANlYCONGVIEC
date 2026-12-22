using Microsoft.AspNetCore.Mvc;
using MODELS.TAICHINH.QUANLYTHU.Requests;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.TAICHINH;

// 04/12/2026 — dòng «Tổng thu» dưới danh sách phiếu thu (hình Drive #72/#155). POST /QuanLyThu/TongThu (cùng tham số lọc như GetList)
// → BE api/quanlythu/tong-thu (quyền XEM màn Phiếu thu).
public partial class QuanLyThuController
{
    [HttpPost]
    public async Task<IActionResult> TongThu(PostQuanLyThuGetListPaging param)
    {
        try
        {
            param ??= new();
            param.TextSearch = (param.TextSearch ?? "").Trim();
            var r = await PostAPIAsync("quanlythu/tong-thu", param);
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }
}
