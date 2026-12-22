using FE.Helpers;
using Microsoft.AspNetCore.Mvc;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using Newtonsoft.Json;

namespace PROJECTBASE.Views.Shared.Components.Header
{
    public class HeaderViewComponent : ViewComponent
    {
        private static readonly string[] _canhBaoTheoDoi = { "quanlychicontroller", "quanlythucontroller", "payrollcontroller", "thongtinnhansucontroller", "quanlyxecontroller", "thongkesogiocongtheoduancontroller", "dashboardtaichinhcontroller", "thongtintaisancontroller" };
        ICacheService _cacheService;
        IHttpContextAccessor _contextAccessor;


        public HeaderViewComponent(IHttpContextAccessor contextAccessor)
        {
            _cacheService = new InMemoryCache();
            _contextAccessor = contextAccessor;
        }

        public IViewComponentResult Invoke()
        {
            MODELTaiKhoan model = new MODELTaiKhoan();
            var HostBE = FE.Helpers.Common.TepTrinhDuyet(HttpContext.Request);

            //Lấy cache
            string cacheInfo = _cacheService.Get<string>(User.Identity.Name + "_info");
            if (!string.IsNullOrEmpty(cacheInfo))
            {
                model = JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo);
                model.AnhDaiDien = HostBE + model.AnhDaiDien;
            }

            //Chỉ hiện người dùng online cho tài khoản có quyền xem màn hình Tài khoản
            string cacheRole = _cacheService.Get<string>(User.Identity.Name?.Trim().ToLower() + "_role");
            var quyen = string.IsNullOrEmpty(cacheRole) ? new List<MODELPhanQuyen>() : JsonConvert.DeserializeObject<List<MODELPhanQuyen>>(cacheRole);
            // 30/11/2026: mọi người đăng nhập đều xem được số và danh sách người dùng online (không giới hạn quyền)
            ViewBag.XemNguoiDungOnline = true;

            //Cảnh báo theo dõi: chỉ hiện khi xem được ít nhất một chức năng có cảnh báo (BE kiểm tra lại quyền)
            ViewBag.XemCanhBaoTheoDoi = quyen.Any(x => x.IsXem && _canhBaoTheoDoi.Contains(x.ControllerName));

            // Nút và mục thông báo chỉ hiện khi có quyền ở chức năng tương ứng
            var congViec = quyen.FirstOrDefault(x => x.ControllerName == "quanlycongvieccontroller");
            ViewBag.XemCongViec = congViec?.IsXem == true;
            ViewBag.ThemCongViec = congViec?.IsThem == true;
            ViewBag.XemDuAnQuaHan = quyen.Any(x => x.ControllerName == "phancongduancontroller" && x.IsXem);

            ViewBag.UserInfo = model;
            return View();
        }
    }
}
