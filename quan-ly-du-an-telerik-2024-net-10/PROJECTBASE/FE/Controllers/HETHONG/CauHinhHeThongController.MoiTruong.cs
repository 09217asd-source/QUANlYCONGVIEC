using Microsoft.AspNetCore.Mvc;
using System.Diagnostics;
using System.Reflection;
using System.Runtime.InteropServices;

namespace FE.Controllers.QuanLyHeThong
{
    // 17/12/2026 — «Môi trường .NET» (Quản trị hệ thống, CHỈ ĐỌC): theo dõi môi trường + .NET trên máy chủ trước khi nâng cấp .NET 10.
    // Không tạo controller FE mới: partial của Cấu hình hệ thống. Quyền: SYS_MENU «cauhinhhethong_moitruongnetcontroller» (Xem);
    // admin / CapNhat:TaiKhoanQuanTri mặc định; không khi «làm thay». BE kiểm lại (BE/Helper/LuuTru/MoiTruongNetApi.cs).
    //  - GET /CauHinhHeThong/MoiTruongNet            màn riêng
    //  - GET /CauHinhHeThong/MoiTruongNetApi         chuyển tiếp BE api/system/moitruong · GET MoiTruongNetFe = tiến trình FE (đọc tại chỗ)
    public partial class CauHinhHeThongController
    {
        public const string MA_MOI_TRUONG_NET = "cauhinhhethong_moitruongnetcontroller";

        private bool QuyenMoiTruongNet()
        {
            var u = _contextAccessor.HttpContext?.User?.Identity?.Name?.Trim();
            if (string.IsNullOrEmpty(u) || !string.IsNullOrEmpty(Request.Cookies[FE.Helpers.Common.COOKIE_LAMTHAY])) return false;
            var cfg = HttpContext.RequestServices.GetService<IConfiguration>();
            var ds = cfg?.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (ds == null || ds.Count == 0) ds = new() { "admin" };
            if (ds.Any(x => x!.Equals(u, StringComparison.OrdinalIgnoreCase))) return true;
            try { var p = GetPhanQuyen(MA_MOI_TRUONG_NET); return p != null && p.IsXem; } catch { return false; }
        }

        [HttpGet]
        public IActionResult MoiTruongNet()
        {
            ViewBag.PHANQUYEN = GetPhanQuyen();
            ViewBag.QuyenMoiTruongNet = QuyenMoiTruongNet();
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Cấu hình hệ thống", Url = "/CauHinhHeThong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Môi trường .NET", Url = "#", IsActive = true }
            };
            return View("~/Views/HeThong/CauHinhHeThong/MoiTruongNet.cshtml");
        }

        [HttpGet]
        [Route("CauHinhHeThong/MoiTruongNetApi")]
        public Task<IActionResult> MoiTruongNetApi(bool lamMoi = false)
        {
            if (!QuyenMoiTruongNet()) return Task.FromResult<IActionResult>(StatusCode(403, "Bạn chưa được phân quyền chức năng «Môi trường .NET» (nhóm Hệ thống)."));
            return LuongBE("system/moitruong" + (lamMoi ? "?lamMoi=1" : ""), null, HttpContext.RequestAborted, true);
        }

        /// <summary>Thông tin tiến trình của chính máy chủ giao diện (FE) — đọc tại chỗ.</summary>
        [HttpGet]
        [Route("CauHinhHeThong/MoiTruongNetFe")]
        public IActionResult MoiTruongNetFe()
        {
            if (!QuyenMoiTruongNet()) return StatusCode(403, "Bạn chưa được phân quyền chức năng «Môi trường .NET» (nhóm Hệ thống).");
            var p = Process.GetCurrentProcess();
            DateTime bd; try { bd = p.StartTime; } catch { bd = DateTime.Now; }
            return Json(new
            {
                IsSuccess = true,
                Data = new
                {
                    TargetFramework = Assembly.GetEntryAssembly()?.GetCustomAttribute<System.Runtime.Versioning.TargetFrameworkAttribute>()?.FrameworkName,
                    Runtime = RuntimeInformation.FrameworkDescription,
                    HeDieuHanh = RuntimeInformation.OSDescription,
                    KienTruc = RuntimeInformation.OSArchitecture.ToString(),
                    Environment = HttpContext.RequestServices.GetService<IWebHostEnvironment>()?.EnvironmentName,
                    GioMayChu = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"),
                    UptimeGiay = (long)(DateTime.Now - bd).TotalSeconds,
                    WorkingSetMB = Math.Round(p.WorkingSet64 / 1048576.0, 1),
                    GCHeapMB = Math.Round(GC.GetTotalMemory(false) / 1048576.0, 1),
                }
            });
        }
    }
}
