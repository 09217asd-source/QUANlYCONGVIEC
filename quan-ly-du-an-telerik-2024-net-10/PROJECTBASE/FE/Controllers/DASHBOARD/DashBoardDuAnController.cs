using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class DashBoardDuAnController : BaseController<DashBoardDuAnController>
    {
        private readonly IHttpContextAccessor _contextAccessor;
        public DashBoardDuAnController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;

        }
        public IActionResult Index(Guid? id)
        {
            // Tiền chỉ hiện khi có quyền tài chính; máy chủ cũng bỏ số tiền ở từng lệnh
            ViewBag.XemTien = GetPhanQuyen("dashboardtaichinhcontroller").IsXem || (GetPhanQuyen("quanlythucontroller").IsXem && GetPhanQuyen("quanlychicontroller").IsXem);
            ViewBag.XemDuAn = GetPhanQuyen("quanlyduancontroller").IsXem;
            ViewBag.TheoDoi = GetPhanQuyen("theodoiduancontroller").IsXem;
            ViewBag.XemViec = GetPhanQuyen("quanlycongvieccontroller").IsXem;
            ViewBag.ThemDuAn = GetPhanQuyen("quanlyduancontroller").IsThem;   // 11/12 hình 19: nút «Thêm dự án»
            var quyen = GetPhanQuyen();
            if (!quyen.IsXem) quyen.IsXem = ViewBag.XemDuAn || ViewBag.TheoDoi;
            return View("~/Views/DashBoard/DashBoardDuAn/Index.cshtml", quyen);
        }

        #region Dashboard du an
        // Tham số đi trên địa chỉ: lệnh phía máy chủ đọc từ đó
        private JsonResult Doc<T>(string url, DateTime? tuNgay = null, DateTime? denNgay = null, int? top = null) where T : new()
        {
            var ts = new[] { tuNgay is DateTime a ? "tuNgay=" + a.ToString("yyyy-MM-dd") : null, denNgay is DateTime b ? "denNgay=" + b.ToString("yyyy-MM-dd") : null, top is int t ? "top=" + t : null, Request.Query["moi"] == "1" ? "moi=1" : null }.Where(x => x != null).ToList();
            ResponseData response = this.PostAPI(ts.Count > 0 ? url + "?" + string.Join("&", ts) : url, new { });
            var co = response != null && response.Status && response.Data != null;
            return Json(new { IsSuccess = co, Message = co ? "" : response?.Message, Data = co ? JsonConvert.DeserializeObject<T>(response.Data.ToString() ?? "") ?? new T() : new T() });
        }

        [HttpGet]
        public IActionResult GetOverview(DateTime? tuNgay, DateTime? denNgay) => Doc<CompanyDashboardOverviewVm>(URL_API.QUANLYDUAN_GetOverviewAsync, tuNgay, denNgay);

        [HttpGet]
        public IActionResult GetProjectList(DateTime? tuNgay, DateTime? denNgay, int top = 200) => Doc<List<CompanyDashboardProjectVm>>(URL_API.QUANLYDUAN_GetProjectsAsync, tuNgay, denNgay, top);

        [HttpGet]
        public IActionResult GetStageList(DateTime? tuNgay, DateTime? denNgay) => Doc<List<CompanyDashboardStageVm>>(URL_API.QUANLYDUAN_GetStagesAsync, tuNgay, denNgay);

        [HttpGet]
        public IActionResult GetMemberList(DateTime? tuNgay, DateTime? denNgay, int top = 100) => Doc<List<CompanyDashboardMemberVm>>(URL_API.QUANLYDUAN_GetMembersAsync, tuNgay, denNgay, top);

        [HttpGet]
        public IActionResult GetRiskList(int top = 60) => Doc<List<CompanyDashboardRiskVm>>(URL_API.QUANLYDUAN_GetRisksAsync, null, null, top);

        [HttpGet]
        public IActionResult GetTrendList(DateTime? tuNgay, DateTime? denNgay) => Doc<List<CompanyDashboardTrendVm>>(URL_API.QUANLYDUAN_GetTrendsAsync, tuNgay, denNgay);
        #endregion
    }
}
