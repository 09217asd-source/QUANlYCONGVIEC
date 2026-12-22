using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 06/12/2026 — LỊCH SỬ + PHỤC HỒI THEO Ô ở lưới sản lượng /ChamCongNhanSuDuAn (GĐ2 kế hoạch ERP — phần còn thiếu).
    // Ghi: ChamCongNhanSuDuAnService.InsertOrUpdate (sau Commit) → CL_CHAMCONG_O_LS. Đọc: api/ChamCongNhanSuDuAn/o-lichsu, cùng quyền XEM của màn.
    // Phục hồi làm ở FE: đặt lại giá trị cũ trên lưới → lưu bằng insert-or-update sẵn có (quyền SỬA như sửa tay, tháng đã chốt FE chặn như cũ).
    public partial class ChamCongNhanSuDuAnController
    {
        public class LichSuORequest { public List<Guid>? Ids { get; set; } }

        [HttpPost, Route("o-lichsu")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LichSuO([FromBody] LichSuORequest? r)
        {
            try
            {
                { var pv = PhamViLoi(PV_XEM, null, null, r?.Ids); if (pv != null && (r?.Ids?.Count ?? 0) > 0) throw new Exception(pv); }   // 10/12/2026 phạm vi dự án
                var json = _service.LichSuO(r?.Ids ?? new List<Guid>());
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(json)));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi ChamCongNhanSuDuAn o-lichsu", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
