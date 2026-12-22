using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using REPONSITORY.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG;

namespace BE.Controllers.NGHIEPVU.NHOMQUANLYNHANSU
{
    [Route("api/[controller]")]
    [ApiController]
    public class CHAMCONGController : BaseController<CHAMCONGController>
    {
        ICHAMCONGService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public CHAMCONGController(ICHAMCONGService service, IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }

        // 10/12/2026 — chấm công văn phòng ảnh hưởng lương: mọi route trước đây NONE → ai đăng nhập cũng gọi thẳng API sửa/xoá chấm công người khác.
        // Nay kiểm thủ công theo quyền 3 màn SẴN CÓ (không tạo quyền mới): Quản lý chấm công · Dữ liệu chấm công · Chấm công (gồm phân hệ Chấm công X-SB-PH).
        // Tự chấm (chamcongtaihientruong) giữ mở cho mọi người — người chấm luôn lấy từ token, không nhận NhanVienId từ request.
        private static readonly string[] MAN_CHAMCONG = { "quanlychamcong", "dulieuchamcong", "chamcong" };
        private bool CoQuyenMan(params ActionType[] thaoTac) => MAN_CHAMCONG.Any(c => AttributePermission.CoQuyen(HttpContext, c, thaoTac));
        private Guid TaiKhoanHienTaiId() => Guid.TryParse(HttpContext.User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value, out var id) ? id : Guid.Empty;
        private bool LaCuaMinh(Guid nhanVienId) => nhanVienId != Guid.Empty && nhanVienId == TaiKhoanHienTaiId();
        private IActionResult KhongCoQuyen(string viec) => Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Bạn không có quyền " + viec + " chấm công (cần quyền màn Quản lý chấm công / Dữ liệu chấm công)."));

        /// <summary>
        /// Lấy danh sách dữ liệu
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("get-list-paging")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListPaging(GetListChamCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListPaging(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }

            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPaging"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        /// <summary>
        /// Lấy danh sách dữ liệu chấm công của nhân viên thuộc người quản lý
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("get-list-paging-quanlychamcong")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListPaging_QuanLyChamCong(GetListChamCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListPaging_QuanLyChamCong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }

            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPaging"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("get-list-paging-quanlychamcong-lichsu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListPaging_QuanLyChamCong_LichSu(GetListChamCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                if (!CoQuyenMan(ActionType.XEM))   // 10/12/2026: lịch sử sửa chấm công người khác cần quyền Xem màn chấm công; không có thì chỉ xem bản ghi của mình
                {
                    var goc = _service.GetById(new GetByIdRequest { Id = request.LienKetId });
                    if (goc.Error || goc.Data == null || !LaCuaMinh(goc.Data.NhanVienId)) return KhongCoQuyen("xem");
                }
                var result = _service.GetListPaging_QuanLyChamCong_LichSu(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }

            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPaging"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        /// <summary>
        /// Lấy danh sách dữ liệu chấm công tài khoản đăng nhập
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("get-list-paging-cham-cong-tai-khoan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListChamCongTaiKhoan(GetListChamCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListChamCongTaiKhoan(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }

            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListChamCongTaiKhoan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>
        /// Xem chi tiết dữ liệu
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else if (!LaCuaMinh(result.Data.NhanVienId) && !CoQuyenMan(ActionType.XEM))
                {
                    return KhongCoQuyen("xem");
                }
                else
                {
                    LogInfo(HttpContext.User.Identity.Name + " / GetById", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>
        /// Xem chi tiết dữ liệu
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("get-by-post")]
        [AttributePermission(Action = ActionType.NONE)]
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
                else if (result.Data.IsEdit && !LaCuaMinh(result.Data.NhanVienId) && !CoQuyenMan(ActionType.XEM))
                {
                    return KhongCoQuyen("xem");
                }
                else
                {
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

        /// <summary>
        /// Thêm mới dữ liệu
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("insert")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Insert(PostChamCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                if (!CoQuyenMan(ActionType.THEMMOI)) return KhongCoQuyen("thêm");
                var result = _service.Insert(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / Insert", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //Syslog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>
        /// Cập nhật dữ liệu
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Update(PostChamCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                if (!CoQuyenMan(ActionType.CAPNHAT)) return KhongCoQuyen("sửa");
                // 10/12/2026 (thử BE thật trên DEV): Cập nhật «Dữ liệu chấm công» PROD cấp cho MỌI tài khoản (73/73) → kiểm trên chưa chặn được ai.
                // Sửa chấm công của NGƯỜI KHÁC (bản ghi gốc hoặc NhanVienId gửi lên) phải có Cập nhật «Quản lý chấm công» (PROD 13 người); của mình giữ như cũ.
                {
                    var goc = _service.GetById(new GetByIdRequest { Id = request.Id });
                    var cuaMinh = !goc.Error && goc.Data != null && LaCuaMinh(goc.Data.NhanVienId) && (request.NhanVienId == Guid.Empty || LaCuaMinh(request.NhanVienId));
                    if (!cuaMinh && !AttributePermission.CoQuyen(HttpContext, "quanlychamcong", ActionType.CAPNHAT)) return KhongCoQuyen("sửa");
                }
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

        /// <summary>
        /// Xóa danh sách dữ liệu
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("delete-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Delete(DeleteListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                if (!CoQuyenMan(ActionType.XOA)) return KhongCoQuyen("xoá");
                var result = _service.DeleteList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / Delete", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //Syslog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Delete"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>
        /// Chấm công tại hiện trường
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("chamcongtaihientruong")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChamCongTaiHienTruong(PostChamCongTaiHienTruongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ChamCongTaiHienTruong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / ChamCongTaiHienTruong", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //Syslog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ChamCongTaiHienTruong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        /// <summary>
        /// Chấm công tại hiện trường get by id
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("chamcongtaihientruong-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChamCongTaiHienTruong_GetById(MODELChamCongGetListPaging request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                if (!CoQuyenMan(ActionType.XEM))
                {
                    var goc = _service.GetById(new GetByIdRequest { Id = request.Id });
                    if (goc.Error || goc.Data == null || !LaCuaMinh(goc.Data.NhanVienId)) return KhongCoQuyen("xem");
                }
                var result = _service.ChamCongTaiHienTruong_GetById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / ChamCongTaiHienTruong_GetById", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //Syslog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ChamCongTaiHienTruong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        /// <summary>
        /// Thống kê kết quả chấm công cá nhân theo tháng
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("thongkeketquachamcongcanhan-theothang")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeKetQuaChamCongCaNhanTheoThang(GetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeKetQuaChamCongCaNhanTheoThang(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / ThongKeKetQuaChamCongCaNhanTheoThang", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //Syslog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeKetQuaChamCongCaNhanTheoThang"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
