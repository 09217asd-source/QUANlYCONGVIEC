using MODELS.DUAN.GIOCONG;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.PHANHOI.Requests;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using REPONSITORY.DUAN.QUANLYCONGVIEC;
using REPONSITORY.HETHONG;

namespace BE.Controllers.DUAN;

[Route("api/[controller]")]
[ApiController]
public partial class QuanLyCongViecController : BaseController<QuanLyCongViecController>
{
    private readonly IQUANLYCONGVIECService _service;
    private INotificationHub _notificationHub;

    public QuanLyCongViecController(IQUANLYCONGVIECService service, INotificationHub notificationHub)
    {
        _service = service;
        _notificationHub = notificationHub;
    }
    #region basic
    [HttpPost, Route("get-combo-box-trang-thai-new")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetComboBoxTrangThaiNew(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetComboBoxTrangThaiNew(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxTrangThaiNew"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-list-congvieccon-get-by-id")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetListPhanViecCon(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListPhanViecCon(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxTrangThaiNew"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-list-chi-tiet-congvieccon")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetListChiTiet(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListChiTiet(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListChiTiet"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("get-list")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetList(GetListQuanLyCongViecRequest request)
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
    #endregion

    #region QUANLYCONGVIEC_GETLIST_PHANVIEC 
    [HttpPost, Route("get-list-phan-viec")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListPhanViec(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListPhanViec(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    // ===== Phase 9 (30/11/2026): duyệt giờ công theo tuần. Quyền duyệt từng dòng do SP xét (chủ trì / kiểm tra / quản lý / ceo). =====
    [HttpPost, Route("gio-cong/get-list")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GioCongGetList(GioCongGetListRequest request)
    {
        try
        {
            var result = _service.GioCongGetList(request);
            if (result.Error) throw new Exception(result.Message);
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GioCongGetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("gio-cong/duyet")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GioCongDuyet(GioCongDuyetRequest request)
    {
        try
        {
            var result = _service.GioCongDuyet(request);
            if (result.Error) throw new Exception(result.Message);
            LogInfo(HttpContext.User.Identity.Name + " / GioCongDuyet", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(new { request.Duyet, request.Ids, result.Data?.SoDong })));
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GioCongDuyet"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    // Đếm 6 tab trạng thái màn Phân việc trong một lượt (sp_DUAN_QUANLYCONGVIEC_PhanViec_DemTab)
    [HttpPost, Route("dem-tab-phan-viec")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult DemTabPhanViec(GetListQuanLyCongViecRequest request)
    {
        try
        {
            var result = _service.DemTabPhanViec(request ?? new GetListQuanLyCongViecRequest());
            if (result.Error) throw new Exception(result.Message);
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DemTabPhanViec"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("get-list-phan-viec-from-chu-dau-tu")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListPhanViecFromChuDauTu(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListPhanViecFromChuDauTu(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region get-list-phan-viec-chu-dau-tu

    [HttpPost, Route("get-list-phan-viec-chu-dau-tu")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListChuDauTu(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListChuDauTu(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion
    [HttpPost, Route("get-tong")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult Tong()
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.Tong();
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }






    [HttpPost, Route("get-by-id")]
    [AttributePermission(Action = ActionType.XEM)]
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
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetById"), ex);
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

    private string DiaChiIpKhach()
    {
        var xff = Request.Headers["X-Forwarded-For"].FirstOrDefault();
        if (!string.IsNullOrWhiteSpace(xff)) return xff.Split(',')[0].Trim();
        return HttpContext.Connection.RemoteIpAddress?.ToString() ?? "";
    }

    // Nhận vị trí GPS lúc đăng nhập để người khác cùng IP dùng lại
    [HttpPost, Route("luu-vi-tri-truy-cap")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult LuuViTriTruyCap(MODELS.DUAN.QUANLYDUAN.Dtos.LuuToaDoChuDauTuRequest request)
    {
        if (request?.Lat != null && request.Lon != null) _service.GhiViTriTruyCap(DiaChiIpKhach(), request.Lat.Value, request.Lon.Value, request.DoChinhXac);
        return Ok(new ApiOkResponse(result: null, success: true, statusCode: (int)MODELS.COMMON.StatusCode.Success, message: ""));
    }

    [HttpPost, Route("insert")]
    [AttributePermission(Action = ActionType.THEMMOI)]
    public IActionResult Insert(PostQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            // Vị trí việc: có GPS thì ghi nhận theo IP; không có thì lấy theo người cùng IP (ưu tiên chấm công)
            var ipKhach = DiaChiIpKhach();
            if (request.LAT.HasValue && request.LON.HasValue) _service.GhiViTriTruyCap(ipKhach, request.LAT.Value, request.LON.Value);
            else { var vt = _service.ViTriTheoIp(ipKhach); if (vt.HasValue) { request.LAT = vt.Value.Lat; request.LON = vt.Value.Lon; } }
            var result = _service.Insert(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                if (result.Data.listAssignName.Count() > 0)
                {
                    foreach (var item in result.Data.listAssignName)
                    {
                        _notificationHub.SendMessage(new MODELNotification
                        {
                            NguoiGui = HttpContext.User.Identity.Name,
                            NguoiNhan = item,
                            Message = "Bạn có việc mới: " + result.Data.TenCongViec,
                            Action = "GIAOVIEC"   // 03/12/2026: FE đọc lại khung Nhắc việc (thẻ mô tả + nút Xử lý ngay)
                        });
                    }
                }
                LogInfo(HttpContext.User.Identity.Name + " / Insert", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    #region InsertKeHoach
    [HttpPost, Route("insert-ke-hoach")]
    [AttributePermission(Action = ActionType.THEMMOI)]
    public IActionResult InsertKeHoach(PostQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.InsertKeHoach(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / InsertKeHoach", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi InsertKeHoach"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    [HttpPost, Route("update")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult Update(PostQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.Update(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                if (result.Data.AssignName != null)
                {
                    _notificationHub.SendMessage(new MODELNotification
                    {
                        NguoiGui = HttpContext.User.Identity.Name,
                        NguoiNhan = result.Data.AssignName,
                        Message = "Bạn được chuyển xử lý: " + result.Data.TenCongViec,
                        Action = "GIAOVIEC"   // 03/12/2026
                    });
                }
                if (result.Data.listAssignName.Count() > 0)
                {
                    foreach (var item in result.Data.listAssignName)
                    {
                        _notificationHub.SendMessage(new MODELNotification
                        {
                            NguoiGui = HttpContext.User.Identity.Name,
                            NguoiNhan = item,
                            Message = "Bạn có việc mới: " + result.Data.TenCongViec,
                            Action = "GIAOVIEC"   // 03/12/2026: FE đọc lại khung Nhắc việc (thẻ mô tả + nút Xử lý ngay)
                        });
                    }

                }
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Update", new Exception(TomTat(result.Data)));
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



    #region Xac nhan nhanh
    [HttpPost, Route("xac-nhan-nhanh")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult XacNhanNhanh(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.XacNhanNhanh(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / XacNhanNhanh", new Exception(TomTat(result.Data)));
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
    #endregion




    #region UpdateKeHoach
    [HttpPost, Route("update-ke-hoach")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult UpdateKeHoach(PostQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.UpdateKeHoach(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / UpdateShort", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateShort"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    [HttpPost, Route("delete")]
    [AttributePermission(Action = ActionType.XOA)]
    public IActionResult Delete(DeleteRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.Delete(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Delete", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Delete"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("delete-list")]
    [AttributePermission(Action = ActionType.XOA)]
    public IActionResult DeleteList(DeleteListRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.DeleteList(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / DeleteList", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-all-combo-box")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboBox(PostQuanLyCongViecGetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllComboBox(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxTrangThai"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("get-all-combo-box-with-du-an")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboBoxWithDuAN(PostQuanLyCongViecGetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllComboBoxWithDuAn(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxTrangThai"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("get-combo-box-trang-thai")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetComboBoxTrangThai(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetComboBoxTrangThai(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxTrangThai"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-combo-box-trang-thai-by-username")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetComboBoxTrangThaiForUserName(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetComboBoxTrangThaiForUserName(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxTrangThai"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("tong-so-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTongSoCongViec(PostTongSoCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetTongSoCongViec(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get tong so cong viec"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }

    }

    [HttpPost, Route("tong-so-gio-cong")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTongSoGioCong(PostTongSoCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetTongSoGioCongTrongCongViec(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get tong so cong viec"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }

    }

    [HttpPost, Route("get-all-combo-box-chi-tiet-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboBoxChiTietCongViec(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllForComboboxChiTietCongViec(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxChiTiet"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("get-combo-box-trang-thai-from-date")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetComboBoxTrangThaiFromDate(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetComboBoxTrangThaiFromDate(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxTrangThaiFromDate"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #region dashboard
    [HttpPost, Route("get-thongkesogiocongrequest-default")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetThongKeSoGioCongRequestDefault(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetThongKeSoGioCongRequestDefault(request); // BaseResponse<GetThongKeSoGioCongRequest>

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetThongKeSoGioCongRequestDefault", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-danh-sach-cap-duoi-dashboard")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetDanhSachCapDuoiDashboard(GetListPagingRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetDanhSachCapDuoiDashboard(request); //

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetDanhSachCapDuoiDashboard", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("get-employee-summary")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetEmployeeSummary(GetThongKeSoGioCongRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetEmployeeSummary(request); // BaseResponse<EmployeeDashboardSummaryDto>

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetEmployeeSummary", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-employee-priority-tasks")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetEmployeePriorityTasks(GetThongKeSoGioCongRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetEmployeePriorityTasks(request);

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetEmployeePriorityTasks", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-employee-trend")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetEmployeeTrend(GetThongKeSoGioCongRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetEmployeeTrend(request); // BaseResponse<List<TrendPointDto>>

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetEmployeeTrend", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-team-ranking")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTeamRanking(GetThongKeSoGioCongRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetTeamRanking(request); // BaseResponse<List<RankingRowDto>>

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetTeamRanking", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-manager-summary")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetManagerSummary(GetThongKeSoGioCongRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetManagerSummary(request); // BaseResponse<ManagerSummaryDto>

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetManagerSummary", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-project-health")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetProjectHealth(GetThongKeSoGioCongRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetProjectHealth(request); // BaseResponse<List<ProjectHealthRowDto>>

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetProjectHealth", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-work-load")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetWorkload(GetThongKeSoGioCongRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetWorkload(request); // BaseResponse<List<WorkloadRowDto>>

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetWorkload", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-manager-alerts")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetManagerAlerts(GetThongKeSoGioCongRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));

            var result = _service.GetManagerAlerts(request); // BaseResponse<List<AlertDto>>

            if (result.Error) throw new Exception(result.Message);

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity.Name} / Lỗi GetManagerAlerts", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-thong-tin-Cong-viec-sau-cung")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetThongTinCongViecSauCung(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetThongTinCongViecSauCung(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetThongTinCongViecSauCung"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region

    [HttpPost, Route("get-list-phan-viec-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListPhanViecDuAn(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListPhanViecDuAn(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion



    #region GetListBaoCao

    [HttpPost, Route("get-list-bao-cao")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListBaoCao(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListBaoCao(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-list-bao-cao-chi-tiet")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListBaoCaoChiTiet(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListBaoCaoChiTiet(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region
    [HttpPost, Route("get-thong-tin-from-doi-tuong")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetThongTinFromDoiTuong(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetThongTinFromDoiTuong(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion
    #region GetByPostFromKeHoach
    [HttpPost, Route("get-by-post-from-ke-hoach")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetByPostFromKeHoach(PostQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetByPostFromKeHoach(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetByPost"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region GetListCongViecLapKeHoach
    [HttpPost, Route("get-list-cong-viec-lap-ke-hoach")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListCongViecLapKeHoach(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListCongViecLapKeHoach(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListCongViecLapKeHoach"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region GetListBuocThucHien
    [HttpPost, Route("get-list-buoc-thuc-hien")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListBuocThucHien(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListBuocThucHien(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListCongViecLapKeHoach"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion




    #region ImportKeHoachBatch
    [HttpPost, Route("import-ke-hoach-batch")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult ImportKeHoachBatch(PostQuanLyCongViecImportBatchRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            // 10/12/2026: trước đây không kiểm quyền — ai cũng import được công việc vào dự án bất kỳ. Nay: quyền Thêm của màn Kế hoạch (nơi gọi import)
            // hoặc Thêm Quản lý công việc (import = thêm công việc), hoặc chủ trì đúng dự án đó.
            if (!(AttributePermission.CoQuyen(HttpContext, "kehoach", ActionType.THEMMOI) || AttributePermission.CoQuyen(HttpContext, "quanlycongviec", ActionType.THEMMOI)
                  || ChuTriQuyen.LaChuTri(HttpContext, request?.DuAnId, ActionType.THEMMOI)))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Bạn không có quyền import công việc vào kế hoạch dự án này."));

            var result = _service.ImportKeHoachBatch(request);
            if (result.Error) throw new Exception(result.Message);

            LogInfo($"{HttpContext.User.Identity?.Name} / ImportKeHoachBatch",
                new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(new { result.Data.Ok, result.Data.Fail })));

            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError($"{HttpContext.User.Identity?.Name} / Lỗi ImportKeHoachBatch", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region GetInfoCongViec
    [HttpPost, Route("get-info-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetInfoCongViec(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetInfoCongViec(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetInfoCongViec"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region GetListDuyetCongViecCon
    [HttpPost, Route("get-list-duyet-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetListDuyetCongViecCon(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListDuyetCongViecCon(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListDuyetCongViecCon"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region GetListEditCongViecCon
    [HttpPost, Route("get-list-edit-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetListEditCongViecCon(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListEditCongViecCon(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListDuyetCongViecCon"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region UpdateCongViecCon
    [HttpPost, Route("update-cong-viec-con")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult UpdateCongViecCon(PostQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.UpdateDanhSachCongViecCon(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                if (result.Data.AssignName != null)
                {
                    _notificationHub.SendMessage(new MODELNotification
                    {
                        NguoiGui = HttpContext.User.Identity.Name,
                        NguoiNhan = result.Data.AssignName,
                        Message = "Bạn được chuyển xử lý: " + result.Data.TenCongViec,
                        Action = "GIAOVIEC"   // 03/12/2026
                    });
                }
                if (result.Data.listAssignName.Count() > 0)
                {
                    foreach (var item in result.Data.listAssignName)
                    {
                        _notificationHub.SendMessage(new MODELNotification
                        {
                            NguoiGui = HttpContext.User.Identity.Name,
                            NguoiNhan = item,
                            Message = "Bạn có việc mới: " + result.Data.TenCongViec,
                            Action = "GIAOVIEC"   // 03/12/2026: FE đọc lại khung Nhắc việc (thẻ mô tả + nút Xử lý ngay)
                        });
                    }

                }
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Update", new Exception(TomTat(result.Data)));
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

    #endregion

    #region PostCongViecConNew
    [HttpPost, Route("post-cong-viec-con-new")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult PostCongViecConNew(PostQuanLiCongViec_ChiTietRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.PostCongViecConNew(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / PostCongViecConNew", new Exception(TomTat(result.Data)));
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

    #endregion

    #region PheDuyetCongViecCon
    [HttpPost, Route("phe-duyet-cong-viec-con")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult PheDuyetCongViecCon(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.PheDuyetCongViecCon(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / PheDuyetCongViecCon", new Exception(TomTat(result.Data)));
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

    #endregion

    #region XoaCongViecCon
    [HttpPost, Route("xoa-cong-viec-con")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult XoaCongViecCon(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.XoaCongViecCon(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / XoaCongViecCon", new Exception(TomTat(result.Data)));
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

    #endregion

    #region CapNhatTruongViecCon (02/12/2026 — tự lưu một trường của một/nhiều việc con)
    [HttpPost, Route("cap-nhat-truong-viec-con")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult CapNhatTruongViecCon(CapNhatTruongViecConRequest request)
    {
        try
        {
            var result = _service.CapNhatTruongViecCon(request);
            if (result.Error) throw new Exception(result.Message);
            LogInfo(HttpContext.User.Identity.Name + " / CapNhatTruongViecCon " + request?.Truong + " x" + (request?.Ids?.Count ?? 0), new Exception(TomTat(result.Data)));
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CapNhatTruongViecCon"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region CapNhatCongViecCon
    [HttpPost, Route("cap-nhat-cong-viec-con")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult CapNhatCongViecCon(PostQuanLiCongViec_ChiTietRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.CapNhatCongViecCon(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / PheDuyetCongViecCon", new Exception(TomTat(result.Data)));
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

    #endregion
    #region ThongKeXuLyCongViec
    [HttpPost, Route("thong-ke-xu-ly-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult ThongKeXuLyCongViec(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.ThongKeXuLyCongViec(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / ThongKeXuLyCongViec", new Exception(TomTat(result.Data)));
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

    #endregion



    #region Cay luan chuyen/cay thoi gian
    [HttpPost, Route("get-luan-chuyen-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetLuanChuyenCongViec(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetLuanChuyenCongViec(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetLuanChuyenCongViec", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetLuanChuyenCongViec"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-tree-luan-chuyen")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTreeLuanChuyen(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetTreeLuanChuyen(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetTreeLuanChuyen", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTreeLuanChuyen"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("get-chi-tiet-hoat-dong-du-an")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetChiTietHoatDongDuAn(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetChiTietHoatDongDuAn(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetTreeLuanChuyenDuAn", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTreeLuanChuyen"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion




    #region quan ly nhac viec Reminder

    [HttpPost, Route("get-top-bar-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTopbarAsync(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetTopbarAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetTopbarAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTopbarAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }





    [HttpPost, Route("toggle-pin-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TogglePinAsync(PostQuanLyCongViecGetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.TogglePinAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / TogglePinAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi TogglePinAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("mark-read-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult MarkReadAsync(PostQuanLyCongViecGetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.MarkReadAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / MarkReadAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi MarkReadAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("snooze-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult SnoozeAsync(PostQuanLyCongViecGetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.SnoozeAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / SnoozeAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SnoozeAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("get-advanced-dashboard-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAdvancedDashboardAsync(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAdvancedDashboardAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetAdvancedDashboardAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAdvancedDashboardAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-login-reminder-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetLoginReminderAsync(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetLoginReminderAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetLoginReminderAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetLoginReminderAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion



    #region Kanban giao viec update new QuanLyCongViecPro
    [HttpPost, Route("get-kanban-board-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetKanbanBoardAsync(PostKanban param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetKanbanBoardAsync(param);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetKanbanBoardAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTopbarAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("move-status-main")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult MoveStatusMain(PostKanban param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.MoveStatusMain(param);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / MoveStatusMain", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi MoveStatusMain"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("move-status-detail")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult MoveStatusDetail(PostKanban param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.MoveStatusDetail(param);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / MoveStatusDetail", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi MoveStatusDetail"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("Get-Cong-Viec-For-Edit-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetCongViecForEditAsync(GetByIdRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetCongViecForEditAsync(param);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetCongViecForEditAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCongViecForEditAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    #region MoLaiCongViec
    [HttpPost, Route("mo-lai-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult MoLaiCongViec(PostMoLaiCongViec param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.MoLaiCongViec(param);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / MoLaiCongViec", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi MoLaiCongViec"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region HoanThanhViecChinh
    [HttpPost, Route("hoan-thanh-viec-chinh")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult HoanThanhViecChinh(GetByIdRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.HoanThanhViecChinh(param);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / HoanThanhViecChinh", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi HoanThanhViecChinh"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    [HttpPost, Route("Get-Luan-Chuyen-Tree-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetLuanChuyenTreeAsync(Guid congViecId)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetLuanChuyenTreeAsync(congViecId);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetLuanChuyenTreeAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetLuanChuyenTreeAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("Get-Chi-Tiet-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetChiTietAsync(Guid congViecId)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetChiTietAsync(congViecId);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetChiTietAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetChiTietAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("Get-Loi-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetLoiAsync(Guid chiTietCongViecId)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetLoiAsync(chiTietCongViecId);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetLoiAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetLoiAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("Get-Phan-Hoi-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetPhanHoiAsync(Guid chiTietCongViecId)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetPhanHoiAsync(chiTietCongViecId);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetPhanHoiAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPhanHoiAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("Save-Cong-Viec-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult SaveCongViecAsync(PostQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.SaveCongViecAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / SaveCongViecAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveCongViecAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("giao-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GiaoViec(GiaoViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GiaoViec(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GiaoViec", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveCongViecAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("chuyen-nguoi-test")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult SaveChuyenNguoiTest(PostChuyenNguoiTestRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.SaveChuyenNguoiTest(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / SaveChuyenNguoiTest", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveChuyenNguoiTest"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("save-bao-cao-test-loi")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult SaveBaoCaoTestLoi(PostQuanLyCongViec_LoiRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.SaveBaoCaoTestLoi(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / SaveChuyenNguoiTest", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveChuyenNguoiTest"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("save-ket-qua-test")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult SaveKetQuaTest(PostQuanLyCongViec_LoiRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.SaveKetQuaTest(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / SaveChuyenNguoiTest", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveChuyenNguoiTest"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("pass-test")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult PassTest(PassTestRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.PassTest(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / PassTest", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi PassTest"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    #region GuiTest
    [HttpPost, Route("gui-test")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GuiTest(PostChuyenNguoiTestRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GuiTest(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GuiTest", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GuiTest"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region BatDauCongViec
    [HttpPost, Route("bat-dau-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult BatDauCongViec(BatDauCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.BatDauCongViec(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / BatDauCongViec", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi BatDauCongViec"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    [HttpPost, Route("tra-loi-test")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TraLoiTest(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.TraLoiTest(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / TraLoiTest", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi TraLoiTest"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("Save-Chi-Tiet-Async")]
    [AttributePermission(Action = ActionType.XEM, Controller = "QuanLiCongViecChiTiet")]
    public IActionResult SaveChiTietAsync(PostQuanLiCongViec_ChiTietRequest request)
    {
        try
        {
            var action = request.Id == Guid.Empty ? ActionType.THEMMOI : ActionType.CAPNHAT;
            if (!AttributePermission.CoQuyen(HttpContext, "QuanLiCongViecChiTiet", action))
                return Ok(new ApiResponse(false, 403, "Bạn không có quyền thêm hoặc sửa công việc chi tiết."));
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.SaveChiTietAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / SaveChiTietAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveChiTietAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("Save-Loi-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult SaveLoiAsync(PostQuanLyCongViec_LoiRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.SaveLoiAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / SaveLoiAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveLoiAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("Save-Phan-Hoi-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult SavePhanHoiAsync(PostPhanHoiRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.SavePhanHoiAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / SavePhanHoiAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SavePhanHoiAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("duyet-viec-chi-tiet-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult DuyetViecChiTietAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.DuyetViecChiTietAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / DuyetViecChiTietAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DuyetViecChiTietAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("xoa-viec-chi-tiet-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult XoaViecChiTietAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.XoaViecChiTietAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / XoaViecChiTietAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi XoaViecChiTietAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("xoa-viec-chinh-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult XoaViecChinhAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.XoaViecChinhAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / XoaViecChiTietAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi XoaViecChiTietAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("ket-thuc-cong-viec-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult KetThucCongViecAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.KetThucCongViecAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / KetThucCongViecAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi XoaViecChiTietAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("cap-nhat-fix")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult CapNhatFix(PostCapNhatFixRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.CapNhatFix(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / CapNhatFix", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CapNhatFix"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-fix-info")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetFixInfo(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetFixInfo(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetFixInfo", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetFixInfo"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("gui-lai-test")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GuiLaiTest(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GuiLaiTest(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GuiLaiTest", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GuiLaiTest"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }




    [HttpPost, Route("move-status")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult MoveStatus(PostMoveStatus request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.MoveStatus(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / MoveStatus", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi MoveStatus"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("move-status-loi")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult MoveStatusLoi(MoveStatusLoiRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.MoveStatusLoi(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / MoveStatusLoi", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi MoveStatusLoi"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("Move-Task-Status-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult MoveTaskStatusAsync(Guid congViecId, int trangThaiId, Guid? assignTo)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.MoveTaskStatusAsync(congViecId, trangThaiId, assignTo);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / MoveTaskStatusAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi MoveTaskStatusAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("Approve-Task-Async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult ApproveTaskAsync(Guid congViecId, bool approved, bool isCEO, bool isTruongPhong)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.ApproveTaskAsync(congViecId, approved, isCEO, isTruongPhong);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / ApproveTaskAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ApproveTaskAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion





    #region kanban v2

    [HttpPost, Route("get-current-user-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetCurrentUserCongViec(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetCurrentUserCongViec();

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetCurrentUserCongViec", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCurrentUserCongViec"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-board-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetBoardAsync(KanbanBoardFilterRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetBoardAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetBoardAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetBoardAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-users-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetUsersAsync(Guid? DuAnId)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetUsersAsync(DuAnId);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetUsersAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetUsersAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("get-task-detail-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTaskDetailAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetTaskDetailAsync(request.Id);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetTaskDetailAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaskDetailAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("create-chi-tiet-task-async")]
    [AttributePermission(Action = ActionType.THEMMOI)]
    public IActionResult CreateChiTietTaskAsync(CreateChiTietTaskRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.CreateChiTietTaskAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / CreateChiTietTaskAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CreateChiTietTaskAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("update-status-async")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult UpdateStatusAsync(UpdateTaskStatusRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.UpdateStatusAsync(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / UpdateStatusAsync", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateStatusAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region dashboard cv
    [HttpPost, Route("get-dashboard")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult GetDashboardPhanViec(GetPhanViecDashboardRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetDashboardPhanViec(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetDashboardPhanViec", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDashboardPhanViec"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region Thong tin ve du an khi tao viec
    [HttpPost, Route("get-hover-preview")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetProjectHoverPreview(GetProjectHoverPreviewRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetProjectHoverPreview(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetProjectHoverPreview", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetProjectHoverPreview"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion
    #region lich su thao tac cong viec
    [HttpPost, Route("get-lichsu-tonghop")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetLichSuTongHop(GetLichSuTongHopRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetLichSuTongHop(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetLichSuTongHop", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetProjectHoverPreview"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region Loc cong viec theo du an
    [HttpPost, Route("get-duan-thamgia")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetListDuAnThamGia(GetDuAnThamGiaRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListDuAnThamGia(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetListDuAnThamGia", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListDuAnThamGia"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("get-chitietduan-thamgia")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetChiTietDuAnThamGia(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetChiTietDuAnThamGia(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetChiTietDuAnThamGia", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListDuAnThamGia"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region Nhac viec du kien
    [HttpPost, Route("get-nhacviec-dukien")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetNhacViecDuKien(GetNhacViecDuKienRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetNhacViecDuKien(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetNhacViecDuKien", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetNhacViecDuKien"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-nhacviec-daxem")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult DanhDauNhacViecDaXem(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.DanhDauNhacViecDaXem(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / DanhDauNhacViecDaXem", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DanhDauNhacViecDaXem"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region quản lý file cho du an
    [HttpPost, Route("get-tep-congviecduan")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTepCongViecDuAn(GetTepCongViecDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetTepCongViecDuAnTree(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetTepCongViecDuAn", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTepCongViecDuAn"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region Dashboard công việc cá nhân
    [HttpPost, Route("get-canhan-viewmodel")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetCongViecCaNhanViewModel(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetCongViecCaNhanViewModel();

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetCongViecCaNhanViewModel", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCongViecCaNhanViewModel"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-canhan-dashboard")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetCongViecCaNhanDashboard(PersonalDashboardRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetCongViecCaNhanDashboard(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetCongViecCaNhanDashboard", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCongViecCaNhanViewModel"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-list-nhansuchamcong")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetListNhanSuChamCong(GetListNhanSuChamCongRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListNhanSuChamCong(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {

                LogInfo(HttpContext.User.Identity.Name + " / GetCongViecCaNhanDashboard", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }

        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCongViecCaNhanViewModel"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion
}
