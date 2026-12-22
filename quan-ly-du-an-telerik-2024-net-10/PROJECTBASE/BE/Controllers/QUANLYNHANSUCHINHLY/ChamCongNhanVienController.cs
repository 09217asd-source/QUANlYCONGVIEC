using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using REPONSITORY.QUANLYNHANSUCHINHLY.CHAMCONGCHINHLY;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 10/12/2026 — chủ dự án «sửa tên view ChamCongChinhLy thành ChamCongNhanVien» (đổi hẳn controller + view). Khoá quyền giữ «chamcongchinhlycontroller»
    //   (DỮ LIỆU DB: PHANQUYEN, SYS_MENU.ControllerName, fn_CL_CHAMNHANH_Quyen…) qua [TenControllerCu]; API nhận cả đường mới lẫn cũ (FE / BE deploy lệch vẫn chạy).
    [TenControllerCu("chamcongchinhly")]
    [Route("api/ChamCongNhanVien")]
    [Route("api/chamcongchinhly")]
    [ApiController]
    public partial class ChamCongNhanVienController : BaseController<ChamCongNhanVienController>
    {
        private readonly IChamCongChinhLyService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public ChamCongNhanVienController(IChamCongChinhLyService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost, Route("get-list-paging")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListPaging(GetListChamCongRequest request)
        {
            try
            {
                if (request?.DuAnId != null && request.DuAnId != Guid.Empty)   // 10/12/2026 phạm vi dự án: chọn thẳng dự án không được giao → chặn («Tất cả dự án» SP đã tự lọc)
                { var pv = PhamViDuAn.Loi(HttpContext, PhamViDuAn.XEM, request.DuAnId); if (pv != null) throw new Exception(pv); }
                request.UserName = HttpContext.User.Identity?.Name;   // 08/12: gán server-side để khoá «Tất cả dự án» theo dự án người quản lý chấm công
                var result = _service.GetList(request);
                if (result.Error)
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity?.Name} / Lỗi GetListPaging", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("delete-list")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult DeleteList(DeleteListRequest request)
        {
            try
            {
                var pvNs = PhamViDuAn.NhanSuDuocThaoTac(HttpContext, PhamViDuAn.SUA);   // 10/12/2026 phạm vi dự án: chỉ xoá giờ vào/ra người lao động thuộc dự án được giao
                if (pvNs != null && !_service.ThuocNhanSu(request?.Ids ?? new List<Guid>(), pvNs))
                    throw new Exception("Bạn chỉ xoá được dữ liệu chấm công của người lao động thuộc dự án được phân công quản lý chấm công.");
                var result = _service.DeleteList(request);
                if (result.Error)
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity?.Name} / Lỗi DeleteList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("download-template")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DownloadTemplate()
        {
            try
            {
                string fullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\ChinhLi\MauImportChamCongChinhLy.xlsx");
                if (!System.IO.File.Exists(fullPath))
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Không tìm thấy file mẫu."));
                return Ok(new ApiOkResponse(System.IO.File.ReadAllBytes(fullPath)));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity?.Name} / Lỗi DownloadTemplate", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("import")]
        [Consumes("multipart/form-data")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult Import([FromForm] IFormFile file)
        {
            try
            {
                if (file == null || file.Length == 0)
                    throw new Exception("Vui lòng chọn file Excel hợp lệ.");
                var result = _service.Import(file, PhamViDuAn.NhanSuDuocThaoTac(HttpContext, PhamViDuAn.SUA));   // 10/12/2026 phạm vi dự án: ngoài phạm vi thì bỏ qua dòng
                return Ok(new ApiOkResponse(result.Data, !result.Error, 200, result.Message));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity?.Name} / Lỗi Import", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
