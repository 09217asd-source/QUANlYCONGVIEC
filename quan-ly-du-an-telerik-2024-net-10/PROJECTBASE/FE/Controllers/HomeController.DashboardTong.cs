using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Concurrent;

namespace FE.Controllers
{
    // 11/12/2026 — «Mô tả smartbee» hình đầu tài liệu «= Dashboard»: trang Dashboard tổng cho BAN GIÁM ĐỐC (/Home/DashboardTong),
    // mục mặc định trong nhóm menu «Dashboard» + mục đầu tab «Dashboard» Trang chủ. Chủ dự án: «Dashboard này phân quyền cho Ban Giám đốc thấy».
    // Không tạo quyền mới: «Ban Giám đốc» = cùng luật xem tổng quan toàn công ty sẵn có (sp_QCV_TongQuan_CongTy: fn_QCV_LaBanGiamDoc — Cấu hình chung
    // › Ban Giám đốc, chỉ CEO lưu — hoặc toàn quyền dự án / ceo). Mọi số liệu do các API sẵn có trả (chỉ đọc, SP tự kiểm lại).
    public partial class HomeController
    {
        private static readonly ConcurrentDictionary<string, (bool Co, DateTime Luc)> _laBgd = new(StringComparer.OrdinalIgnoreCase);

        // Ban Giám đốc? — gọi thử tổng quan công ty 1 ngày (~0,5 s), nhớ 10 phút theo tài khoản
        private bool LaBanGiamDoc()
        {
            var u = GetUserName() ?? "";
            if (u.Length == 0) return false;
            if (_laBgd.TryGetValue(u, out var v) && (DateTime.Now - v.Luc).TotalMinutes < 10) return v.Co;
            bool co;
            try
            {
                var r = this.PostAPI(URL_API.QCV_TONGQUAN_CONGTY, new { TuNgay = DateTime.Today, DenNgay = DateTime.Today }); co = r != null && r.Status;
                // 11/12 khuya: hết phiên / lỗi kết nối → không nhớ «không phải BGĐ» (đăng nhập lại phải hỏi lại ngay)
                if (!co && (r == null || (r.Message ?? "").IndexOf("Unauthorized", StringComparison.OrdinalIgnoreCase) >= 0)) return false;
            }
            catch { return false; }
            _laBgd[u] = (co, DateTime.Now);
            return co;
        }

        // 12/12/2026 — chủ dự án «viết thành một chức năng riêng và gắn vào menu» (giữ nhóm Dashboard): «Tổng quan Ban Giám đốc» là chức năng
        // SYS_MENU 'home_dashboardtongcontroller' (chỉ Xem) — bật/tắt ở Phân quyền vai trò / Phân quyền từng người như mọi màn
        // (DOCUMENTS/HeThong/menu_tongquan_bgd_chucnang_12-12.sql). Quyền Xem quyết định THẤY mục menu / tab / mở trang;
        // số liệu vẫn do SP tổng quan tự kiểm phạm vi (Ban Giám đốc ở Cấu hình chung / toàn quyền dự án) — có Xem mà không có phạm vi thì trang báo lỗi từng khối.
        internal const string MA_TONGQUAN_BGD = "home_dashboardtongcontroller";
        private bool XemTongQuanBgd() => GetPhanQuyen(MA_TONGQUAN_BGD)?.IsXem == true;

        [HttpGet]
        public IActionResult DashboardTong()
        {
            if (!XemTongQuanBgd()) return View("~/Views/Home/DashboardTong.cshtml", false);
            return View("~/Views/Home/DashboardTong.cshtml", true);
        }

        // 12/12/2026: Data = có quyền Xem chức năng «Tổng quan Ban Giám đốc» (sb-khung.js: hiện mục menu; người có Xem mà không phải ceo/admin
        // ẩn «Trang chủ» / «Tổng quan điều hành» trong nhóm Dashboard như quyết định 11/12 với hienltt).
        [HttpGet]
        public IActionResult LaBanGiamDocApi() => Json(new { IsSuccess = true, Data = XemTongQuanBgd() });

        // 11/12/2026 khuya — chủ dự án duyệt «Tư vấn menu theo mã nhân sự»: menu = lớp cá nhân (tiền tố mã NS) + lớp vai (Leader / QLDA / Trưởng phòng / Tài chính / BGĐ / Admin).
        // BE/Helper/VaiNguoiDung.cs tính từ dữ liệu sẵn có; nhớ 10 phút theo tài khoản (đăng nhập lại / lưu quyền xoá cùng bộ nhớ quyền FE). Chỉ để ẩn / hiện — BE kiểm quyền thật.
        private static readonly ConcurrentDictionary<string, (string Vai, DateTime Luc)> _vai = new(StringComparer.OrdinalIgnoreCase);
        [HttpGet]
        public IActionResult VaiApi()
        {
            var u = GetUserName() ?? "";
            if (u.Length == 0) return Json(new { IsSuccess = false, Message = "Chưa đăng nhập." });
            if (_vai.TryGetValue(u, out var v) && (DateTime.Now - v.Luc).TotalMinutes < 10) return Content("{\"IsSuccess\":true,\"Data\":" + v.Vai + "}", "application/json; charset=utf-8");
            try
            {
                var r = this.PostAPI(URL_API.QCV_VAI_NGUOIDUNG, new { });
                if (r == null || !r.Status) return Json(new { IsSuccess = false, Message = r?.Message ?? "Không đọc được vai." });
                var js = r.Data == null ? "null" : Newtonsoft.Json.Linq.JToken.Parse(r.Data.ToString()!).ToString(Newtonsoft.Json.Formatting.None);
                _vai[u] = (js, DateTime.Now);
                return Content("{\"IsSuccess\":true,\"Data\":" + js + "}", "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
