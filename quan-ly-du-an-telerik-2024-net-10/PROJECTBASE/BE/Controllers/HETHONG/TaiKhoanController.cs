using BE.Helper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using REPONSITORY.HETHONG.TAIKHOAN;
using System.IdentityModel.Tokens.Jwt;

namespace BE.Controllers.HETHONG
{
    [Route("api/[controller]")]
    [ApiController]
    public partial class TaiKhoanController : BaseController<TaiKhoanController>
    {
        ITAIKHOANService _service;
        IHttpContextAccessor _contextAccessor;

        public TaiKhoanController(ITAIKHOANService service, IHttpContextAccessor contextAccessor)
        {
            _service = service;
            _contextAccessor = contextAccessor;
        }

        [HttpPost, Route("login")]
        [AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Login(LoginRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotImplemented, MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState)));
                }
                var result = _service.Login(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                // 12/12/2026 — nhân sự đã nghỉ việc (đợt làm việc) cũng không đăng nhập được (BE/Helper/KiemPhienTaiKhoan.cs; công tắc «Chặn phiên» tắt → như cũ, thiếu SQL → cho qua)
                if (KiemPhienTaiKhoanMiddleware.BiChan(KiemPhienTaiKhoanMiddleware.Kiem(HttpContext, result.Data.Id, boQuaNho: true)))
                {
                    throw new Exception(KiemPhienTaiKhoanMiddleware.THONG_DIEP);
                }
                else
                {
                    //SysLog 
                    #region Property

                    log4net.GlobalContext.Properties["UserName"] = request.UserName;
                    log4net.GlobalContext.Properties["DonViId"] = result.Data.DonViId;
                    log4net.ThreadContext.Properties["IpAddress"] = GetIPAddress();
                    #endregion
                    LogInfo(request.UserName + " / Login", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data.Id)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", request.UserName, "Lỗi Login"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotImplemented, ex.Message));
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

        [HttpPost, Route("is-truongphong")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult IsTruongPhong(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.IsTruongPhong();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi IsTruongPhong"), ex);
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


        [HttpPost, Route("get-phong-ban-by-id")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetPhongBanId(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPhongBanId(request);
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

        [HttpPost, Route("get-by-username")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetByUsername(GetByUserNameRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetByUserName(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetByUsername"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-info")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetInfo()
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetByUserName(new GetByUserNameRequest { UserName = HttpContext.User.Identity.Name });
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

        [HttpPost, Route("insert")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult Insert(PostTaiKhoanRequest request)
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
        [HttpPost, Route("capnhat-chuky")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CapNhatChuKy(PostTaiKhoanInfoRequest request)
        {
            try
            {
                //if (!ModelState.IsValid)
                //{
                //    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                //}
                var result = _service.UpdateUserChuKy(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / CapNhatChuKy", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CapNhatChuKy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult Update(PostTaiKhoanRequest request)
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

        [HttpPost, Route("capnhat-info")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CapNhatInfo(PostTaiKhoanInfoRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.UpdateUserInfo(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / CapNhatInfo", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CapNhatInfo"), ex);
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

        [HttpPost, Route("get-list-paging")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListPaging(GetListPagingTaiKhoanRequest request)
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

        [HttpPost, Route("change-password")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChangePassword(PostChangePasswordRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.ChangePassword(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / ChangePassword", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ChangePassword"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-menu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListMenu(GetListMenuRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                request.UserId = UqChiCuaMinh(request.UserId);   // 06/12/2026: chỉ menu của chính mình (ceo/admin xem được người khác)
                var result = _service.GetListMenu(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListMenu"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-phan-quyen")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetPhanQuyen(GetPhanQuyenRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                // 06/12/2026 — uỷ quyền: đang làm thay → quyền làm thay; ngoài ra chỉ trả quyền của chính mình (ceo/admin xem được người khác)
                if (HttpContext.Items[UyQuyenLamThayMiddleware.KHOA] is REPONSITORY.HETHONG.UYQUYEN.UyQuyenLamThay lamThay)
                    return Ok(new ApiOkResponse(UqSvc.QuyenLamThay(lamThay.ThucHienId, lamThay.LamThayChoId)));
                request.UserId = UqChiCuaMinh(request.UserId);
                var result = _service.GetPhanQuyen(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPhanQuyen"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-nhatky")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListNhatKy(GetListNhatKyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.GetListNhatKy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListNhatKy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-nhatky-truycap")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListNhatKyTruyCap(GetListNhatKyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.GetListNhatKyTruyCap(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListNhatKyTruyCap"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-nhatky-thaotac")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListNhatKyThaoTac(GetListNhatKyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.GetListNhatKyThaoTac(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListNhatKyThaoTac"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-thong-ke-nhatky")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetThongKeNhatKy(GetListNhatKyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.GetThongKeNhatKy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetThongKeNhatKy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForCombobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForCombobox(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-all-combobox-canhan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForComboboxWithCaNhan(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForComboboxWithCaNhan(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-combobox-hoten")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForCombobox_HoTen(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetComBoBoxHoTen(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-combobox-congviec")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForComboboxCongViec(GetListQuanLyCongViecRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForComboboxCongViec(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForComboboxCongViec"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-combobox-donvi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForComboboxDonVi(GetListPagingTaiKhoanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForComboboxDonVi(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForComboboxDonVi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-combobox-trang-thai")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForComboboxTrangThai(GetListPagingTaiKhoanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForComboboxTrangThai(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForComboboxDonVi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-combo-box-nguoi-quan-ly")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetComboBoxNguoiQuanLy(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetComboBoxNguoiQuanLy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxNguoiQuanLy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-combo-box-nguoi-thuc-hien")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetComboBoxNguoiThuHien(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetComboBoxNguoiThucHien(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxNguoiQuanLy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-combo-box-sinh-nhat")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetComboBoxSinhNhat()
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetComboBoxSinhNhat();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetComboBoxNguoiQuanLy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-by-phong-ban-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllByPhongBanId(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllByPhongBanId(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllByPhongBanId"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-combobox-nguoi-chu-tri")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForComboboxNguoiChuTri(GetAllRequest request)
        {
            try
            {
                var result = _service.GetAllForComboboxNguoiChuTri();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForComboboxNguoiChuTri"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-all-for-combobox-chu-dau-tu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForComboboxChuDauTu()
        {
            try
            {
                var result = _service.GetAllForComboboxChuDauTu();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForComboboxNguoiChuTri"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-all-combobox-from-date")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetList_Combobox_FromDate(GetListQuanLyCongViecRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetList_Combobox_FromDate(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-taikhoan-fromdate-cv")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListTaiKhoanFromDateCV(GetListQuanLyCongViecRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListTaiKhoanFromDateCV(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-paging-quan-ly")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListPagingQuanLy(GetListPagingTaiKhoanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListPagingQuanLy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPagingQuanLy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #region

        [HttpPost, Route("get-info-user")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetInfoUser()
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetInfoUser(new GetByUserNameRequest { UserName = HttpContext.User.Identity.Name });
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

        #endregion



        #region GetListTaiKhoan
        [HttpPost, Route("get-list-taikhoan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListTaiKhoan(GetListQuanLyCongViecRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListTaiKhoan(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListTaiKhoan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region get danh sach from du an
        [HttpPost, Route("get-taiKhoan-nguoithuchien-from-duan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetTaiKhoanNguoiThucHienFromDuAn(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetTaiKhoanNguoiThucHienFromDuAn(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaiKhoanNguoiThucHienFromDuAn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-taiKhoan-nguoikiemtra-from-duan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetTaiKhoanNguoiKiemTraFromDuAn(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetTaiKhoanNguoiKiemTraFromDuAn(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaiKhoanNguoiKiemTraFromDuAn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-taiKhoan-assignto-from-duan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetTaiKhoanAssignToFromDuAn(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetTaiKhoanAssignToFromDuAn(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaiKhoanAssignToFromDuAn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region Get TaiKhoan TaoMoi
        [HttpPost, Route("get-taikhoan-nguoithuchien-taomoi-from-duan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetTaiKhoanNguoiThucHienTaoMoiFromDuAn(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetTaiKhoanNguoiThucHienTaoMoiFromDuAn(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaiKhoanNguoiThucHienTaoMoiFromDuAn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-taikhoan-nguoikiemtra-taomoi-from-duan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region Uy quyen quan ly
        [HttpPost, Route("cap-nhat-uy-quyen-quan-ly")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CapNhatUyQuyenQuanLy(PostQuanLyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.CapNhatUyQuyenQuanLy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CapNhatUyQuyenQuanLy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("delete-uy-quyen-quan-ly")]
        [AttributePermission(Action = ActionType.CAPNHAT)]   // 10/12/2026: trước NONE — ai cũng xoá được quan hệ người quản lý; nay cần Cập nhật màn Tài khoản (chỉ admin dùng)
        public IActionResult DeleteUyQuyenQuanLy(PostQuanLyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteUyQuyenQuanLy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteUyQuyenQuanLy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("danh-sach-tai-khoan-uy-quyen-quan-ly")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DanhSachTaiKhoanUyQuyenQuanLy(GetListPagingTaiKhoanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DanhSachTaiKhoanUyQuyenQuanLy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DanhSachTaiKhoanUyQuyenQuanLy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-all-combobox-insert-uq")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListComboboxInsertUQ(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListComboboxInsertUQ(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListComboboxInsertUQ"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region GetTaiKhoanNguoiKiemTraFromChiTietCongViec
        [HttpPost, Route("Get-TaiKhoan-NguoiKiemTra-From-ChiTietCongViec")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetTaiKhoanNguoiKiemTraFromChiTietCongViec(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetTaiKhoanNguoiKiemTraFromChiTietCongViec(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaiKhoanNguoiKiemTraFromChiTietCongViec"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region GetLanhDaoByUserName
        [HttpPost, Route("get-lanh-dao-by-username")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetLanhDaoByUserName(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetLanhDaoByUserName();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetLanhDaoByUserName"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region NGUOI DUNG ONLINE
        /// <summary>
        /// Mọi người dùng đã đăng nhập đều gửi được nhịp của chính mình (danh tính lấy từ JWT, không lấy từ body)
        /// </summary>
        [HttpPost, Route("online-heartbeat")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult OnlineHeartbeat(HeartbeatRequest request)
        {
            try
            {
                return Ok(new ApiOkResponse(_service.OnlineHeartbeat(GetOnlineUserId(), GetThoiDiemDangNhap(), request).Data));
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi OnlineHeartbeat"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("online-roi-di")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult OnlineRoiDi()
        {
            try
            {
                return Ok(new ApiOkResponse(_service.OnlineRoiDi(GetOnlineUserId()).Data));
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi OnlineRoiDi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("online-thong-ke")]
        [AttributePermission(Action = ActionType.NONE)]   // 30/11/2026: mọi người đăng nhập đều xem được ai đang online (không cần quyền màn Tài khoản)
        public IActionResult OnlineThongKe(GetAllRequest request)
        {
            try
            {
                var result = _service.GetThongKeOnline();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi OnlineThongKe"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        private Guid GetOnlineUserId()
        {
            return Guid.Parse(User.Claims.First(c => c.Type == JwtRegisteredClaimNames.Name).Value);
        }

        // JWT chỉ có hạn dùng (exp) nên suy ngược ra lúc đăng nhập; nhờ vậy BE khởi động lại vẫn đúng giờ đăng nhập
        private DateTime? GetThoiDiemDangNhap()
        {
            return long.TryParse(User.FindFirst(JwtRegisteredClaimNames.Exp)?.Value, out var exp)
                ? DateTimeOffset.FromUnixTimeSeconds(exp).LocalDateTime.AddHours(-CommonConst.ExpireTime)
                : null;
        }
        #endregion

        #region ĐA ĐƠN VỊ
        private Guid UserIdHienTai()
        {
            var claim = HttpContext.User.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name);
            return Guid.TryParse(claim?.Value, out var id) ? id : throw new Exception("Phiên đăng nhập không hợp lệ");
        }

        /// <summary>Các đơn vị tài khoản đang đăng nhập được khai thác (để chọn trên header)</summary>
        [HttpPost, Route("get-don-vi-cua-toi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDonViCuaToi()
        {
            try
            {
                var result = _service.GetDonViTaiKhoan(UserIdHienTai());
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDonViCuaToi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>Chuyển đơn vị đang làm việc; SP kiểm tra tài khoản có thuộc đơn vị đó</summary>
        [HttpPost, Route("chuyen-don-vi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChuyenDonVi(ChuyenDonViRequest request)
        {
            try
            {
                if (!ModelState.IsValid) throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                var result = _service.ChuyenDonVi(UserIdHienTai(), request.DonViId);
                if (result.Error) throw new Exception(result.Message);
                LogInfo(HttpContext.User.Identity.Name + " / ChuyenDonVi", new Exception(request.DonViId.ToString()));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ChuyenDonVi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>Danh sách đơn vị khai thác của một tài khoản (màn hình Tài khoản)</summary>
        [HttpPost, Route("get-don-vi-tai-khoan")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetDonViTaiKhoan(GetByIdRequest request)
        {
            try
            {
                if (request.Id == null || request.Id == Guid.Empty) throw new Exception("Chưa chọn tài khoản");
                var result = _service.GetDonViTaiKhoan(request.Id.Value);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDonViTaiKhoan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>Gán đơn vị khai thác cho tài khoản; người gọi chỉ thao tác trong phạm vi đơn vị mình (SP kiểm tra)</summary>
        [HttpPost, Route("luu-don-vi-tai-khoan")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult LuuDonViTaiKhoan(PostTaiKhoanDonViRequest request)
        {
            try
            {
                if (!ModelState.IsValid) throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                var result = _service.LuuDonViTaiKhoan(request, UserIdHienTai());
                if (result.Error) throw new Exception(result.Message);
                LogInfo(HttpContext.User.Identity.Name + " / LuuDonViTaiKhoan", new Exception(request.TaiKhoanId + ": " + string.Join(",", request.DonVis.Select(x => x.DonViId))));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi LuuDonViTaiKhoan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion
    }
}
