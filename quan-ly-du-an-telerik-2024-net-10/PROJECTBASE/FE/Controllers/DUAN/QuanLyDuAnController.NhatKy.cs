using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using FE.Constants;
using System;

namespace FE.Controllers.DUAN
{
    // 10/12/2026 — Khung chi tiết màn Quản lý dự án › «Nhật ký thao tác»: ai thêm / sửa hợp đồng / đổi trạng thái / đóng / xoá dự án, lúc nào.
    //   NhatKyThaoTac (POST {id}) → { IsSuccess, Data:[{Id, HanhDong, NoiDung, DaAnHopDong, Nguoi, Ten, NguoiThat, NgayTao}] }.
    //   BE quanlyduan/nhatky-thaotac tự kiểm quyền Xem màn + phạm vi dự án + che số liệu hợp đồng.
    public partial class QuanLyDuAnController
    {
        [HttpPost]
        public IActionResult NhatKyThaoTac(Guid id)
        {
            try
            {
                var r = this.PostAPI(URL_API.QUANLYDUAN_NHATKY_THAOTAC, new { Id = id });
                if (r == null || !r.Status)
                    return Json(new { IsSuccess = false, Message = r?.Message ?? "Không đọc được nhật ký dự án." });
                var ds = JsonConvert.DeserializeObject(r.Data?.ToString() ?? "[]");
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Data = ds }), "application/json");
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message });
            }
        }
    }
}
