using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.THONGBAOCAPNHAT;
using System.Linq;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 07/12/2026 — api/cauhinhhethong/danhmuc-themnhanh: «＋ Thêm» danh mục ngay trong ô chọn của màn nghiệp vụ.
    // Quyền dùng chung (không tạo quyền mới): admin, hoặc có Thêm/Sửa ở chính danh mục, hoặc Thêm/Sửa ở MỘT màn nghiệp vụ dùng danh mục
    // (MODELS.COMMON.DanhMucThemNhanh.Goc). Chỉ thêm — sửa/xoá/gộp danh mục vẫn ở màn danh mục (chỉ admin).
    public partial class CauHinhHeThongController
    {
        [AttributePermission(Action = ActionType.NONE)]   // quyền kiểm bên trong (DanhMucThemNhanh.Goc)   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("danhmuc-themnhanh")]
        public IActionResult DmThemNhanh(DanhMucThemNhanhRequest r)
        {
            try
            {
                var loai = (r?.Loai ?? "").Trim().ToLowerInvariant();
                var goc = DanhMucThemNhanh.ControllerGoc(loai).Append(loai + "controller").ToList();
                if (!DanhMucThemNhanh.Goc.ContainsKey(loai)) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Danh mục này không cho thêm nhanh."));
                if (!goc.Any(c => AttributePermission.CoQuyen(HttpContext, c, ActionType.THEMMOI, ActionType.CAPNHAT)))
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Bạn chưa có quyền Thêm/Sửa ở màn dùng danh mục này."));
                var kq = HttpContext.RequestServices.GetRequiredService<IDanhMucThemNhanhService>().Them(r!);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
