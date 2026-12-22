using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 07/12/2026 — Trang chủ › tab «Dashboard»: gộp mọi dashboard vào MỘT view (chủ dự án: «gộp tất cả các dashboard trong trang chủ thành một view,
    // nhưng phân quyền từ view thống kê nào»). Mỗi mục con chỉ hiện khi tài khoản có quyền XEM màn thống kê gốc của nó (quyền dùng chung, không tạo quyền mới);
    // nội dung là chính màn gốc nạp trong khung nhúng (?sbembed=1) → mọi số liệu vẫn do action/BE của màn gốc xét quyền.
    public partial class HomeController
    {
        [HttpGet]
        public IActionResult DashboardQuyen()
        {
            bool X(params string[] ds) => ds.Any(c => GetPhanQuyen(c)?.IsXem == true);
            var ds = new List<object>();
            // 11/12/2026: Dashboard tổng Ban Giám đốc đứng ĐẦU (mặc định khi mở tab Dashboard) — chỉ Ban Giám đốc (HomeController.DashboardTong.cs)
            // 12/12/2026 tối — chủ dự án «cho ẩn trang Tổng quan (Home/DashboardTong) trong Dashboard»: bỏ mục «Ban Giám đốc» khỏi tab Dashboard
            //   (menu + trang mở đầu Ban Giám đốc đã chuyển sang Tổng quan điều hành /?tab=dieuhanh — sb-khung.js). Trang /Home/DashboardTong vẫn giữ, mở bằng link.
            // 12/12/2026 khuya — chủ dự án «trang tab=dieuhanh lại mất tab này rồi, đây là tab quan trọng nhất … hãy phục hồi lại»: bật lại mục «Ban Giám đốc»
            //   (đứng đầu dãy nút gạt, mở sẵn khi vào ?tab=dieuhanh — dbDs ở XuLyCongViec/Index.cshtml) cho người có quyền Xem «Tổng quan Ban Giám đốc».
            if (XemTongQuanBgd())
                ds.Add(new { Ma = "bgd", Ten = "Hoạt động công ty",   // 12/12/2026 khuya (chủ dự án «Toàn công ty sửa thành Hoạt động công ty»): «Ban Giám đốc» → «Tổng quan» → chủ dự án «trùng lắp chữ Tổng quan, đặt tên cho hợp lý» (tab mẹ đã là «Tổng quan»; các tab cạnh là từng mảng NS/DA/TC/CV) — đã gộp tab «Điều hành» vào đây
                 Icon = "fa-chart-pie", Url = "/Home/DashboardTong" });
            if (X("dashboardnhansucontroller", "thongtinnhansu_tongquannhansucontroller", "thongtinnhansucontroller"))
                ds.Add(new { Ma = "nhansu", Ten = "Nhân sự", Icon = "fa-users",   // có quyền view chính → Tổng quan nhân sự (tab theo tháng); chỉ có Dashboard nhân sự → màn đó
                    Url = X("thongtinnhansu_tongquannhansucontroller", "thongtinnhansucontroller") ? "/ThongTinNhanSu/TongQuanNhanSu" : "/DashboardNhanSu/Index" });
            if (X("dashboardduancontroller", "quanlyduancontroller", "theodoiduancontroller"))
                ds.Add(new { Ma = "duan", Ten = "Dự án", Icon = "fa-project-diagram", Url = "/DashBoardDuAn/Index" });      // cùng điều kiện DashBoardDuAnController.Index
            if (X("dashboardtaichinhcontroller"))
                ds.Add(new { Ma = "taichinh", Ten = "Tài chính", Icon = "fa-chart-line", Url = "/DashBoardTaiChinh/Index" });
            if (X("dashboardcongvieccontroller"))
                ds.Add(new { Ma = "congviec", Ten = "Công việc", Icon = "fa-tasks", Url = "/DashBoardCongViec/Index" });
            return Json(new { IsSuccess = true, Data = ds });
        }

        // 07/12/2026 — gom thống kê / biểu đồ cùng chức năng thành tab (sbTabNhom, site.js): trả các mã quyền (ControllerName) trong danh sách mà
        // người đăng nhập có quyền XEM → mỗi tab chỉ hiện khi xem được màn gốc. Chỉ đọc quyền của chính mình, không tạo quyền mới.
        [HttpGet]
        public IActionResult QuyenXem(string ds)
        {
            var co = (ds ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                .Select(c => c.ToLowerInvariant()).Distinct().Take(60)
                .Where(c => GetPhanQuyen(c)?.IsXem == true).ToList();
            return Json(new { IsSuccess = true, Data = co });
        }

        // 07/12/2026 — chủ dự án «nếu không có quyền thì cho ẩn luôn, đừng cho hiện tab hay menu»: site.js (sbAnKhongQuyen) gửi các đường dẫn
        // "<seg1>/<seg2>" mà trang đang hiện (menu, tab, ô, liên kết); trả về những đường dẫn trỏ tới màn CÓ xét quyền mà tài khoản không có quyền XEM.
        // Màn không có trong danh sách quyền (Home, Luong — vỏ phân hệ…) coi là không xét → giữ. ph = phân hệ đang mở (?sbph) → xét như trong phân hệ.
        [HttpGet]
        public IActionResult QuyenUrl(string ds, string? ph)
            => Json(new { IsSuccess = true, Data = DsUrlKhongQuyen((ds ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries), ph) });

        // 07/12/2026 — tách từ QuyenUrl để dùng chung (mẫu bố cục /Home/BoCucApi lọc màn đầu + lối tắt theo quyền); hành vi QuyenUrl giữ nguyên.
        private List<string> DsUrlKhongQuyen(IEnumerable<string> ds, string? ph)
        {
            // 07/12/2026: gọi bản của BaseController (base.) — HomeController có GetPhanQuyen(string) riêng KHÔNG nạp sb_fullrole → trước đây luôn «không ẩn gì»
            base.GetPhanQuyen("homecontroller");   // nạp danh sách quyền (có nhớ) vào HttpContext.Items["sb_fullrole"]
            var full = HttpContext.Items["sb_fullrole"] as List<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen> ?? new();
            var coXet = new HashSet<string>(full.Where(x => !string.IsNullOrEmpty(x.ControllerName) && !x.ControllerName.StartsWith("qr:"))
                .Select(x => x.ControllerName.ToLowerInvariant()));
            var an = new List<string>();
            if (coXet.Count == 0) return an;   // chưa đọc được quyền → không ẩn gì
            foreach (var k in ds.Select(x => x.ToLowerInvariant()).Distinct().Take(200))
            {
                var p = k.Split('/', StringSplitOptions.RemoveEmptyEntries);
                if (p.Length > 0 && p[0] == "chamcongnhansuduan") p[0] = "chamcongnhansuchinhly";   // 09/12: URL mới cùng màn, cùng khoá quyền
                if (p.Length > 0 && p[0] == "nhansuduan") p[0] = "nhansuchinhly";
                if (p.Length > 0 && p[0] == "chamcongnhanvien") p[0] = "chamcongchinhly";   // 10/12: đổi tên ChamCongChinhLy → ChamCongNhanVien, khoá quyền cũ
                if (p.Length == 0 || !System.Text.RegularExpressions.Regex.IsMatch(k, "^[a-z0-9_/]+$")) continue;
                string? c = p.Length > 1 && coXet.Contains(p[0] + "_" + p[1] + "controller") ? p[0] + "_" + p[1] + "controller"
                          : coXet.Contains(p[0] + "controller") ? p[0] + "controller" : null;
                if (c == null) continue;
                var xet = MODELS.COMMON.PhanHeQuyen.ControllerXetQuyen(c, ph);
                if (base.GetPhanQuyen(xet)?.IsXem != true && (xet == c || base.GetPhanQuyen(c)?.IsXem != true)) an.Add(k);   // base: gồm cả hạn chế riêng (qr:)
            }
            return an;
        }
    }
}
