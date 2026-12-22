using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 06/12/2026 — LỊCH SỬ + PHỤC HỒI THEO Ô ở lưới sản lượng (/ChamCongNhanSuDuAn, IndexNew.cshtml — ngăn kéo người 🪪).
    // POST /ChamCongNhanSuDuAn/LichSuO  { Ids: [Id dòng công việc] } → BE api/ChamCongNhanSuDuAn/o-lichsu (bảng CL_CHAMCONG_O_LS).
    // Cùng quyền Xem của màn; phục hồi đi đường lưu sẵn có UpdateChamCongGrid (quyền sửa như sửa tay).
    public partial class ChamCongNhanSuDuAnController
    {
        public class LichSuOFeRequest { public List<Guid>? Ids { get; set; } }

        [HttpPost]
        public async Task<IActionResult> LichSuO([FromBody] LichSuOFeRequest? r)
        {
            try
            {
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem chấm công.");
                var ids = (r?.Ids ?? new List<Guid>()).Where(x => x != Guid.Empty).Distinct().Take(500).ToList();
                if (ids.Count == 0) return Json(new { IsSuccess = true, Message = "", Data = Array.Empty<object>() });
                var kq = await PostAPIAsync("ChamCongNhanSuDuAn/o-lichsu", new { Ids = ids });
                var duLieu = kq.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new
                {
                    IsSuccess = kq.Status, Message = kq.Status ? "" : kq.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu)
                }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
