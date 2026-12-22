using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using REPONSITORY.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN;

// 12/12/2026 — «Cập nhật / Thêm dự án» tab 2 «Giá trị hợp đồng» (wwwroot/js/sb-duan-3tab.js; sp_DUAN_HopDongGiaTri,
// DOCUMENTS/DuAn/duan_capnhat_3tab_12-12.sql): bảng giá HĐ theo hạng mục + điều khoản thanh toán (tạm ứng, đợt theo tỷ lệ / khối lượng).
// Chỉ người xem được hợp đồng (CanViewProjectContract = CEO / toàn quyền QLDA / Kế toán) — người khác nhận lỗi, FE ẩn cả tab.
// Lưu ghi GiaTriHD dự án + VAT khoán ngầm + đợt thanh toán (một nguồn với Kế hoạch thu / Điều hành tài chính), có lịch sử + phục hồi theo lần.
public partial class QuanLyDuAnController
{
    [HttpPost, Route("hopdong-giatri-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HopDongGiaTriDoc(LaiLoDuAnRequest request) => HopDongGiaTri("DOC", request);

    [HttpPost, Route("hopdong-giatri-lich-su")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HopDongGiaTriLichSu(LaiLoDuAnRequest request) => HopDongGiaTri("LICHSU", request);

    [HttpPost, Route("hopdong-giatri-luu")]
    [AttributePermission(Action = ActionType.XEM)]   // quyền thật = CanViewProjectContract (Kế toán chỉ có Xem QLDA vẫn được sửa số hợp đồng)
    public IActionResult HopDongGiaTriLuu(LaiLoDuAnRequest request) => HopDongGiaTri("LUU", request);

    [HttpPost, Route("hopdong-giatri-phuc-hoi")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HopDongGiaTriPhucHoi(LaiLoDuAnRequest request) => HopDongGiaTri("PHUCHOI", request);

    private IActionResult HopDongGiaTri(string lenh, LaiLoDuAnRequest request)
    {
        try
        {
            if (request?.DuAnId == null || request.DuAnId == Guid.Empty) throw new Exception("Lưu Thông tin chung của dự án trước.");
            var lailo = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();
            var kq = lailo.HopDongGiaTri(lenh, request, CanViewProjectContract(HttpContext), HttpContext.User.Identity?.Name ?? "system");
            if (kq.Error) throw new Exception(kq.Message);
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / Lỗi HopDongGiaTri {1}", HttpContext.User.Identity?.Name, lenh), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
}
