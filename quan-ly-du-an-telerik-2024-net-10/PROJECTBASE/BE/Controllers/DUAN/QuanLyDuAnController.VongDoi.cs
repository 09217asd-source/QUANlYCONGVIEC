using System.Text.Json;
using System.Text.Json.Nodes;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using REPONSITORY.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN;

// 16/12/2026 — VÒNG ĐỜI DỰ ÁN (nhóm «Thời gian thực hiện & Trạng thái», DOCUMENTS/DuAn/VongDoi_16-12). Quyền kiểm ở máy chủ, đều là quyền sẵn có:
//   đọc      dự án trong phạm vi người gọi              lưu        người được sửa dự án
//   xác nhận Hoàn thành / Đã huỷ = quy tắc đóng dự án sẵn có (CEO / toàn quyền Quản lý dự án)
//   chi phí theo giai đoạn chỉ trả khi được xem số tiền dự toán (XemTienKeHoach)
public partial class QuanLyDuAnController
{
    [HttpPost, Route("vongdoi-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult VongDoiDoc(LaiLoDuAnRequest request) => VongDoi("DOC", request);

    [HttpPost, Route("vongdoi-luu")]
    [AttributePermission(Action = ActionType.XEM)]   // quyền thật = SuaDuocDuAn
    public IActionResult VongDoiLuu(LaiLoDuAnRequest request) => VongDoi("LUU", request);

    [HttpPost, Route("vongdoi-chiphi")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult VongDoiChiPhi(LaiLoDuAnRequest request) => VongDoi("CHIPHI", request);

    [HttpPost, Route("vongdoi-chiphi-gan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult VongDoiChiPhiGan(LaiLoDuAnRequest request) => VongDoi("CHIPHI_GAN", request);

    private IActionResult VongDoi(string lenh, LaiLoDuAnRequest request)
    {
        try
        {
            if (request?.DuAnId is not Guid id || id == Guid.Empty) throw new Exception("Lưu Thông tin chung của dự án trước.");
            bool ghi = lenh is "LUU" or "CHIPHI_GAN", suaDuoc = SuaDuocDuAn(HttpContext, id), full = HasFullProjectControl(HttpContext);
            if (ghi ? !suaDuoc : !suaDuoc && !TrongPhamViDuAn(HttpContext, id))
                return Cam(ghi ? "Bạn chỉ được sửa dự án mình chủ trì hoặc quản lý." : "Dự án không thuộc phạm vi của bạn.");
            if (lenh.StartsWith("CHIPHI") && !XemTienKeHoach(HttpContext, id)) return Cam("Bạn không có quyền xem chi phí của dự án này.");
            var kq = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>().VongDoi(lenh, id, request.DanhSach, full, HttpContext.User.Identity?.Name ?? "system");
            if (kq.Error) throw new Exception(kq.Message);
            if (kq.Data is JsonObject o && !lenh.StartsWith("CHIPHI")) { o["DuocDong"] = full; o["XemChiPhi"] = XemTienKeHoach(HttpContext, id); }
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity?.Name} / Lỗi VongDoi {lenh}", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    /// <summary>Trạng thái đổi qua form dự án (mọi màn) → ghi lịch sử; lỗi ghi lịch sử không làm hỏng việc lưu dự án.</summary>
    private void VongDoiGhiNhan(Guid duAnId, int? cu, int? moi)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>().VongDoi("GHINHAN", duAnId, JsonSerializer.Serialize(new { Cu = cu, Moi = moi }), true, HttpContext.User.Identity?.Name ?? "system");
            if (kq.Error) LogError("VongDoiGhiNhan", new Exception(kq.Message));
        }
        catch (Exception ex) { LogError("VongDoiGhiNhan", ex); }
    }
}
