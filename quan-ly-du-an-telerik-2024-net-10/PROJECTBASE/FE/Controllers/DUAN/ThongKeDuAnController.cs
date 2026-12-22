using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class ThongKeDuAnController : BaseController<ThongKeDuAnController>
    {
        private readonly IHttpContextAccessor _contextAccessor;
        public ThongKeDuAnController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;

        }
        public IActionResult Index(Guid? id)
        {


            return View("~/Views/DuAn/ThongKeDuAn/Index.cshtml", GetPhanQuyen());
        }


        #region Dashboard du an
        // Tham số đi trên địa chỉ: lệnh phía máy chủ đọc từ đó
        private static string Loc(DateTime? tuNgay, DateTime? denNgay, int? top = null)
        {
            var ts = new[] { tuNgay is DateTime a ? "tuNgay=" + a.ToString("yyyy-MM-dd") : null, denNgay is DateTime b ? "denNgay=" + b.ToString("yyyy-MM-dd") : null, top is int t ? "top=" + t : null }.Where(x => x != null).ToList();
            return ts.Count > 0 ? "?" + string.Join("&", ts) : "";
        }

        [HttpGet]
        public IActionResult GetOverview(DateTime? tuNgay, DateTime? denNgay)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GetOverviewAsync + Loc(tuNgay, denNgay), new { });

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new CompanyDashboardOverviewVm());
                }

                var data = JsonConvert.DeserializeObject<CompanyDashboardOverviewVm>(response.Data.ToString() ?? "")
                           ?? new CompanyDashboardOverviewVm();

                return Json(data);
            }
            catch
            {
                return Json(new CompanyDashboardOverviewVm());
            }
        }

        [HttpGet]
        public IActionResult GetProjectList(DateTime? tuNgay, DateTime? denNgay, int top = 20)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GetProjectsAsync + Loc(tuNgay, denNgay, top), new { });

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<CompanyDashboardProjectVm>());
                }

                var data = JsonConvert.DeserializeObject<List<CompanyDashboardProjectVm>>(response.Data.ToString() ?? "")
                           ?? new List<CompanyDashboardProjectVm>();

                return Json(data);
            }
            catch
            {
                return Json(new List<CompanyDashboardProjectVm>());
            }
        }

        [HttpGet]
        public IActionResult GetStageList(DateTime? tuNgay, DateTime? denNgay)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GetStagesAsync + Loc(tuNgay, denNgay), new { });

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<CompanyDashboardStageVm>());
                }

                var data = JsonConvert.DeserializeObject<List<CompanyDashboardStageVm>>(response.Data.ToString() ?? "")
                           ?? new List<CompanyDashboardStageVm>();

                return Json(data);
            }
            catch
            {
                return Json(new List<CompanyDashboardStageVm>());
            }
        }

        [HttpGet]
        public IActionResult GetMemberList(DateTime? tuNgay, DateTime? denNgay, int top = 50)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GetMembersAsync + Loc(tuNgay, denNgay, top), new { });

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<CompanyDashboardMemberVm>());
                }

                var data = JsonConvert.DeserializeObject<List<CompanyDashboardMemberVm>>(response.Data.ToString() ?? "")
                           ?? new List<CompanyDashboardMemberVm>();

                return Json(data);
            }
            catch
            {
                return Json(new List<CompanyDashboardMemberVm>());
            }
        }

        [HttpGet]
        public IActionResult GetRiskList(int top = 50)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GetRisksAsync + Loc(null, null, top), new { });

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<CompanyDashboardRiskVm>());
                }

                var data = JsonConvert.DeserializeObject<List<CompanyDashboardRiskVm>>(response.Data.ToString() ?? "")
                           ?? new List<CompanyDashboardRiskVm>();

                return Json(data);
            }
            catch
            {
                return Json(new List<CompanyDashboardRiskVm>());
            }
        }


        [HttpGet]
        public IActionResult GetTrendList(DateTime? tuNgay, DateTime? denNgay)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GetTrendsAsync + Loc(tuNgay, denNgay), new { });

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<CompanyDashboardMemberVm>());
                }

                var data = JsonConvert.DeserializeObject<List<CompanyDashboardTrendVm>>(response.Data.ToString() ?? "")
                           ?? new List<CompanyDashboardTrendVm>();

                return Json(data);
            }
            catch
            {
                return Json(new List<CompanyDashboardTrendVm>());
            }
        }

        #endregion


    }
}
