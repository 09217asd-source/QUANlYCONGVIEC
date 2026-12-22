using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.QUANLYDUAN;

namespace BE.Controllers.DUAN;

// 03/12/2026 — ghi phân loại DMCN cho đầu việc quy trình dự án (sau Lưu quy trình). Cùng quyền CAPNHAT «Quản lý dự án» như luu-quy-trinh.
public partial class QuanLyDuAnController
{
    [HttpPost, Route("luu-phan-loai")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuPhanLoai(PhanLoaiCongViecRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IPhanLoaiCongViecService>().Luu(r ?? new());
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
    }
}
