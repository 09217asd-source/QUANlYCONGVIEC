using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 09/12/2026 — XEM CHẤM CÔNG SẢN LƯỢNG THEO KHOẢNG THỜI GIAN (tab «Sản lượng» › «Theo khoảng», IndexNew.cshtml).
    // POST /ChamCongNhanSuDuAn/KhoangNgay { DuAnId, NoiLamViecId?, TuNgay, DenNgay } → BE api/ChamCongNhanSuDuAn/khoang-ngay.
    // CHỈ ĐỌC, cùng quyền Xem của màn; sửa vẫn ở lưới «Theo ngày» (bấm dòng → nhảy về đúng ngày).
    public partial class ChamCongNhanSuDuAnController
    {
        public class KhoangNgayFeRequest { public Guid? DuAnId { get; set; } public Guid? NoiLamViecId { get; set; } public DateTime? TuNgay { get; set; } public DateTime? DenNgay { get; set; }
            public Guid? NhanSuId { get; set; } public int? Trang { get; set; } public int? Co { get; set; } public string? Tim { get; set; } }   // 12/12/2026: phân trang máy chủ (tuỳ chọn)

        [HttpPost]
        public async Task<IActionResult> KhoangNgay([FromBody] KhoangNgayFeRequest? r)
        {
            try
            {
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem chấm công.");
                var kq = await PostAPIAsync("ChamCongNhanSuDuAn/khoang-ngay", r ?? new KhoangNgayFeRequest());
                var duLieu = kq.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new
                {
                    IsSuccess = kq.Status, Message = kq.Status ? "" : kq.Message,
                    Data = !kq.Status || string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu)
                }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
