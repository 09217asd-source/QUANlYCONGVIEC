using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace FE.Controllers.QuanLyHeThong
{
    // 06/12/2026 — BẢN QUYỀN (License qua Google Apps Script) — BE REPONSITORY/HETHONG/BanQuyenService.cs, ghi chú DOCUMENTS/ClaudeMemory/banquyen-appsscript-0612.md
    // Không tạo controller FE mới: thêm action vào CauHinhHeThongController, dùng chung quyền trang Cấu hình hệ thống.
    //  - GET  /License (= /CauHinhHeThong/BanQuyen): màn bản quyền CHỈ XEM (stateless, kiểm thẳng Google — không ô nhập, không lưu khoá).
    //  - POST /License/Api/{trangthai|kiemlai} → BE api/cauhinhhethong/banquyen-trangthai (gửi kèm _host = tên miền người dùng; kiemlai = hỏi lại Google ngay).
    //  - GET  /License/Waiting + /License/Kiem: trang chờ tĩnh [AllowAnonymous] khi Google trả allowed == false, tự hỏi lại mỗi 10 giây.
    //  - GET  /License/TrangThai: trạng thái rút gọn cho dải cảnh báo (site.js) — chỉ trả cảnh báo cho người có quyền xem Cấu hình hệ thống.
    // Middleware FE.Helpers.BanQuyenMiddleware cho qua /License/* nên các action ở đây luôn vào được.
    public partial class CauHinhHeThongController
    {
        private static readonly string[] _bqLenh = { "trangthai", "kiemlai" };

        [HttpGet]
        [Route("License")]
        [Route("License/Index")]
        [Route("CauHinhHeThong/BanQuyen")]
        public IActionResult BanQuyen(string? lydo)
        {
            var q = GetPhanQuyen();
            ViewBag.PHANQUYEN = q;
            ViewBag.LyDo = lydo;
            ViewBag.user = _contextAccessor.HttpContext?.User?.Identity?.Name;
            ViewData["Breadcrumbs"] = new System.Collections.Generic.List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Cấu hình hệ thống", Url = "/CauHinhHeThong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Bản quyền", Url = "#", IsActive = true }
            };
            return View("~/Views/HeThong/CauHinhHeThong/BanQuyen.cshtml");
        }

        [HttpPost]
        [Route("License/Api/{id}")]
        public async Task<IActionResult> BanQuyenApi(string id)
        {
            try
            {
                if (string.IsNullOrEmpty(id) || !_bqLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                // chỉ xem (không có ô nhập): người có quyền xem Cấu hình hệ thống thấy đủ; người khác thấy trạng thái rút gọn
                var thamSo = new Newtonsoft.Json.Linq.JObject { ["_host"] = Request.Host.Host, ["kiemLai"] = id == "kiemlai" };
                if (!(q?.IsXem ?? false))
                {
                    var rg = await BanQuyenRutGon();
                    return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = rg, RutGon = true }), "application/json; charset=utf-8");
                }
                var r = await PostAPIAsync("cauhinhhethong/banquyen-trangthai", thamSo);
                var duLieu = r.Data?.ToString();
                if (id == "kiemlai") FE.Helpers.BanQuyenMiddleware.XoaNho();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        private async Task<object?> BanQuyenRutGon()
        {
            var kq = await FE.Helpers.BanQuyenMiddleware.HoiTrangThai(Request.Host.Host);
            return kq == null ? null : new { kq.TrangThai, kq.LyDo, kq.HopLe, kq.BoQua, kq.Enforce, kq.ChoPhep, kq.CanhBao, kq.ConNgay };
        }

        // ===== TRANG CHỜ (06/12/2026): tĩnh, không ô nhập, không cần đăng nhập — Google trả allowed == false =====
        [Microsoft.AspNetCore.Authorization.AllowAnonymous]
        [HttpGet]
        [Route("License/Waiting")]
        public async Task<IActionResult> BanQuyenCho()
        {
            var kq = await FE.Helpers.BanQuyenMiddleware.KiemKichHoat(Request.Host.Host);
            if (kq != null && kq.ChoPhep) return Redirect("/");   // được phép (hoặc không chặn) → vào thẳng hệ thống / đăng nhập
            ViewBag.Bound = string.IsNullOrWhiteSpace(kq?.Bound) ? Request.Host.Host : kq!.Bound;
            ViewBag.TrangThai = kq?.TrangThai ?? "MAT_KET_NOI";
            ViewBag.LyDo = kq?.LyDo ?? "Chưa kết nối được máy chủ ứng dụng.";
            return View("~/Views/HeThong/CauHinhHeThong/BanQuyenCho.cshtml");
        }

        [Microsoft.AspNetCore.Authorization.AllowAnonymous]
        [HttpGet]
        [Route("License/Kiem")]
        public async Task<IActionResult> BanQuyenKiem()
        {
            var kq = await FE.Helpers.BanQuyenMiddleware.KiemKichHoat(Request.Host.Host);
            if (kq == null) return Json(new { ChoPhep = false, LoiKetNoi = true });
            return Json(new { kq.ChoPhep, kq.TrangThai, kq.Bound, kq.LyDo });
        }

        [HttpGet]
        [Route("License/TrangThai")]
        public async Task<IActionResult> BanQuyenTrangThaiNhanh()
        {
            try
            {
                var q = GetPhanQuyen();
                var kq = await FE.Helpers.BanQuyenMiddleware.HoiTrangThai(Request.Host.Host);
                if (kq == null || kq.BoQua) return Json(new { IsSuccess = true, CanhBao = "" });
                var canhBao = !kq.HopLe ? (kq.Enforce ? kq.LyDo : "Bản quyền: " + kq.LyDo + " (đang ở chế độ chỉ cảnh báo).") : kq.CanhBao;
                // người không quản trị cấu hình chỉ thấy cảnh báo khi đang ân hạn thật (sắp bị khoá)
                if (!(q?.IsXem ?? false) && !(kq.Enforce && kq.TrangThai == "AN_HAN")) canhBao = "";
                return Json(new { IsSuccess = true, CanhBao = canhBao ?? "", kq.TrangThai });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, CanhBao = "" }); }
        }
    }
}
