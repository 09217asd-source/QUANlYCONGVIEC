using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.TAICHINH.QUANLYTHU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.TAICHINH;

// 13/12/2026 — Thu – Chi › Thu, Đợt B (DeXuat_ThuChi_PhanThu_5Hinh_13-12.md): «Lập phiếu thu» mở trong trang thay cho popup.
// GET /QuanLyThu/LapPhieu?id=&dot=&duAn= — dùng nguyên form PopupDetailNew (cùng model, cùng /QuanLyThu/Post, cùng BE insert/update),
// thêm khung phải: kế hoạch thu của dự án + kiểm tra trước khi ghi nhận (chỉ cảnh báo). Quyền «Quản lý thu»: Thêm (mới) / Cập nhật (sửa).
public partial class QuanLyThuController
{
    [HttpGet]
    public IActionResult LapPhieu(Guid? id, Guid? dot, Guid? duAn)
    {
        var q = GetPhanQuyen();
        bool sua = id.HasValue && id.Value != Guid.Empty;
        if (q == null || !q.IsXem || (sua ? !q.IsCapNhat : !q.IsThem))
            return RedirectToAction("Index");

        PostQuanLyThuRequest obj = new();
        try
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYTHU_GETBYPOST, new { Id = sua ? id!.Value : Guid.Empty });
            if (response.Status && response.Data != null)
                obj = JsonConvert.DeserializeObject<PostQuanLyThuRequest>(response.Data.ToString()!) ?? new();
        }
        catch (Exception ex) { ViewBag.LoiNap = ex.Message; }

        ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
        {
            new() { Name = "Trang chủ", Url = "/" },
            new() { Name = "Quản lý thu", Url = Url.Action("Index", "QuanLyThu") + "#danh-sach" },
            new() { Name = sua ? "Sửa phiếu thu" : "Lập phiếu thu", Url = "#", IsActive = true }
        };
        ViewBag.DotId = dot;
        ViewBag.DuAnId = duAn;
        ViewBag.CoXemKeHoach = q.IsXem;
        return View("~/Views/TaiChinh/QuanLyThu/LapPhieu.cshtml", obj);
    }
}
