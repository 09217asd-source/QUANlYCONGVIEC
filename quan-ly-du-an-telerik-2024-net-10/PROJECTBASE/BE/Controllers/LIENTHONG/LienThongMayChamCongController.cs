using BE.Helper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.LIENTHONG.Dtos;
using MODELS.LIENTHONG.Requests;
using REPONSITORY.HETHONG;
using REPONSITORY.LIENTHONG.MAYCHAMCONG;

namespace BE.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class LienThongMayChamCongController : BaseController<LienThongMayChamCongController>
    {
        INotificationHub _notificationHub;
        ILIENTHONGMAYCHAMCONGService _service;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public LienThongMayChamCongController(INotificationHub notificationHub, ILIENTHONGMAYCHAMCONGService service, IWebHostEnvironment webHostEnvironment)
        {
            _notificationHub = notificationHub;
            _service = service;
            _webHostEnvironment = webHostEnvironment;
        }


        // 15/12/2026 (MAYTT-1512): trước đây để NONE — ai đăng nhập cũng ghi được công cho mã bất kỳ → cần đúng quyền như check-in
        [HttpGet, Route("check-in-get")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult CheckInGet(PostDataThongTinChamCongRequest request) => NhanLuot(request);

        /// <summary>Máy chấm công (trigger BioTime) gọi mỗi lượt. GIỮ NGUYÊN địa chỉ + dữ liệu vào / ra. Gửi lại bao nhiêu lần cũng chỉ một lượt.</summary>
        [HttpPost, Route("check-in")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult CheckIn(PostDataThongTinChamCongRequest request) => NhanLuot(request);

        private IActionResult NhanLuot(PostDataThongTinChamCongRequest request)
        {
            var goc = _webHostEnvironment.ContentRootPath;
            MayChamCongNhan.GhiNhatKy(goc, "Request: " + Newtonsoft.Json.JsonConvert.SerializeObject(request));   // trước khi ghi CSDL: lỗi gì cũng còn dấu vết để đồng bộ lại
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                LogInfo(HttpContext.User.Identity.Name + " / CheckInRequest", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(request)));

                var result = _service.CheckIn(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                MayChamCongNhan.BaoCoMoi(_notificationHub);
                return Ok(new ApiOkResponse(result));
            }
            catch (Exception ex)
            {
                MayChamCongNhan.GhiNhatKy(goc, "Loi: " + ex.Message);
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CheckIn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>15/12/2026: nhận nhiều lượt một lần (tối đa 2.000) — cùng cấu trúc từng phần tử với check-in. Trả số lượt mới / trùng / chưa gắn mã / sai giờ.</summary>
        [HttpPost, Route("check-in-lo")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult CheckInLo([FromBody] List<PostDataThongTinChamCongRequest> request)
        {
            var goc = _webHostEnvironment.ContentRootPath;
            try
            {
                if (request == null || request.Count == 0) throw new Exception("Không có lượt chấm nào.");
                if (request.Count > 2000) throw new Exception("Tối đa 2.000 lượt mỗi lần gửi.");
                MayChamCongNhan.GhiNhatKy(goc, string.Join(Environment.NewLine, request.Select(x => "Request: " + Newtonsoft.Json.JsonConvert.SerializeObject(x))));
                var kq = _service.CheckInLo(request);
                if (kq.Error) throw new Exception(kq.Message);
                if (kq.Data.CoMoi) MayChamCongNhan.BaoCoMoi(_notificationHub);
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CheckInLo"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-congviec")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListCongViec(GetListCongViecFromChamCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListCongViec(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListCongViec"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("xacnhancongviec-for-all")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult XacNhanCongViecForAll(XacNhanCongViecFromChamCongForAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.XacNhanCongViecForAll(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    LogInfo(HttpContext.User.Identity.Name + " / XacNhanCongViecForAll", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data, true, result.StatusCode, result.Message));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi XacNhanCongViecForAll"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
