using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 01/12/2026 — /QuanLyDuAn/GetMaDuAnTuDong: PopupAddNew / PopupDetail gọi nút ⟳ «Sinh mã tự động» nhưng action chưa từng tồn tại (404).
    // Trả chuỗi mã «DA{năm}-{4 số}» kế tiếp từ BE api/quanlyduan-ma/tu-dong; lỗi thì JS tự sinh mã tạm như cũ.
    public partial class QuanLyDuAnController
    {
        [HttpGet]
        public async Task<IActionResult> GetMaDuAnTuDong()
        {
            try
            {
                var r = await PostAPIAsync("quanlyduan-ma/tu-dong", new { });
                if (!r.Status || r.Data == null) return Json(new { IsSuccess = false, Message = r.Message });
                return Json(new { IsSuccess = true, Data = r.Data.ToString()?.Trim('"') });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
