using FE.Constants;
using FE.Helpers;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.TAICHINH.Dtos;
using MODELS.TAICHINH.Requests;
using Newtonsoft.Json;


namespace FE.Controllers
{
    public class DashBoardTaiChinhController : BaseController<DashBoardTaiChinhController>
    {
        ICacheService _cacheService;



        public DashBoardTaiChinhController()
        {

            _cacheService = new InMemoryCache();

        }
        public IActionResult Index()
        {

            return View("~/Views/DashBoard/DashBoardTaiChinh/Index.cshtml", GetPhanQuyen());
        }
        // Lưu ý: 2 phân hệ KẾ TOÁN & HÓA ĐƠN ĐIỆN TỬ đã tách thành controller riêng
        // (KeToanController, HoaDonDienTuController) — KHÔNG gắn như tab trong DashBoardTaiChinh.
        #region Dashboard Tai chính
        [HttpGet]
        public IActionResult GetBaoCaoThongMinh()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_BAOCAOTHONGMINH, new { });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELBaoCaoThongMinh>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        // Sức khoẻ doanh nghiệp; moi = true khi vừa có thu chi mới
        [HttpGet]
        public IActionResult GetSucKhoe(bool moi = false)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_SUCKHOE, new MODELS.TAICHINH.QUANLYCHI.Requests.BaoCaoLoiNhuanRequest { Nguon = moi ? "MOI" : null });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELSucKhoe>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        [HttpGet]
        public IActionResult GetSoKeToan(DateTime? tuNgay, DateTime? denNgay)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_SOKETOAN, new MODELS.TAICHINH.QUANLYCHI.Requests.BaoCaoLoiNhuanRequest { TuNgay = tuNgay, DenNgay = denNgay });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELSoKeToan>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        // Chi phí – lợi nhuận: tổng hợp kỳ, từng dự án, từng tháng, công nợ (BE kiểm tra quyền)
        [HttpGet]
        public IActionResult GetLoiNhuan(DateTime? tuNgay, DateTime? denNgay, string nguon)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_BAOCAOLOINHUAN, new MODELS.TAICHINH.QUANLYCHI.Requests.BaoCaoLoiNhuanRequest { TuNgay = tuNgay, DenNgay = denNgay, Nguon = nguon });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELBaoCaoLoiNhuan>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        [HttpGet]
        public IActionResult GetKpiTongQuan([FromQuery] DashboardFilterRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetKpiTongQuanAsync, request);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<DashboardKpiDto>());
                }

                var data = JsonConvert.DeserializeObject<List<DashboardKpiDto>>(response.Data.ToString() ?? "")
                           ?? new List<DashboardKpiDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<DashboardKpiDto>());
            }
        }

        [HttpGet]
        public IActionResult GetChartThuChiTheoThang([FromQuery] DashboardFilterRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetThuChiTheoThangAsync, request);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<ThuChiTheoThangDto>());
                }

                var data = JsonConvert.DeserializeObject<List<ThuChiTheoThangDto>>(response.Data.ToString() ?? "")
                           ?? new List<ThuChiTheoThangDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<ThuChiTheoThangDto>());
            }
        }

        [HttpGet]
        public IActionResult GetChartCoCauChiPhi([FromQuery] DashboardFilterRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetCoCauChiPhiAsync, request);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<CoCauChiPhiDto>());
                }

                var data = JsonConvert.DeserializeObject<List<CoCauChiPhiDto>>(response.Data.ToString() ?? "")
                           ?? new List<CoCauChiPhiDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<CoCauChiPhiDto>());
            }
        }

        [HttpGet]
        public IActionResult GetChartPhuongThucThanhToan([FromQuery] DashboardFilterRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetPhuongThucThanhToanAsync, request);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<PhuongThucThanhToanDto>());
                }

                var data = JsonConvert.DeserializeObject<List<PhuongThucThanhToanDto>>(response.Data.ToString() ?? "")
                           ?? new List<PhuongThucThanhToanDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<PhuongThucThanhToanDto>());
            }
        }

        [HttpGet]
        public IActionResult GetGridPortfolioDuAn([FromQuery] DashboardFilterRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetPortfolioDuAnAsync, request);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<PortfolioDuAnDto>());
                }

                var data = JsonConvert.DeserializeObject<List<PortfolioDuAnDto>>(response.Data.ToString() ?? "")
                           ?? new List<PortfolioDuAnDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<PortfolioDuAnDto>());
            }
        }


        [HttpGet]
        public IActionResult GetGridPhieuChoDuyet([FromQuery] DashboardFilterRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetPhieuChoDuyetAsync, request);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<PhieuChoDuyetDto>());
                }

                var data = JsonConvert.DeserializeObject<List<PhieuChoDuyetDto>>(response.Data.ToString() ?? "")
                           ?? new List<PhieuChoDuyetDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<PhieuChoDuyetDto>());
            }
        }



        [HttpGet]
        public IActionResult GetGridNhanSuTaiChinh([FromQuery] DashboardFilterRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetNhanSuTaiChinhAsync, request);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<NhanSuTaiChinhDto>());
                }

                var data = JsonConvert.DeserializeObject<List<NhanSuTaiChinhDto>>(response.Data.ToString() ?? "")
                           ?? new List<NhanSuTaiChinhDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<NhanSuTaiChinhDto>());
            }
        }


        [HttpGet]
        public IActionResult GetGridCanhBao([FromQuery] DashboardFilterRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetCanhBaoAsync, request);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<CanhBaoDto>());
                }

                var data = JsonConvert.DeserializeObject<List<CanhBaoDto>>(response.Data.ToString() ?? "")
                           ?? new List<CanhBaoDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<CanhBaoDto>());
            }
        }


        [HttpGet]
        public IActionResult GetDuAnLookup()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetDuAnLookupAsync, new GetAllRequest());

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<LookupItemDto>());
                }

                var data = JsonConvert.DeserializeObject<List<LookupItemDto>>(response.Data.ToString() ?? "")
                           ?? new List<LookupItemDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<LookupItemDto>());
            }
        }


        [HttpGet]
        public IActionResult GetGiaiDoanLookup()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetGiaiDoanLookupAsync, new GetAllRequest());

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<LookupItemDto>());
                }

                var data = JsonConvert.DeserializeObject<List<LookupItemDto>>(response.Data.ToString() ?? "")
                           ?? new List<LookupItemDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<LookupItemDto>());
            }
        }

        [HttpGet]
        public IActionResult GetTaiKhoanLookup()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GetTaiKhoanLookupAsync, new GetAllRequest());

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<LookupItemDto>());
                }

                var data = JsonConvert.DeserializeObject<List<LookupItemDto>>(response.Data.ToString() ?? "")
                           ?? new List<LookupItemDto>();

                return Json(data);
            }
            catch
            {
                return Json(new List<LookupItemDto>());
            }
        }

        #endregion
    }
}