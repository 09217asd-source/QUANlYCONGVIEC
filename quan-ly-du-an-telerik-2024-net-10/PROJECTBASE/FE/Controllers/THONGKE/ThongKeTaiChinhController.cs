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
    public class ThongKeTaiChinhController : BaseController<ThongKeTaiChinhController>
    {
        ICacheService _cacheService;



        public ThongKeTaiChinhController()
        {

            _cacheService = new InMemoryCache();

        }
        public IActionResult Index()
        {
            // 07/12/2026 gom dashboard (chủ dự án duyệt bỏ màn trùng): menu «Dashboard» này đã tắt, cùng API với Dashboard tài chính
            // → chuyển về /DashBoardTaiChinh khi người dùng xem được màn đó; ?sbgoc=1 hoặc không có quyền thì vẫn vẽ màn cũ.
            if (Request.Query["sbgoc"] != "1" && GetPhanQuyen("dashboardtaichinhcontroller").IsXem)
                return Redirect("/DashBoardTaiChinh/Index" + Request.QueryString.Value);
            return View("~/Views/ThongKe/ThongKeTaiChinh/Index.cshtml", GetPhanQuyen());
        }
        #region Dashboard Tai chính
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