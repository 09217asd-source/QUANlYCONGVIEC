using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYDUAN.Requests;
using REPONSITORY.DUAN.QUANLYDUAN;

namespace BE.Controllers.DUAN;

[Route("api/[controller]")]
[ApiController]
public class TheoDoiDuAnController : BaseController<TheoDoiDuAnController>
{
    private readonly IQUANLYDUANService _service;

    public TheoDoiDuAnController(IQUANLYDUANService service)
    {
        _service = service;
    }
    #region Quy trình, phương án hợp đồng theo quy chế
    private REPONSITORY.TAICHINH.QUANLYCHI.IQUANLYCHIService ChiService => HttpContext.RequestServices.GetRequiredService<REPONSITORY.TAICHINH.QUANLYCHI.IQUANLYCHIService>();

    // Chạy service, ghi log lỗi, trả theo khuôn chung
    private IActionResult Tra<T>(string ten, Func<MODELS.BaseResponse<T>> goi)
    {
        try
        {
            var result = goi();
            if (result.Error) throw new Exception(result.Message);
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi " + ten), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("phuong-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult PhuongAn(GetByIdRequest request) => Tra("PhuongAn", () => QuanLyDuAnController.LayPhuongAn(HttpContext, request?.Id));

    [HttpPost, Route("cau-hinh-hop-dong")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult CauHinhHopDong(GetByIdRequest request) => Tra("CauHinhHopDong", () => ChiService.CauHinhHopDong(request?.Id == Guid.Empty ? null : request?.Id));

    [HttpPost, Route("luu-cau-hinh")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuCauHinh(MODELS.TAICHINH.QUANLYCHI.Dtos.LuuCauHinhRequest request) => Tra("LuuCauHinh", () => ChiService.LuuCauHinh(request));

    [HttpPost, Route("chi-phi-cac-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ChiPhiCacDuAn() => Tra("ChiPhiCacDuAn", () => QuanLyDuAnController.XemChiPhi(HttpContext, out _) ? ChiService.ChiPhiCacDuAn() : new MODELS.BaseResponse<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELChiPhiTongHop> { Error = true, Message = "Bạn chưa được cấp quyền xem chi phí dự án." });

    // Chi phí công khai: ai xem được Theo dõi dự án đều xem được
    [HttpPost, Route("chi-phi-cong-khai")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ChiPhiCongKhai(GetByIdRequest request) => Tra("ChiPhiCongKhai", () => ChiService.ChiPhiCongKhai(request?.Id == Guid.Empty ? null : request?.Id));

    [HttpPost, Route("chi-phi-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ChiPhiDuAn(GetByIdRequest request) => Tra("ChiPhiDuAn", () => QuanLyDuAnController.XemChiPhi(HttpContext, out var luong) ? ChiService.ChiPhiDuAn(request.Id ?? Guid.Empty, luong) : new MODELS.BaseResponse<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELChiPhiDuAn> { Error = true, Message = "Bạn chưa được cấp quyền xem chi phí dự án." });

    [HttpPost, Route("quy-trinh")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult QuyTrinh(GetByIdRequest request) => Tra("QuyTrinh", () => _service.QuyTrinh(request.Id ?? Guid.Empty));

    [HttpPost, Route("quy-trinh-mau")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult QuyTrinhMau(MODELS.DUAN.QUANLYDUAN.Dtos.LayMauQuyTrinhRequest request) => Tra("QuyTrinhMau", () => _service.QuyTrinhMau(request));

    [HttpPost, Route("so-do")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult SoDo(GetByIdRequest request) => Tra("SoDo", () => _service.SoDoDuAn(request.Id ?? Guid.Empty));

    // Bản đồ dự án theo chủ đầu tư; ghim vị trí cần quyền cập nhật
    [HttpPost, Route("ban-do-chu-dau-tu")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult BanDoChuDauTu() => Tra("BanDoChuDauTu", () => _service.BanDoChuDauTu());

    [HttpPost, Route("luu-toa-do-chu-dau-tu")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuToaDoChuDauTu(MODELS.DUAN.QUANLYDUAN.Dtos.LuuToaDoChuDauTuRequest request) => Tra("LuuToaDoChuDauTu", () => _service.LuuToaDoChuDauTu(request));

    [HttpPost, Route("quy-trinh-tong-hop")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult QuyTrinhTongHop() => Tra("QuyTrinhTongHop", () => _service.QuyTrinhTongHop());

    [HttpPost, Route("luu-quy-trinh")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuQuyTrinh(MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhDuAn request) => Tra("LuuQuyTrinh", () => _service.LuuQuyTrinh(request));

    [HttpPost, Route("luu-mau-quy-trinh")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuMauQuyTrinh(MODELS.DUAN.QUANLYDUAN.Dtos.LuuMauQuyTrinhRequest request) => Tra("LuuMauQuyTrinh", () => _service.LuuMauQuyTrinh(request));

    [HttpPost, Route("ap-dung-quy-trinh")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult ApDungQuyTrinh(MODELS.DUAN.QUANLYDUAN.Dtos.ApDungQuyTrinhRequest request) => Tra("ApDungQuyTrinh", () => _service.ApDungQuyTrinh(request));

    #endregion

    #region Hồ sơ dự án, hồ sơ mẫu
    private REPONSITORY.DUAN.HOSODUAN.IHOSODUANService HoSoService => HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHOSODUANService>();
    private REPONSITORY.NGHIEPVU.HOSOMAU.IHOSOMAUService MauService => HttpContext.RequestServices.GetRequiredService<REPONSITORY.NGHIEPVU.HOSOMAU.IHOSOMAUService>();

    // Ngoài quyền của màn hình theo dõi còn xét quyền của chức năng hồ sơ dự án, hồ sơ mẫu
    private bool Co(string ten, Func<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen, bool> dk)
    {
        var claim = User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
        if (!Guid.TryParse(claim, out var userId)) return false;
        var quyen = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
        return !quyen.Error && quyen.Data != null && quyen.Data.Any(x => string.Equals(x.ControllerName, ten, StringComparison.OrdinalIgnoreCase) && dk(x));
    }
    private bool XemHoSo => Co("hosoduancontroller", x => x.IsXem) || Co("cayhosoduancontroller", x => x.IsXem);
    private bool SuaHoSo => Co("hosoduancontroller", x => x.IsCapNhat);
    private bool SuaMauHoSo => Co("hosomaucontroller", x => x.IsCapNhat);
    private static MODELS.BaseResponse<T> Can<T>(bool duoc, string viec, Func<MODELS.BaseResponse<T>> goi) => duoc ? goi() : new MODELS.BaseResponse<T> { Error = true, Message = "Bạn chưa được cấp quyền " + viec + "." };

    [HttpPost, Route("ho-so")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HoSo(GetByIdRequest request) => Tra("HoSo", () => Can(XemHoSo, "xem hồ sơ dự án", () => { var r = HoSoService.HoSo(request.Id ?? Guid.Empty); if (!r.Error) { r.Data.Sua = SuaHoSo; r.Data.SuaMau = SuaMauHoSo; } return r; }));

    [HttpPost, Route("ho-so-tong-hop")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HoSoTongHop() => Tra("HoSoTongHop", () => Can(XemHoSo, "xem hồ sơ dự án", () => { var r = HoSoService.TongHop(); if (!r.Error) r.Data.Sua = SuaHoSo; return r; }));

    [HttpPost, Route("ap-dung-ho-so")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ApDungHoSo(MODELS.DUAN.HOSODUAN.Dtos.ApDungHoSoRequest request) => Tra("ApDungHoSo", () => Can(SuaHoSo && (!request.TheoLoai || SuaMauHoSo), "sửa hồ sơ dự án, hồ sơ mẫu", () => HoSoService.ApDung(request)));

    [HttpPost, Route("bo-ho-so")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult BoHoSo(GetByIdRequest request) => Tra("BoHoSo", () => Can(SuaHoSo, "sửa hồ sơ dự án", () => HoSoService.BoHoSo(request.Id ?? Guid.Empty)));

    [HttpPost, Route("luu-tep-ho-so")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult LuuTepHoSo(MODELS.DUAN.HOSODUAN.Dtos.LuuTepHoSoRequest request) => Tra("LuuTepHoSo", () => Can(SuaHoSo, "sửa hồ sơ dự án", () => HoSoService.LuuTep(request)));

    [HttpPost, Route("xoa-tep-ho-so")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult XoaTepHoSo(GetByIdRequest request) => Tra("XoaTepHoSo", () => Can(SuaHoSo, "sửa hồ sơ dự án", () => HoSoService.DeleteListTepDinhKem(new DeleteListRequest { Ids = new List<Guid> { request.Id ?? Guid.Empty } })));

    [HttpPost, Route("ho-so-mau")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HoSoMau() => Tra("HoSoMau", () => Can(XemHoSo || Co("hosomaucontroller", x => x.IsXem), "xem hồ sơ mẫu", () => { var r = MauService.DsMau(); if (!r.Error) r.Data.Sua = SuaMauHoSo; return r; }));

    [HttpPost, Route("luu-ho-so-mau")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult LuuHoSoMau(MODELS.NGHIEPVU.HOSOMAU.Dtos.MODELMauHoSo request) => Tra("LuuHoSoMau", () => Can(SuaMauHoSo && (XemHoSo || request.GiayTo.All(x => x.TuTepId == null)), "sửa hồ sơ mẫu", () => MauService.LuuMau(request)));

    [HttpPost, Route("xoa-ho-so-mau")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult XoaHoSoMau(GetByIdRequest request) => Tra("XoaHoSoMau", () => Can(Co("hosomaucontroller", x => x.IsXoa), "xóa hồ sơ mẫu", () => MauService.XoaMau(request.Id ?? Guid.Empty)));

    [HttpPost, Route("tao-mau-goi-y")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TaoMauGoiY(MODELS.NGHIEPVU.HOSOMAU.Dtos.TaoMauGoiYRequest request) => Tra("TaoMauGoiY", () => Can(SuaMauHoSo, "sửa hồ sơ mẫu", () => MauService.TaoMauGoiY(request)));

    // 05/12/2026 — phiên bản tệp biểu mẫu (phase33c): xem lịch sử cùng quyền xem hồ sơ mẫu, khôi phục cùng quyền sửa hồ sơ mẫu
    [HttpPost, Route("ho-so-mau-phien-ban")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HoSoMauPhienBan(GetByIdRequest request) => Tra("HoSoMauPhienBan", () => Can(XemHoSo || Co("hosomaucontroller", x => x.IsXem), "xem hồ sơ mẫu", () => MauService.DsPhienBan(request.Id ?? Guid.Empty)));

    [HttpPost, Route("ho-so-mau-khoi-phuc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HoSoMauKhoiPhuc(MODELS.NGHIEPVU.HOSOMAU.Dtos.KhoiPhucPhienBanRequest request) => Tra("HoSoMauKhoiPhuc", () => Can(SuaMauHoSo, "sửa hồ sơ mẫu", () => MauService.KhoiPhucPhienBan(request)));

    #endregion

    #region Chua phan loai
    [HttpPost, Route("get-list-cong-viec-du-an-from-buoc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListCongViecDuAnFromBuoc(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetListCongViecDuAnFromBuoc(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetListCongViecDuAnFromBuoc công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    [HttpPost, Route("get-list-buoc-by-id")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetAllBuocDuAn(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetAllBuocDuAn(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetListCongViecDuAnFromBuoc công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }


    [HttpPost, Route("get-list")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetList(GetListQuanLyDuAnRequest request)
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


    [HttpPost, Route("get-thong-ke-trang-thai-duan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetThongKeTrangThaiDuAn(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetThongKeTrangThaiDuAn(request);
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
            var result = _service.GetByPost(new MODELS.DUAN.QUANLYDUAN.Requests.GetDuAnSuaRequest { Id = request.Id });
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

    [HttpPost, Route("insert")]
    [AttributePermission(Action = ActionType.THEMMOI)]
    public IActionResult Insert(PostQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.Insert(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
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

    [HttpPost, Route("update")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult Update(PostQuanLyDuAnRequest request)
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
    [HttpPost, Route("get-all-combo-box-congviec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboBoxNew(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllComboBoxNew(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get-all-combobox-duan"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-all-combo-box")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboBox(GetAllRequest request)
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllComboBox"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region get-tong-du-an
    [HttpGet, Route("get-tong-du-an")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTongDuAnTheoTungGiaiDoan()
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetTongDuAnTheoTungGiaiDoan();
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTongDuAnTheoTungGiaiDoan"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region FolderDuan
    [HttpPost, Route("getlistfolderduan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListFolderDuAn(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListFolderDuAn(param);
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
    [HttpPost, Route("get-list-folder-group")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListFolderGroup(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListFolderGroup(param);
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
    [HttpPost, Route("get-list-folder-cong-viec")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListFolderCongViec(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListFolderCongViec(param);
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
    [HttpPost, Route("get-list-folder-file")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListFolderFile(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListFolderFile(param);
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

    #region getlistduan
    [HttpPost, Route("get-list-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListDuAn(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListDuAn(param);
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

    #region get-trang thai du an

    [HttpPost, Route("get-chu-dau-tu")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetChuDauTu(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetChuDauTu(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi chu dau tu"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    [HttpPost, Route("get-nguoi-chu-tri")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetNguoiChuTri(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetNguoiChuTri(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi nguoi chu tri"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }

    [HttpPost, Route("get-list-buoc-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetBuoc(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetBuoc(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetTrangThai du an"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    [HttpPost, Route("get-list-du-an-trang-thai")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListDuAnTheoBuoc(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListDuAnTheoBuoc(request);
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

    [HttpPost, Route("get-all-combo-box-by-current-user")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboBoxByCurrentUser(GetByIdRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllComboBoxByCurrentUser(param);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllComboBoxByUserId"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region thong ke gio cong theo vi tri viec lam
    /// <summary>
    /// thống kê giờ công theo phân loại vị trí việc làm --hieuhh
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-gio-cong-theo-vi-tri-viec-lam")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListGioCongTheoViTriViecLam(PostGioCongDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetListGioCongTheoViTriViecLam(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetListGioCongTheoViTriViecLam công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    #endregion


    #region GetTimelineGiaiDoan
    /// <summary>
    /// GetTimelineGiaiDoan
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-time-line-giai-doan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetTimelineGiaiDoan(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetTimelineGiaiDoan(request);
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
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetTimelineGiaiDoan công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    #endregion




}
