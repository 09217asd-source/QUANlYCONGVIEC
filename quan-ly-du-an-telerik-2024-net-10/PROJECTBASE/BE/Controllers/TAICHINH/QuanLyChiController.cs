using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.TAICHINH.QUANLYCHI.Requests;
using REPONSITORY.TAICHINH.QUANLYCHI;

namespace BE.Controllers.DANHMUC
{
    [Route("api/[controller]")]
    [ApiController]
    [BE.Helper.BaoBienDongTaiChinh]
    public partial class QuanLyChiController : BaseController<QuanLyChiController>
    {
        IQUANLYCHIService _service;

        public QuanLyChiController(IQUANLYCHIService service)
        {
            _service = service;
        }

        // Các chức năng người đang đăng nhập được xem (tên controller)
        private HashSet<string> QuyenXem()
        {
            var quyen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            var claim = User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
            if (Guid.TryParse(claim, out var userId))
            {
                var taiKhoanService = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>();
                var phanQuyen = taiKhoanService.GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
                if (!phanQuyen.Error && phanQuyen.Data != null)
                    quyen.UnionWith(phanQuyen.Data.Where(x => x.IsXem && x.ControllerName != null).Select(x => x.ControllerName));
            }
            return quyen;
        }

        // Lợi nhuận có tổng quỹ lương: chỉ người xem được Dashboard tài chính, hoặc xem được cả thu, chi và bảng lương
        private bool DuocXemLoiNhuan()
        {
            var quyen = QuyenXem();
            return quyen.Contains("dashboardtaichinhcontroller")
                || (quyen.Contains("quanlychicontroller") && quyen.Contains("quanlythucontroller") && quyen.Contains("payrollcontroller"));
        }

