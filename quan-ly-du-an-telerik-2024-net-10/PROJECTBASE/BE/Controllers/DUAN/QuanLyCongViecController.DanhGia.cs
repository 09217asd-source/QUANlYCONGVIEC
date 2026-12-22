using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.DanhGiaHieuQua;
using REPONSITORY.DUAN.DanhGiaHieuQua;
using REPONSITORY.HETHONG.TAIKHOAN;
using System.IdentityModel.Tokens.Jwt;

namespace BE.Controllers.DUAN;

/// <summary>
/// Đánh giá hiệu quả công việc (điểm Hhq, giai đoạn 2): tab "Điểm hiệu quả" trong popup việc,
/// màn "Hiệu quả của tôi", phúc khảo. Ai được làm gì do SP quyết định theo người đăng nhập
/// (người làm / người quyết định / quản lý trong chuỗi TAIKHOAN.NguoiQuanLyId · TAIKHOAN_NGUOIQUANLY).
/// Quản trị (xem & quyết định mọi người) = có quyền xem "Lương hàng tháng" (payrollcontroller).
/// </summary>
public partial class QuanLyCongViecController
{
    private IDanhGiaHieuQuaService DanhGiaHQ => HttpContext.RequestServices.GetRequiredService<IDanhGiaHieuQuaService>();

    private Guid? DgTaiKhoanHienTai()
    {
        var id = HttpContext.User.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name)?.Value;
        return Guid.TryParse(id, out var g) ? g : null;
    }

    private bool DgQuanTri(Guid taiKhoanId)
    {
        var tkService = HttpContext.RequestServices.GetRequiredService<ITAIKHOANService>();
        var pq = tkService.GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = taiKhoanId });
        return !pq.Error && pq.Data != null
            && pq.Data.Any(x => x.IsXem && string.Equals(x.ControllerName, "payrollcontroller", StringComparison.OrdinalIgnoreCase));
    }

    private IActionResult DgTra(Func<Guid, bool, BaseResponse<object>> viec, string ten)
    {
        var tk = DgTaiKhoanHienTai();
        if (tk == null) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Không xác định được tài khoản đăng nhập."));
        var kq = viec(tk.Value, DgQuanTri(tk.Value));
        if (!kq.Error) return Ok(new ApiOkResponse(kq.Data));
        LogError(string.Format("{0} / Lỗi {1}", HttpContext.User.Identity?.Name, ten), new Exception(kq.Message));
        return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
    }

    [HttpPost, Route("danhgia-chi-tiet")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult DanhGiaChiTiet(DanhGiaHieuQuaRequest request)
        => DgTra((tk, qt) => DanhGiaHQ.ChiTiet(request, tk, qt), "DanhGiaChiTiet");

    [HttpPost, Route("danhgia-luu")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult DanhGiaLuu(DanhGiaHieuQuaRequest request)
        => DgTra((tk, qt) => DanhGiaHQ.Luu(request, tk, HttpContext.User.Identity?.Name ?? "system", qt), "DanhGiaLuu");

    [HttpPost, Route("danhgia-ca-nhan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult DanhGiaCaNhan(DanhGiaHieuQuaRequest request)
        => DgTra((tk, qt) => DanhGiaHQ.CaNhan(request, tk, qt), "DanhGiaCaNhan");

    [HttpPost, Route("danhgia-nhom")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult DanhGiaNhom(DanhGiaHieuQuaRequest request)
        => DgTra((tk, qt) => DanhGiaHQ.Nhom(request, tk, qt), "DanhGiaNhom");
}
