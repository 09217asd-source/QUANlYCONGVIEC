using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using System;

namespace FE.Controllers.DUAN
{
    // CRM tối thiểu (30/11/2026): cơ hội kinh doanh → dự án/hợp đồng. Lớp mỏng proxy sang BE api/crm/*; JS đọc { IsSuccess, Data }.
    public partial class QuanLyDuAnController
    {
        public IActionResult CoHoi() => View("~/Views/DuAn/QuanLyDuAn/CoHoi.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        [HttpPost] public JsonResult Crm_DanhMuc() => DauThauProxy(URL_API.CRM_DANHMUC, new { });
        [HttpPost] public JsonResult Crm_CoHoiList() => DauThauProxy(URL_API.CRM_COHOI_LIST, new { });
        [HttpPost] public JsonResult Crm_CoHoiChiTiet(Guid Id) => DauThauProxy(URL_API.CRM_COHOI_CHITIET, new { Id });
        [HttpPost] public JsonResult Crm_CoHoiSave(CrmCoHoiForm param) => DauThauProxy(URL_API.CRM_COHOI_SAVE, param);
        [HttpPost] public JsonResult Crm_CoHoiChuyen(Guid Id, int GiaiDoanId, string? GhiChu, Guid? DuAnId) => DauThauProxy(URL_API.CRM_COHOI_CHUYEN, new { Id, GiaiDoanId, GhiChu, DuAnId });
        [HttpPost] public JsonResult Crm_CoHoiDelete(Guid Id) => DauThauProxy(URL_API.CRM_COHOI_DELETE, new { Id });
        // Báo giá (phase 13): JS gửi JSON; proxy chuyển nguyên sang BE api/crm/baogia-*
        private static readonly System.Collections.Generic.Dictionary<string, string> _bgApi = new(StringComparer.OrdinalIgnoreCase)
        { ["list"] = "crm/baogia-list", ["chitiet"] = "crm/baogia-chitiet", ["save"] = "crm/baogia-save", ["trangthai"] = "crm/baogia-trangthai", ["chapnhan"] = "crm/baogia-chapnhan", ["kehoachmau"] = "crm/kehoachmau",
          ["donvi"] = "crm/baogia-donvi", ["in-luu"] = "crm/baogia-in-luu", ["donvi-luu"] = "crm/baogia-donvi-luu", ["tu-duan"] = "crm/baogia-tu-duan" };
        [HttpPost]
        public async System.Threading.Tasks.Task<IActionResult> Crm_BaoGia(string id)
        {
            object kq;
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_bgApi.TryGetValue(id, out var api)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (id is not ("list" or "chitiet" or "kehoachmau" or "donvi" or "tu-duan") && !(q != null && (q.IsThem || q.IsCapNhat))) throw new Exception("Bạn chỉ có quyền xem.");
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = string.IsNullOrWhiteSpace(body) ? new System.Collections.Generic.Dictionary<string, object>() : (System.Text.Json.JsonSerializer.Deserialize<System.Collections.Generic.Dictionary<string, object>>(body) ?? new());
                var r = await PostAPIAsync(api, thamSo);
                var duLieu = r.Data?.ToString();
                kq = new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) };
            }
            catch (Exception ex) { kq = new { IsSuccess = false, Message = ex.Message, Data = (object?)null }; }
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(kq), "application/json; charset=utf-8");
        }
        [HttpPost] public JsonResult Crm_ChamSocSave(Guid CoHoiId, byte LoaiId, DateTime? ThoiGian, string? TieuDe, string? NoiDung, string? KetQua, DateTime? NgayHenTiep)
            => DauThauProxy(URL_API.CRM_CHAMSOC_SAVE, new { CoHoiId, LoaiId, ThoiGian, TieuDe, NoiDung, KetQua, NgayHenTiep });
    }

    // Model nhận form (FE không tham chiếu REPONSITORY) — trùng tên trường với CrmCoHoiRequest phía BE
    public class CrmCoHoiForm
    {
        public Guid Id { get; set; }
        public string? TenCoHoi { get; set; }
        public Guid ChuDauTuId { get; set; }
        public decimal GiaTriDuKien { get; set; }
        public decimal ChiPhiDuKien { get; set; }
        public int GiaiDoanId { get; set; }
        public byte? XacSuat { get; set; }
        public string? NguonKhach { get; set; }
        public string? DoiThu { get; set; }
        public DateTime? NgayDuKienKy { get; set; }
        public Guid? NguoiPhuTrachId { get; set; }
        public string? NoiDung { get; set; }
        public Guid? DuAnId { get; set; }
    }
}
