using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using System;

namespace FE.Controllers.DUAN
{
    // Phase 19 (30/11/2026): Định mức giờ nhập liệu — mỗi thao tác thêm mới ở các chức năng trong danh mục tự cộng giờ
    // vào việc "Nhập liệu: <loại> — ngày" của người thao tác (BE GioCongTuDongFilter). Màn dùng _DanhMucNhanh.
    public partial class QuanLyCongViecController
    {
        public IActionResult DinhMucNhapLieu() => View("~/Views/DuAn/QuanLyCongViec/DinhMucNhapLieu.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        private IActionResult GctdProxy(string url, object p)
        {
            try
            {
                ResponseData r = this.PostAPI(url, p);
                if (!r.Status) return Json(new { IsSuccess = false, Message = r.Message });
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Data = r.Data == null ? null : Newtonsoft.Json.Linq.JToken.Parse(r.Data.ToString()!) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        private bool CoQuyenSua() { var q = GetPhanQuyen(); return q != null && (q.IsThem || q.IsCapNhat); }

        [HttpGet] public IActionResult GctdDanhSach() => GctdProxy(URL_API.GCTD_LOAI_LIST, new { });
        [HttpPost]
        public IActionResult GctdLuu()
        {
            if (!CoQuyenSua()) return Json(new { IsSuccess = false, Message = "Bạn không có quyền sửa định mức." });
            var f = Request.Form;
            return GctdProxy(URL_API.GCTD_LOAI_LUU, new
            {
                Id = Guid.TryParse(f["Id"], out var id) ? id : (Guid?)null, Ma = (string?)f["Ma"], Ten = (string?)f["Ten"], Route = (string?)f["Route"],
                DinhMucPhut = int.TryParse(f["DinhMucPhut"], out var p) ? p : 0, IsActived = f["IsActived"] == "true", ThuTu = int.TryParse(f["ThuTu"], out var tt) ? tt : 100, MoTa = (string?)f["MoTa"]
            });
        }
        [HttpPost]
        public IActionResult GctdXoa(Guid id)
        {
            var q = GetPhanQuyen(); if (q == null || !q.IsXoa) return Json(new { IsSuccess = false, Message = "Bạn không có quyền xóa." });
            return GctdProxy(URL_API.GCTD_LOAI_XOA, new { Id = id });
        }
        [HttpGet] public IActionResult GctdCauHinh() => GctdProxy(URL_API.GCTD_CAUHINH, new { });
        [HttpPost]
        public IActionResult GctdCauHinhLuu(bool batTat, string? maDuAnMacDinh)
        {
            if (!CoQuyenSua()) return Json(new { IsSuccess = false, Message = "Bạn không có quyền sửa cấu hình." });
            return GctdProxy(URL_API.GCTD_CAUHINH_LUU, new { BatTat = batTat, MaDuAnMacDinh = maDuAnMacDinh });
        }
    }
}
