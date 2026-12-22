using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;
using MODELS.TAICHINH.Requests;
using MODELS.THONGKE.HOME.Requests;
using REPONSITORY.THONGKE.HOME;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class HomeController : BaseController<HomeController>
    {
        IHOMEService _service;

        public HomeController(IHOMEService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-kpi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetKPI(GetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetKPI(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetKPI"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-lich-cong-tac")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetLichCongTac(PostDangKyLichCongTac_ThanhPhanGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetLichCongTac(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetLichCongTac"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-chi-tiet-nhan-su")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetChiTietNhanSu()
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetChiTietNhanSu();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetChiTietNhanSu"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-thong-bao")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetThongBao()
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetThongBao();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetThongBao"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-bug-chart")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetBugChart(POSTBugChartRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetBugChart(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetBugChart"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-trang-thai-nhan-vien")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListTrangThaiNhanVien(GetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListTrangThaiNhanVien(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListTrangThaiNhanVien"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-so-gio-cong-nhan-vien-tuy-chinh")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetLichSoGioCongNhanVienTuyChinh(GetListGioCongNhanVienTuyChinhRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetLichSoGioCongNhanVienTuyChinh(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetLichSoGioCongNhanVienTuyChinh"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #region Dashboard Tai chính
        [HttpPost, Route("get-kpi-tong-quan-async")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — số thu chi / chi phí công ty; FE chỉ gọi từ Dashboard tài chính (phân hệ Kế toán tự quy về quyền Kế toán)
        public IActionResult GetKpiTongQuanAsync(DashboardFilterRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetKpiTongQuanAsync(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetKpiTongQuanAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-thu-chi-theo-thang-async")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — số thu chi / chi phí công ty; FE chỉ gọi từ Dashboard tài chính (phân hệ Kế toán tự quy về quyền Kế toán)
        public IActionResult GetThuChiTheoThangAsync(DashboardFilterRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetThuChiTheoThangAsync(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetThuChiTheoThangAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }



        [HttpPost, Route("get-co-cau-chi-phi-async")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — số thu chi / chi phí công ty; FE chỉ gọi từ Dashboard tài chính (phân hệ Kế toán tự quy về quyền Kế toán)
        public IActionResult GetCoCauChiPhiAsync(DashboardFilterRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetCoCauChiPhiAsync(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCoCauChiPhiAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-phuong-thuc-thanh-toan-async")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — số thu chi / chi phí công ty; FE chỉ gọi từ Dashboard tài chính (phân hệ Kế toán tự quy về quyền Kế toán)
        public IActionResult GetPhuongThucThanhToanAsync(DashboardFilterRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPhuongThucThanhToanAsync(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPhuongThucThanhToanAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }



        [HttpPost, Route("get-portfolio-du-an-async")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — số thu chi / chi phí công ty; FE chỉ gọi từ Dashboard tài chính (phân hệ Kế toán tự quy về quyền Kế toán)
        public IActionResult GetPortfolioDuAnAsync(DashboardFilterRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPortfolioDuAnAsync(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPortfolioDuAnAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-phieu-cho-duyet-async")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — số thu chi / chi phí công ty; FE chỉ gọi từ Dashboard tài chính (phân hệ Kế toán tự quy về quyền Kế toán)
        public IActionResult GetPhieuChoDuyetAsync(DashboardFilterRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPhieuChoDuyetAsync(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPhieuChoDuyetAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-nhan-su-tai-chinh-async")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — số thu chi / chi phí công ty; FE chỉ gọi từ Dashboard tài chính (phân hệ Kế toán tự quy về quyền Kế toán)
        public IActionResult GetNhanSuTaiChinhAsync(DashboardFilterRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetNhanSuTaiChinhAsync(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetNhanSuTaiChinhAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-canh-bao-async")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — số thu chi / chi phí công ty; FE chỉ gọi từ Dashboard tài chính (phân hệ Kế toán tự quy về quyền Kế toán)
        public IActionResult GetCanhBaoAsync(DashboardFilterRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetCanhBaoAsync(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCanhBaoAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-du-an-look-up-async")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDuAnLookupAsync(GetAllRequest param)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDuAnLookupAsync();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDuAnLookupAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }



        [HttpPost, Route("get-giai-doan-look-up-async")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetGiaiDoanLookupAsync(GetAllRequest param)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetGiaiDoanLookupAsync();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetGiaiDoanLookupAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("get-tai-khoan-look-up-async")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetTaiKhoanLookupAsync(GetAllRequest param)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetTaiKhoanLookupAsync();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaiKhoanLookupAsync"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion
    }
}
