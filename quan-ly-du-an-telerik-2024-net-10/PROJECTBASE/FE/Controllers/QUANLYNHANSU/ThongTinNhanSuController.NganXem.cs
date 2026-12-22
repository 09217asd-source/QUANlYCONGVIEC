using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using Newtonsoft.Json;
using System;
using System.Linq;

namespace FE.Controllers.QUANLYNHANSU
{
    // 06/12/2026 — «Xem nhanh» hồ sơ nhân sự trong NGĂN KÉO TRƯỢT PHẢI (SBNganKeo, sb-nganxem.js) thay popup che danh sách.
    // Trang đầy đủ (_Layout, nạp trong iframe ?sbembed=1) bọc lại ĐÚNG partial xem sẵn có PopupView.cshtml — không đổi popup.
    // Dùng chung quyền «Thông tin nhân sự» (IsXem), không tạo quyền mới. GET /ThongTinNhanSu/XemNhanh?id=<Guid>
    public partial class ThongTinNhanSuController
    {
        private bool DaCuaToiXemDuoc(Guid nhanSuId)
        {
            try
            {
                var da = FE.Helpers.Common.DaCuaToiTuYeuCau(Request);
                if (da == null || nhanSuId == Guid.Empty) return false;
                var r = PostAPI("chamcongnhanvien/chamnhanh-dact-nld", new System.Collections.Generic.Dictionary<string, object>
                {
                    ["DuAnId"] = da, ["TuNgay"] = DateTime.Today.AddYears(-1).ToString("yyyy-MM-dd"), ["DenNgay"] = DateTime.Today.ToString("yyyy-MM-dd")
                });
                if (!r.Status || r.Data == null) return false;
                var j = Newtonsoft.Json.Linq.JToken.Parse(r.Data.ToString());
                var ds = j["NguoiLaoDong"] as Newtonsoft.Json.Linq.JArray;
                return ds != null && ds.Any(x => Guid.TryParse(x?["NhanSuId"]?.ToString(), out var g) && g == nhanSuId);
            }
            catch { return false; }
        }

        [HttpGet]
        public IActionResult XemNhanh(Guid id)
        {
            var q = GetPhanQuyen();
            // 07/12/2026 — «Dự án của tôi»: người quản lý chấm công dự án (?sbdact=DuAnId) xem hồ sơ NGƯỜI LAO ĐỘNG CỦA DỰ ÁN ĐÓ dù không có quyền
            // màn Thông tin nhân sự (chỉ xem; danh sách người lao động lấy từ dbo.sp_CL_DUAN_CuaToi 'dact-nld' — SP tự kiểm quyền dự án bit 1).
            if ((q == null || !q.IsXem) && DaCuaToiXemDuoc(id)) q = new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen { IsXem = true };
            if (q == null || !q.IsXem) { ViewBag.ErrorMessage = "Bạn chưa được cấp quyền xem thông tin nhân sự."; return View("~/Views/QuanLyNhanSu/ThongTinNhanSu/XemNhanh.cshtml", (PostThongTinNhanSuRequest)null); }
            try
            {
                PostThongTinNhanSuRequest obj = new PostThongTinNhanSuRequest();
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETBYPOST, new { Id = id });
                if (response.Status && response.Data != null)
                {
                    obj = JsonConvert.DeserializeObject<PostThongTinNhanSuRequest>(response.Data.ToString());
                    obj.IsView = true;
                }
                else ViewBag.ErrorMessage = string.IsNullOrWhiteSpace(response.Message) ? "Không tải được hồ sơ nhân sự." : response.Message;
                return View("~/Views/QuanLyNhanSu/ThongTinNhanSu/XemNhanh.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return View("~/Views/QuanLyNhanSu/ThongTinNhanSu/XemNhanh.cshtml", (PostThongTinNhanSuRequest)null);
            }
        }
    }
}
