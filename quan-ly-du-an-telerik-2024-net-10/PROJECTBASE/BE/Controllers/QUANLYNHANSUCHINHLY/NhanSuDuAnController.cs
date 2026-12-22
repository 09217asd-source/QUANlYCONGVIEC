using BE.Helper;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using MODELS.QUANLYNHANSUCHINHLY.Requests;
using REPONSITORY.QUANLYNHANSUCHINHLY;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 09/12/2026 — tên «dự án» tổng quát: lớp/URL/view/model/service là NhanSuDuAn. Khoá quyền giữ «nhansuchinhlycontroller» (DỮ LIỆU DB:
    //   PHANQUYEN, SYS_MENU.ControllerName, SP) — không đổi DB. Thuộc tính gắn cột/tham số SP (NhanSuChinhLyId, ListDataNhanSuChinhLy…) giữ nguyên.
    [TenControllerCu("nhansuchinhly")]   // chỉ để AttributePermission / DaCuaToiQuyen xét theo khoá cũ
    [Route("api/NhanSuDuAn")]
    [ApiController]
    public partial class NhanSuDuAnController : BaseController<NhanSuDuAnController>
    {
        private readonly INhanSuDuAnService _service;

        public NhanSuDuAnController(INhanSuDuAnService service)
        {
            _service = service;
        }
        [HttpPost, Route("nhan-su-chinh-ly-get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult NhanSuDuAnGetList(GetThongTinNhanSuRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                // 10/12/2026 phạm vi dự án (BE/Helper/PhamViDuAn.cs): người chỉ quản lý theo phân công — chưa chọn dự án thì danh sách rỗng, dự án khác thì chặn
                if (request?.DuAnId == null || request.DuAnId == Guid.Empty)
                { if (PhamViLoi(BE.Helper.PhamViDuAn.XEM, null) != null) return Ok(new ApiOkResponse(new MODELS.BASE.GetListPagingResponse { PageIndex = 0, TotalRow = 0, Data = new List<object>() })); }
                else { var pv = PhamViLoi(BE.Helper.PhamViDuAn.XEM, request.DuAnId); if (pv != null) throw new Exception(pv); }
                var result = _service.NhanSuDuAnGetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi NhanSuDuAn NhanSuDuAnGetListGetList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("nhan-su-chinh-ly-cong-viec-get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult NhanSuDuAnCongViecGetList(GetThongTinNhanSu_CongViecRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.NhanSuDuAnCongViecGetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi NhanSuDuAn NhanSuDuAnGetListGetList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("get-cong-viec-by-nhan-su")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetCongViecByNhanSu(GetByPostRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                if (request?.DuAnId != null && request.DuAnId != Guid.Empty) { var pv = PhamViLoi(BE.Helper.PhamViDuAn.XEM, request.DuAnId); if (pv != null) throw new Exception(pv); }   // 10/12/2026 phạm vi dự án (route NONE)
                var result = _service.GetCongViecByNhanSu(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi NhanSuDuAn GetCongViecByNhanSu", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("get-noi-lam-viec-by-nhan-su")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetNoiLamViecByNhanSu(GetByPostRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                if (request?.DuAnId != null && request.DuAnId != Guid.Empty) { var pv = PhamViLoi(BE.Helper.PhamViDuAn.XEM, request.DuAnId); if (pv != null) throw new Exception(pv); }   // 10/12/2026 phạm vi dự án (route NONE)
                var result = _service.GetNoiLamViecByNhanSu(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi NhanSuDuAn GetCongViecByNhanSu", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("insert-or-update")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult InsertOrUpdate(PostListDataChinhLyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                foreach (var daPv in (request?.ListDataNhanSuChinhLys ?? new()).Select(x => x.DuAnId).Distinct())   // 10/12/2026 phạm vi dự án
                { var pv = PhamViLoi(BE.Helper.PhamViDuAn.SUA, daPv); if (pv != null) throw new Exception(pv); }
                var result = _service.InsertOrUpdate(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                LogInfo($"{HttpContext.User?.Identity?.Name} / NhanSuDuAn InsertOrUpdate", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi NhanSuDuAn InsertOrUpdate", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
