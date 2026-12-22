using BE.Helper;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Request;
using MODELS.QUANLYNHANSUCHINHLY.Requests;
using REPONSITORY.QUANLYNHANSUCHINHLY;
using REPONSITORY.QUANLYNHANSUCHINHLY.BANGCONG;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    [Route("api/[controller]")]
    [ApiController]
    public class BangCongController : BaseController<BangCongController>
    {
        private readonly IBangCongService _service;

        public BangCongController(IBangCongService service)
        {
            _service = service;
        }
        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(PostBangCongRequests request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                // 10/12/2026 phạm vi dự án (BE/Helper/PhamViDuAn.cs): người chỉ quản lý theo phân công — chưa chọn dự án thì rỗng, dự án khác thì chặn
                if (request?.DuAnId == null || request.DuAnId == Guid.Empty)
                { if (BE.Helper.PhamViDuAn.Loi(HttpContext, BE.Helper.PhamViDuAn.XEM, null) != null) return Ok(new ApiOkResponse(new MODELS.BASE.GetListPagingResponse { PageIndex = 0, TotalRow = 0, Data = new List<object>() })); }
                else { var pv = BE.Helper.PhamViDuAn.Loi(HttpContext, BE.Helper.PhamViDuAn.XEM, request.DuAnId); if (pv != null) throw new Exception(pv); }
                var result = _service.GetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi BangCong GetList", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("get-nhan-su-by-noi-lam-viec-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListNhanSuByNoiLamViecId_Combobox(GetNhanSuComboboxRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListNhanSuByNoiLamViecId_Combobox(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    var nsPv = BE.Helper.PhamViDuAn.NhanSuDuocThaoTac(HttpContext, BE.Helper.PhamViDuAn.XEM);   // 10/12/2026 phạm vi dự án (route NONE): chỉ người lao động của dự án được giao
                    if (nsPv != null && result.Data != null) result.Data = result.Data.Where(x => Guid.TryParse(x.Value, out var g) && nsPv.Contains(g)).ToList();
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListNhanSuByNoiLamViecId_Combobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
