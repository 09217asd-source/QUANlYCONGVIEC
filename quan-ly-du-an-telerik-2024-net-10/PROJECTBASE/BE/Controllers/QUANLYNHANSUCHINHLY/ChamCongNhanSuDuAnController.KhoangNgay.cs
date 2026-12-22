using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 09/12/2026 — CHẤM CÔNG SẢN LƯỢNG THEO KHOẢNG THỜI GIAN (chủ dự án: lọc theo thời gian, nhanh theo tháng / quý / năm).
    // api/ChamCongNhanSuDuAn/khoang-ngay — CHỈ ĐỌC, cùng quyền XEM của màn (không quyền mới). SP: sp_CHAMCONGNHANSUCHINHLY_KhoangNgay.
    public partial class ChamCongNhanSuDuAnController
    {
        public class KhoangNgayRequest { public Guid? DuAnId { get; set; } public Guid? NoiLamViecId { get; set; } public DateTime? TuNgay { get; set; } public DateTime? DenNgay { get; set; }
            public Guid? NhanSuId { get; set; } public int? Trang { get; set; } public int? Co { get; set; } public string? Tim { get; set; } }   // 12/12/2026: phân trang máy chủ (tuỳ chọn)

        [HttpPost, Route("khoang-ngay")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhoangNgay([FromBody] KhoangNgayRequest? r)
        {
            try
            {
                if (r?.DuAnId == null || r.DuAnId == Guid.Empty) throw new Exception("Chọn dự án để xem chấm công theo khoảng thời gian.");
                { var pv = PhamViLoi(PV_XEM, r.DuAnId); if (pv != null) throw new Exception(pv); }   // 10/12/2026 phạm vi dự án
                if (r.TuNgay == null || r.DenNgay == null) throw new Exception("Chọn đủ Từ ngày và Đến ngày.");
                var json = _service.KhoangNgay(r.DuAnId.Value, r.NoiLamViecId, r.TuNgay.Value, r.DenNgay.Value, r.NhanSuId, r.Trang, r.Co, r.Tim);
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(json)));
            }
            catch (SqlException ex) when (ex.Number >= 50000)
            {
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, ex.Message));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi ChamCongNhanSuDuAn khoang-ngay", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
