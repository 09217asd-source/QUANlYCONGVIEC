using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using REPONSITORY.DUAN.LaiLoDuAn;
using REPONSITORY.HETHONG.TAIKHOAN;
using System.IdentityModel.Tokens.Jwt;

namespace BE.Controllers.DUAN;

// 13/12/2026 — «Cập nhật dự án» thêm 3 tab (wwwroot/js/sb-duan-tab-chiphi.js; sp_DUAN_ChiPhiSoSanh,
// DOCUMENTS/DuAn/duan_capnhat_tab_chiphi_13-12.sql): 04 Chi phí thực tế · 05 Chênh lệch · 06 Phân chia lợi nhuận.
// Số một nguồn (sp_DUAN_KHCP_TheoDoi TATCA + fn_DUAN_ChiPhiThucTe). Chỉ người xem được hợp đồng (CanViewProjectContract) — như tab 02.
// Lương phân bổ chỉ tính khi có quyền xem lương (payrollcontroller → mức 2), như màn Chi phí dự án.
// Trình bảng chia: người xem được hợp đồng; duyệt / trả lại / mở lại: CEO hoặc quyền Duyệt «Quản lý dự án» (SP kiểm).
public partial class QuanLyDuAnController
{
    [HttpPost, Route("chiphi-sosanh-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ChiPhiSoSanhDoc(LaiLoDuAnRequest request) => ChiPhiSoSanh("DOC", request);

    [HttpPost, Route("chiphi-sosanh-lich-su")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ChiPhiSoSanhLichSu(LaiLoDuAnRequest request) => ChiPhiSoSanh("CHIA_LS", request);

    [HttpPost, Route("chiphi-sosanh-chia")]
    [AttributePermission(Action = ActionType.XEM)]   // quyền thật: SP (trình = xem hợp đồng; duyệt = CEO / Duyệt QLDA)
    public IActionResult ChiPhiSoSanhChia(LaiLoDuAnRequest request)
    {
        var lenh = (request?.Lenh ?? "").ToUpperInvariant();
        if (lenh is not ("TRINH" or "DUYET" or "TRALAI" or "MOLAI"))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Lệnh không hợp lệ."));
        return ChiPhiSoSanh("CHIA_" + lenh, request!);
    }

    private IActionResult ChiPhiSoSanh(string lenh, LaiLoDuAnRequest request)
    {
        try
        {
            if (request?.DuAnId == null || request.DuAnId == Guid.Empty) throw new Exception("Lưu Thông tin chung của dự án trước.");
            var lailo = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();
            var kq = lailo.ChiPhiSoSanh(lenh, request, CanViewProjectContract(HttpContext), MucXemLuongCps(),
                HttpContext.User.Identity?.Name ?? "system");
            if (kq.Error) throw new Exception(kq.Message);
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / Lỗi ChiPhiSoSanh {1}", HttpContext.User.Identity?.Name, lenh), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    /// <summary>2 = có quyền xem lương (tính lương phân bổ theo giờ công vào thực tế), 1 = không.</summary>
    private int MucXemLuongCps()
    {
        var id = HttpContext.User.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name)?.Value;
        if (!Guid.TryParse(id, out var tk)) return 1;
        var pq = HttpContext.RequestServices.GetRequiredService<ITAIKHOANService>()
            .GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = tk });
        if (pq.Error || pq.Data == null) return 1;
        return pq.Data.Any(x => x.IsXem && string.Equals(x.ControllerName, "payrollcontroller", StringComparison.OrdinalIgnoreCase)) ? 2 : 1;
    }
}