        [HttpPost, Route("bao-cao-loi-nhuan")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — báo cáo lợi nhuận / sổ kế toán công ty; FE chỉ gọi từ Dashboard tài chính
        public IActionResult BaoCaoLoiNhuan(BaoCaoLoiNhuanRequest request)
        {
            try
            {
                if (!DuocXemLoiNhuan()) throw new Exception("Bạn không có quyền xem báo cáo lợi nhuận.");
                var result = _service.BaoCaoLoiNhuan(request);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi BaoCaoLoiNhuan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("bao-cao-thong-minh")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — báo cáo lợi nhuận / sổ kế toán công ty; FE chỉ gọi từ Dashboard tài chính
        public IActionResult BaoCaoThongMinh()
        {
            try
            {
                var quyen = QuyenXem();
                if (quyen.Count == 0) throw new Exception("Bạn không có quyền xem báo cáo.");
                var result = _service.BaoCaoThongMinh(quyen.Contains, DuocXemLoiNhuan());
                if (result.Error) throw new Exception(result.Message);
                if (!string.IsNullOrEmpty(result.Message)) LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "BaoCaoThongMinh: " + result.Message), new Exception(result.Message));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi BaoCaoThongMinh"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // Bút toán lương ghi vào ngày cuối tháng, chỉ lấy tháng đã chốt, nhiều nhất 12 tháng gần nhất trong kỳ
        private List<MODELS.QUANLYNHANSU.PAYROLL.Dtos.KeToanLuongModel> KeToanLuongTrongKy(BaoCaoLoiNhuanRequest request)
        {
            var den = (request.DenNgay ?? DateTime.Today).Date;
            var tu = (request.TuNgay ?? new DateTime(den.Year, 1, 1)).Date;
            var service = HttpContext.RequestServices.GetRequiredService<REPONSITORY.QUANLYNHANSU.THONGTINNHANSU.IThongTinNhanSuService>();
            var ds = new List<MODELS.QUANLYNHANSU.PAYROLL.Dtos.KeToanLuongModel>();
            for (var m = new DateTime(den.Year, den.Month, 1); m >= tu.AddDays(1 - tu.Day) && ds.Count < 12 && m > den.AddMonths(-24); m = m.AddMonths(-1))
            {
                if (m.AddMonths(1).AddDays(-1) > den || service.SoDongLuongDaKhoa(m.Year, m.Month) == 0) continue;
                var kq = service.KeToanLuong(m.Year, m.Month);
                if (kq.Error) throw new Exception($"Không đọc được bảng lương {m:MM/yyyy}: {kq.Message}");
                ds.Insert(0, kq.Data);
            }
            return ds;
        }

        // Sức khoẻ doanh nghiệp: ban lãnh đạo, gọi lại mỗi khi thu chi thay đổi
        [HttpPost, Route("suc-khoe")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — báo cáo lợi nhuận / sổ kế toán công ty; FE chỉ gọi từ Dashboard tài chính
        public IActionResult SucKhoe(BaoCaoLoiNhuanRequest request)
        {
            try
            {
                var quyen = QuyenXem();
                var xemLoiNhuan = DuocXemLoiNhuan();
                if (!xemLoiNhuan) throw new Exception("Bạn không có quyền xem sức khoẻ doanh nghiệp.");
                if (request?.Nguon == "MOI") _service.BoNhoLoiNhuan();
                List<MODELS.QUANLYNHANSU.PAYROLL.Dtos.DanhGiaHieuSuatModel>? hieuSuat = null;
                if (quyen.Contains("payrollcontroller"))
                {
                    var nhanSu = HttpContext.RequestServices.GetRequiredService<REPONSITORY.QUANLYNHANSU.THONGTINNHANSU.IThongTinNhanSuService>();
                    var kq = nhanSu.DanhGiaHieuSuat(DateTime.Today.Year, DateTime.Today.Month, false);
                    if (!kq.Error) hieuSuat = kq.Data;
                }
                var result = _service.SucKhoe(quyen.Contains, xemLoiNhuan, hieuSuat);
                if (!string.IsNullOrEmpty(result.Message)) LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "SucKhoe: " + result.Message), new Exception(result.Message));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SucKhoe"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // Phương án hợp đồng xem từ Quản lý chi, Quản lý thu, Dashboard; số thực chi chỉ trả cho người được xem lợi nhuận
        [HttpPost, Route("phuong-an")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult PhuongAn()
        {
            try
            {
                var quyen = QuyenXem(); var xemThuc = DuocXemLoiNhuan();
                if (!xemThuc && !quyen.Contains("quanlychicontroller") && !quyen.Contains("quanlythucontroller") && !quyen.Contains("quanlyduancontroller")) throw new Exception("Bạn không có quyền xem phương án hợp đồng.");
                var result = _service.PhuongAnHopDong(null, xemThuc);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi PhuongAn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("so-theo-doi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SoTheoDoi(BaoCaoLoiNhuanRequest request)
        {
            try
            {
                var quyen = QuyenXem();
                if (quyen.Count == 0) throw new Exception("Bạn không có quyền xem sổ theo dõi.");
                var result = _service.SoTheoDoi(request?.TuNgay, request?.DenNgay, quyen.Contains, DuocXemLoiNhuan(), quyen.Contains("payrollcontroller"));
                if (result.Error) throw new Exception(result.Message);
                if (!string.IsNullOrEmpty(result.Message)) LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "SoTheoDoi: " + result.Message), new Exception(result.Message));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SoTheoDoi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("so-ke-toan")]
        [AttributePermission(Action = ActionType.XEM, Controller = "dashboardtaichinh")]   // 10/12/2026: trước NONE — báo cáo lợi nhuận / sổ kế toán công ty; FE chỉ gọi từ Dashboard tài chính
        public IActionResult SoKeToan(BaoCaoLoiNhuanRequest request)
        {
            try
            {
                if (!DuocXemLoiNhuan()) throw new Exception("Bạn không có quyền xem sổ kế toán.");
                var result = _service.SoKeToan(request, KeToanLuongTrongKy(request));
                if (result.Error) throw new Exception(result.Message);
                if (!string.IsNullOrEmpty(result.Message)) LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "SoKeToan: " + result.Message), new Exception(result.Message));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SoKeToan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("khach-hang")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult KhachHang()
        {
            try
            {
                if (!QuyenXem().Contains("chudautucontroller")) throw new Exception("Bạn không có quyền xem khách hàng.");
                var result = _service.KhachHang(DuocXemLoiNhuan());
                if (result.Error) throw new Exception(result.Message);
                if (!string.IsNullOrEmpty(result.Message)) LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "KhachHang: " + result.Message), new Exception(result.Message));
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi KhachHang"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngan-sach-du-an")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult NganSachDuAn(GetByIdRequest request)
        {
            try
            {
                var result = _service.NganSachDuAn(request);
                if (result.Error) throw new Exception(result.Message);
                // Dự án ít người thì chi phí nhân công lộ mức lương: chỉ cộng cho người xem được lợi nhuận
                if (!DuocXemLoiNhuan()) result.Data.NhanCong = 0;
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi NganSachDuAn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // Cảnh báo theo dõi trên header: mọi tài khoản gọi được, dữ liệu lọc theo quyền xem từng chức năng
        [HttpPost, Route("canh-bao-theo-doi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetCanhBaoTheoDoi()
        {
            try
            {
                var quyen = QuyenXem();
                var result = _service.GetCanhBaoTheoDoi(quyen.Contains);
                if (!string.IsNullOrEmpty(result.Message))
                    LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Cảnh báo theo dõi: " + result.Message), new Exception(result.Message));
                if (result.Error)
                    throw new Exception("Không tải được cảnh báo.");
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetCanhBaoTheoDoi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Không tải được cảnh báo."));
            }
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(PostQuanLyChiGetListPaging request)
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

        [HttpPost, Route("insert")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult Insert(PostQuanLyChiRequest request)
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
        public IActionResult Update(PostQuanLyChiRequest request)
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

        [HttpPost, Route("Duyet")]
        [AttributePermission(Action = ActionType.DUYET)]
        public IActionResult Duyet(DeleteListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Duyet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / Duyet", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Duyet"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("guithongtin")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GuiThongTin(QuanLyChiDuyetRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GuiThongTin(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / Duyet", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Duyet"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #region TỆP ĐÍNH KÈM
        [HttpPost, Route("get-list-chi-tiet")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListBieuMau(PostQuanLyChiChiTietGetListRequest request)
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList Quản lý thu - chi tiết"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("insert-chi-tiet")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult InsertBieuMau(PostQuanLyChiChiTietRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.InsertChiTiet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / InsertBieuMau", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert Quản lý thu - chi tiết"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update-chi-tiet")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult UpdateBieuMau(PostQuanLyChiChiTietRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.UpdateChiTiet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / UpdateBieuMau", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update Quản lý thu - chi tiết"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("delete-list-chi-tiet")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult DeleteListBieuMau(DeleteListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteListChiTiet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog
                    LogInfo(HttpContext.User.Identity.Name + " / DeleteListBieuMau", new Exception(TomTat(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Xoá Quản lý thu - chi tiết"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        [HttpPost, Route("get-all-combobox-nguon-chi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllComboboxNguonChi(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllComboboxNguonChi(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllComboboxNguonChi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
