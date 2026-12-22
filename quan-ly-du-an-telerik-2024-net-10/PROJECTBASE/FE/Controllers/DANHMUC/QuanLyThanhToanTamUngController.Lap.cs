using FE.Constants;
using FE.Helpers;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    /// <summary>
    /// 13/12/2026 — Tạm ứng – Quyết toán TU-B (DeXuat_TamUng_QuyetToan_13-12.md hình 2): «Thanh toán tạm ứng» mở trong trang thay popup.
    /// GET /QuanLyThanhToanTamUng/Lap?id=&amp;tamung=&amp;duAn= — nguyên form PopupDetail (chọn tạm ứng gốc, chép dòng, thừa / bổ sung tự tính, gửi / duyệt / chứng từ);
    /// ?tamung= chọn sẵn tạm ứng gốc. Thêm: khoản mục / TK theo dòng, so sánh đã tạm ứng ↔ thực tế, định khoản đề nghị, tình hình tạm ứng gốc, tiến độ (sp_TC_TamUng tt-*).
    /// POST /QuanLyThanhToanTamUng/TamUngDongApi/{tt-tong|tt-dong|tt-ls|tt-luu} → BE api/quanlythanhtoantamung/tt-doc|tt-ghi.
    /// </summary>
    public partial class QuanLyThanhToanTamUngController
    {
        [HttpGet]
        public IActionResult Lap(Guid? id, Guid? tamung, Guid? duAn, string? ve)
        {
            var q = GetPhanQuyen();
            bool sua = id.HasValue && id.Value != Guid.Empty;
            if (q == null || !q.IsXem || (!sua && !q.IsThem)) return RedirectToAction("Index");

            var user = GetUser();
            PostQuanLyThanhToanTamUngRequest obj = new();
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYTHANHTOANTAMUNG_GETBYPOST, new { Id = sua ? id!.Value : Guid.Empty });
                if (response.Status && response.Data != null)
                    obj = JsonConvert.DeserializeObject<PostQuanLyThanhToanTamUngRequest>(response.Data.ToString()!) ?? new();
                else if (!response.Status) ViewBag.LoiNap = FE.Helpers.DeNghiChiLoi.LoiNap(response.Message);
            }
            catch (Exception) { ViewBag.LoiNap = FE.Helpers.DeNghiChiLoi.LoiNap(null); }

            if (!sua)
            {
                if (user != null) { obj.NguoiYeuCau = user.HoVaTen; obj.BoPhan = user.PhongBan; }
                if (duAn.HasValue) obj.DuAnId = duAn.Value;
                ViewBag.XacNhanNguoiTao = true;
                ViewBag.DaHoanThanh = false;
                ViewBag.TamUngChon = tamung;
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
                new() { Name = "Thanh toán tạm ứng", Url = Url.Action("Index", "QuanLyThanhToanTamUng") },
                new() { Name = sua ? "Thanh toán tạm ứng " + obj.SoThanhToanTamUng : "Lập thanh toán tạm ứng", Url = "#", IsActive = true }
            };
            return View("~/Views/DanhMuc/QuanLyThanhToanTamUng/Lap.cshtml", obj);
        }

        private static readonly HashSet<string> _ttDongDoc = new(StringComparer.OrdinalIgnoreCase) { "tt-tong", "tt-dong", "tt-ls" };

        [HttpPost]
        public async Task<IActionResult> TamUngDongApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                bool ghi = id == "tt-luu";
                if (!ghi && !_ttDongDoc.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Thanh toán tạm ứng.");
                if (ghi && !q.IsCapNhat) throw new Exception("Bạn chưa có quyền Cập nhật «Thanh toán tạm ứng».");
                var o = await SbCauNoiJson.DocBody(Request);
                var r = await PostAPIAsync("quanlythanhtoantamung/" + (ghi ? "tt-ghi/" : "tt-doc/") + id, SbCauNoiJson.ThanhJson(o));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }
    }
}
