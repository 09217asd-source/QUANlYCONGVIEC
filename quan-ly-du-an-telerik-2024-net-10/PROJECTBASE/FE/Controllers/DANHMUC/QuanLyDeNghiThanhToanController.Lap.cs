using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    /// <summary>16/12/2026 — «Đề nghị thanh toán» mở trong trang như Tạm ứng / Thanh toán tạm ứng (ba loại phiếu cùng một cách nhập).
    /// GET /QuanLyDeNghiThanhToan/Lap?id=&amp;duAn=&amp;ve= — nguyên form PopupDetail (cùng model, cùng /Post, cùng luồng duyệt / đính kèm).</summary>
    public partial class QuanLyDeNghiThanhToanController
    {
        [HttpGet]
        public IActionResult Lap(Guid? id, Guid? duAn, string? ve)
        {
            var q = GetPhanQuyen();
            bool sua = id.HasValue && id.Value != Guid.Empty;
            if (q == null || !q.IsXem || (!sua && !q.IsThem)) return RedirectToAction("Index");

            var user = GetUser();
            PostQuanLyDeNghiThanhToanRequest obj = new();
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_GETBYPOST, new { Id = sua ? id!.Value : Guid.Empty });
                if (response.Status && response.Data != null)
                    obj = JsonConvert.DeserializeObject<PostQuanLyDeNghiThanhToanRequest>(response.Data.ToString()!) ?? new();
                else if (!response.Status) ViewBag.LoiNap = FE.Helpers.DeNghiChiLoi.LoiNap(response.Message);
            }
            catch (Exception) { ViewBag.LoiNap = FE.Helpers.DeNghiChiLoi.LoiNap(null); }

            if (!sua)
            {
                if (user != null) { obj.NguoiDeNghi = user.HoVaTen; obj.BoPhan = user.PhongBan; }
                obj.DuAnId = duAn ?? Guid.Empty;
                ViewBag.XacNhanNguoiTao = true;
                ViewBag.DaHoanThanh = false;
            }
            else
            {
                ViewBag.XacNhanNguoiTao = obj.XacNhanNguoiTao;
                ViewBag.DaHoanThanh = obj.IsDuyet;
            }
            ViewBag.QuyenKeToan = obj.IsTaiKhoanKeToan;
            ViewBag.UserId = user?.Id;
            ViewBag.Username = user?.UserName;
            ViewBag.ManHinh = "lap";
            ViewBag.HieuChinhHo = CoQuyenPhanCong("taichinh_hieuchinhhocontroller");

            // TU-C: ?ve= trang gọi (Cây dự án, Xử lý công việc, Kế toán…) — chỉ nhận đường dẫn nội bộ
            ViewBag.VeUrl = (!string.IsNullOrWhiteSpace(ve) && ve.StartsWith("/") && !ve.StartsWith("//") && ve.IndexOfAny(new[] { '\\', '"', '<', '>', '\'' }) < 0) ? ve : null;
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new() { Name = "Trang chủ", Url = "/" },
                new() { Name = "Đề nghị chi", Url = "/QuanLyTamUng/DeNghiChi" },
                new() { Name = sua ? "Đề nghị thanh toán" : "Lập đề nghị thanh toán", Url = "#", IsActive = true }
            };
            return View("~/Views/DanhMuc/QuanLyDeNghiThanhToan/Lap.cshtml", obj);
        }
    }
}
