using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.TAICHINH.QUANLYCHI.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.TAICHINH;

// 13/12/2026 — Thu – Chi › Chi, Chi-C (DeXuat_ThuChi_PhanChi_4Hinh_13-12.md): «Lập phiếu chi» mở trong trang thay cho popup.
// GET /QuanLyChi/LapPhieu?id=&duAn= — dùng nguyên form PopupDetailNew (cùng model, cùng /QuanLyChi/Post, cùng BE insert/update, định khoản, VAT, OCR, đính kèm),
// thêm khung phải: tình hình chi của dự án (sp_TC_Chi) + kiểm tra trước khi ghi nhận (chỉ cảnh báo). Quyền «Quản lý chi»: Thêm (mới) / Cập nhật (sửa).
public partial class QuanLyChiController
{
    [HttpGet]
    public IActionResult LapPhieu(Guid? id, Guid? duAn, Guid? tamung, Guid? tttu)
    {
        var q = GetPhanQuyen();
        bool sua = id.HasValue && id.Value != Guid.Empty;
        if (q == null || !q.IsXem || (sua ? !q.IsCapNhat : !q.IsThem))
            return RedirectToAction("Index");

        PostQuanLyChiRequest obj = new();
        try
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYCHI_GETBYPOST, new { Id = sua ? id!.Value : Guid.Empty });
            if (response.Status && response.Data != null)
                obj = JsonConvert.DeserializeObject<PostQuanLyChiRequest>(response.Data.ToString()!) ?? new();
        }
        catch (Exception ex) { ViewBag.LoiNap = ex.Message; }

        // 13/12/2026 Tạm ứng – Quyết toán TU-C: ?tamung= (đề nghị tạm ứng đã duyệt) / ?tttu= (thanh toán tạm ứng đã duyệt, phần chi bổ sung)
        // → điền sẵn dự án, nội dung, 1 dòng chi tiết = số tiền, liên kết chứng từ (LoaiPhieuThuId 2 / 3 + ChungTuId như form cũ). Chỉ gợi ý, người lập vẫn sửa được.
        if (!sua && (tamung.HasValue || tttu.HasValue))
        {
            try
            {
                if (tamung.HasValue)
                {
                    var r = this.PostAPI(URL_API.QUANLYTAMUNG_GETBYPOST, new { Id = tamung.Value });
                    var tu = r.Status && r.Data != null ? JsonConvert.DeserializeObject<MODELS.DANHMUC.QUANLYTAMUNG.Requests.PostQuanLyTamUngRequest>(r.Data.ToString()!) : null;
                    if (tu == null || tu.Id == Guid.Empty) ViewBag.LoiNap = "Không đọc được đề nghị tạm ứng.";
                    else if (!tu.IsDuyet) ViewBag.LoiNap = "Đề nghị tạm ứng " + tu.SoTamUng + " chưa được duyệt — chưa lập phiếu chi được.";
                    else
                    {
                        obj.DuAnId = tu.DuAnId; obj.NoiDungChi = "Chi tạm ứng " + tu.SoTamUng + (string.IsNullOrWhiteSpace(tu.LyDo) ? "" : " – " + tu.LyDo);
                        ViewBag.NguonTU = new { Loai = 2, ChungTuId = tu.Id, So = tu.SoTamUng, SoTien = tu.SoTienTamUng ?? 0, NoiDung = obj.NoiDungChi, Ten = "đề nghị tạm ứng" };
                    }
                }
                else
                {
                    var r = this.PostAPI(URL_API.QUANLYTHANHTOANTAMUNG_GETBYPOST, new { Id = tttu!.Value });
                    var tt = r.Status && r.Data != null ? JsonConvert.DeserializeObject<MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests.PostQuanLyThanhToanTamUngRequest>(r.Data.ToString()!) : null;
                    var boSung = tt == null ? 0 : ((tt.SoTienThanhToanTamUngDeNghi ?? 0) > 0 ? tt.SoTienThanhToanTamUngDeNghi ?? 0 : tt.SoTienThanhToanTamUngBoXung ?? 0);
                    if (tt == null || tt.Id == Guid.Empty) ViewBag.LoiNap = "Không đọc được phiếu thanh toán tạm ứng.";
                    else if (!tt.IsDuyet) ViewBag.LoiNap = "Thanh toán tạm ứng " + tt.SoThanhToanTamUng + " chưa được duyệt — chưa lập phiếu chi bổ sung được.";
                    else if (boSung <= 0) ViewBag.LoiNap = "Thanh toán tạm ứng " + tt.SoThanhToanTamUng + " không có phần chi bổ sung.";
                    else
                    {
                        obj.DuAnId = tt.DuAnId; obj.NoiDungChi = "Chi bổ sung thanh toán tạm ứng " + tt.SoThanhToanTamUng;
                        ViewBag.NguonTU = new { Loai = 3, ChungTuId = tt.Id, So = tt.SoThanhToanTamUng, SoTien = boSung, NoiDung = obj.NoiDungChi, Ten = "thanh toán tạm ứng (chi bổ sung)" };
                    }
                }
            }
            catch (Exception ex) { ViewBag.LoiNap = ex.Message; }
        }
        // giữ liên kết chứng từ của phiếu cũ khi sửa bằng form mới (form mới không có ô chứng từ; thiếu thì cập nhật xoá mất liên kết)
        if (sua && obj.ChungTuId.HasValue) ViewBag.NguonTU = new { Loai = obj.LoaiPhieuThuId ?? 0, ChungTuId = obj.ChungTuId, GiuLienKet = true };

        ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
        {
            new() { Name = "Trang chủ", Url = "/" },
            new() { Name = "Quản lý chi", Url = Url.Action("Index", "QuanLyChi") + "#danh-sach" },
            new() { Name = sua ? "Sửa phiếu chi" : "Lập phiếu chi", Url = "#", IsActive = true }
        };
        ViewBag.DuAnId = duAn;
        return View("~/Views/TaiChinh/QuanLyChi/LapPhieu.cshtml", obj);
    }
}
