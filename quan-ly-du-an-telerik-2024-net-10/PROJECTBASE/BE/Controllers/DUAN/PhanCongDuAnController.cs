using BE.Helper;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.NOIDUNGYEUCAU.Requests;
using MODELS.DUAN.PHANCONGDUAN.Request;
using REPONSITORY.DUAN.NOIDUNGYEUCAU;
using REPONSITORY.DUAN.PHANCONGDUAN;

namespace BE.Controllers.DUAN
{
    [Route("api/[controller]")]
    [ApiController]
    public partial class PhanCongDuAnController : BaseController<PhanCongDuAnController>
    {
        IPHANCONGDUANService _service;

        public PhanCongDuAnController(IPHANCONGDUANService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(GetListPhanCongDuAnRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    // 12/12/2026 — chủ dự án «Ẩn ở BE»: màn mở cho mọi người (vai trò nền) → không có quyền xem hợp đồng (Kế toán / toàn quyền dự án / ceo,
                    // QuanLyDuAnController.XemHopDong) thì NULL «Giá trị HĐ», «Thu / chi» và mọi trường hợp đồng / tài chính từng dòng (như Quản lý dự án 09/12)
                    if (result.Data?.Data is List<MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuanLyDuAn> ds && !QuanLyDuAnController.XemHopDong(HttpContext))
                        foreach (var m in ds) QuanLyDuAnController.AnHopDong(m);
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-by-post")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetByPost(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetByPost(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    // 12/12/2026 — như get-list: ẩn hợp đồng / tài chính (update Phân công chỉ ghi danh sách nhân sự, không ghi các trường này)
                    if (result.Data != null && !QuanLyDuAnController.XemHopDong(HttpContext)) QuanLyDuAnController.AnHopDongForm(result.Data);
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetByPost"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult Update(PostPhanCongDuAnRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                // 06/12/2026: phân quyền phân công theo dự án (sp_DUAN_PHANCONG kiemtra) — chỉ chặn khi CEO bật kiểm soát
                var loiQuyen = KiemTraQuyenPhanCong(request.DuAnId);
                if (loiQuyen != null) throw new Exception(loiQuyen);
                var result = _service.Update(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / Update", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
