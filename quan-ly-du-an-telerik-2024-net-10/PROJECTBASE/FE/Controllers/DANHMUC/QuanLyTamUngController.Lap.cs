using FE.Constants;
using FE.Helpers;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DANHMUC.QUANLYTAMUNG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    /// <summary>
    /// 13/12/2026 — Tạm ứng – Quyết toán TU-A (DOCUMENTS/TaiChinh/DeXuat_TamUng_QuyetToan_13-12.md hình 1): «Đề nghị tạm ứng» mở trong trang thay popup.
    /// GET /QuanLyTamUng/Lap?id=&amp;duAn= — dùng nguyên form PopupDetail (cùng model, cùng /QuanLyTamUng/Post, cùng luồng gửi / duyệt / đính kèm),
    /// thêm: khoản mục chi phí + TK Nợ / Có theo dòng, định khoản tổng hợp, tổng quan tạm ứng dự án, tiến độ xử lý (sp_TC_TamUng).
    /// Quyền «Quản lý tạm ứng»: Thêm (mới) / Xem (mở phiếu đã có — form gốc tự khoá ô theo quyền xử lý như popup).
    /// POST /QuanLyTamUng/TamUngDongApi/{tong|dong|ls|luu-dong} → BE api/quanlytamung/tu-doc|tu-ghi.
    /// </summary>
    public partial class QuanLyTamUngController
    {
        [HttpGet]
        public IActionResult Lap(Guid? id, Guid? duAn, string? ve)
        {
            var q = GetPhanQuyen();
            bool sua = id.HasValue && id.Value != Guid.Empty;
            if (q == null || !q.IsXem || (!sua && !q.IsThem)) return RedirectToAction("Index");

            var user = GetUser();
            PostQuanLyTamUngRequest obj = new();
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_GETBYPOST, new { Id = sua ? id!.Value : Guid.Empty });
                if (response.Status && response.Data != null)
                    obj = JsonConvert.DeserializeObject<PostQuanLyTamUngRequest>(response.Data.ToString()!) ?? new();
                else if (!response.Status) ViewBag.LoiNap = FE.Helpers.DeNghiChiLoi.LoiNap(response.Message);
            }
            catch (Exception) { ViewBag.LoiNap = FE.Helpers.DeNghiChiLoi.LoiNap(null); }

            if (!sua)
            {
                if (user != null) { obj.NguoiYeuCau = user.HoVaTen; obj.BoPhan = user.PhongBan; }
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
            ViewBag.CoSuaDong = q.IsCapNhat;

            // TU-C: ?ve= trang gọi (Cây dự án, Xử lý công việc, Kế toán…) — chỉ nhận đường dẫn nội bộ
            ViewBag.VeUrl = (!string.IsNullOrWhiteSpace(ve) && ve.StartsWith("/") && !ve.StartsWith("//") && ve.IndexOfAny(new[] { '\\', '"', '<', '>', '\'' }) < 0) ? ve : null;
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new() { Name = "Trang chủ", Url = "/" },
                new() { Name = "Quản lý tạm ứng", Url = Url.Action("Index", "QuanLyTamUng") },
                new() { Name = sua ? "Đề nghị tạm ứng " + obj.SoTamUng : "Lập đề nghị tạm ứng", Url = "#", IsActive = true }
            };
            return View("~/Views/DanhMuc/QuanLyTamUng/Lap.cshtml", obj);
        }

        private static readonly HashSet<string> _tuDongDoc = new(StringComparer.OrdinalIgnoreCase) { "tong", "dong", "ls" };

        [HttpPost]
        public async Task<IActionResult> TamUngDongApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                bool ghi = id == "luu-dong";
                if (!ghi && !_tuDongDoc.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý tạm ứng.");
                if (ghi && !q.IsCapNhat) throw new Exception("Bạn chưa có quyền Cập nhật «Quản lý tạm ứng».");
                var o = await SbCauNoiJson.DocBody(Request);
                var r = await PostAPIAsync("quanlytamung/" + (ghi ? "tu-ghi/" : "tu-doc/") + id, SbCauNoiJson.ThanhJson(o));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }
    }
}
