using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.THONGBAOCAPNHAT;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 06/12/2026 — api/cauhinhhethong/capnhat-*: hộp «Có gì mới» (phiên bản mới + chức năng mới được phân quyền + link hướng dẫn).
    // Như huongdan-*: mọi tài khoản đăng nhập (không gắn AttributePermission, không tạo quyền mới); service chỉ đọc/ghi trạng thái của Identity.Name.
    public partial class CauHinhHeThongController
    {
        private IActionResult CapNhatBat(System.Func<IThongBaoCapNhatService, MODELS.BaseResponse<object>> f)
        {
            try
            {
                var kq = f(HttpContext.RequestServices.GetRequiredService<IThongBaoCapNhatService>());
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("capnhat-lay")] public IActionResult CapNhatLay(ThongBaoCapNhatRequest r) => CapNhatBat(s => s.Lay(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("capnhat-daxem")] public IActionResult CapNhatDaXem(ThongBaoCapNhatRequest r) => CapNhatBat(s => s.DaXem(r ?? new()));

        // 06/12/2026 — Thông báo nhanh: api/cauhinhhethong/tbn-* (quyền gửi kiểm trong SP: mặc định mọi người gửi được cả công ty, ceo phân quyền qua tbn-quyen-*).
        private IActionResult TbnBat(System.Func<IThongBaoNhanhService, MODELS.BaseResponse<object>> f)
        {
            try
            {
                var kq = f(HttpContext.RequestServices.GetRequiredService<IThongBaoNhanhService>());
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tbn-doi-tuong")] public IActionResult TbnDoiTuong() => TbnBat(s => s.DoiTuong());
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tbn-cua-toi")] public IActionResult TbnCuaToi() => TbnBat(s => s.CuaToi());
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tbn-da-doc")] public IActionResult TbnDaDoc(ThongBaoNhanhRequest r) => TbnBat(s => s.DaDoc(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tbn-da-gui")] public IActionResult TbnDaGui(ThongBaoNhanhRequest r) => TbnBat(s => s.DaGui(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tbn-quyen-lay")] public IActionResult TbnQuyenLay() => TbnBat(s => s.QuyenLay());
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tbn-quyen-luu")] public IActionResult TbnQuyenLuu(ThongBaoNhanhRequest r) => TbnBat(s => s.QuyenLuu(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tbn-thu-hoi")]
        public IActionResult TbnThuHoi(ThongBaoNhanhRequest r) => TbnBat(s =>
        {
            var kq = s.ThuHoi(r ?? new());
            if (!kq.Error) Day(new MODELS.BASE.MODELNotification { NguoiNhan = "*", NguoiGui = s.NguoiDangNhap, Action = "TBNHANH", Message = "THUHOI|" + r?.TbId });
            return kq;
        });
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tbn-gui")]
        public IActionResult TbnGui(ThongBaoNhanhRequest r) => TbnBat(s =>
        {
            var kq = s.Gui(r ?? new());
            if (kq.Error) return new MODELS.BaseResponse<object> { Error = true, Message = kq.Message };
            // Đẩy tức thời: một tin cho mọi kết nối (hub sẵn có chỉ phát All) — chỉ mang Id + danh sách tài khoản nhận (',u1,u2,' hoặc '*');
            // client tự lọc rồi gọi tbn-cua-toi để lấy nội dung (BE chỉ trả nội dung của chính mình).
            kq.Data.TryGetValue("NguoiNhan", out var nn); kq.Data.TryGetValue("Id", out var id);
            Day(new MODELS.BASE.MODELNotification { NguoiNhan = nn?.ToString() ?? "*", NguoiGui = s.NguoiDangNhap, Action = "TBNHANH", Message = id?.ToString() ?? "" });
            kq.Data.Remove("NguoiNhan");
            return new MODELS.BaseResponse<object> { Data = kq.Data };
        });
        // 07/12/2026 — Xin cấp quyền: api/cauhinhhethong/xq-* — mọi tài khoản đăng nhập gửi / xem / huỷ yêu cầu của mình;
        // danh sách chờ + duyệt chỉ admin (SP chặn 52206). Báo tức thời qua hub sẵn có như Thông báo nhanh (Action TBNHANH).
        private IActionResult XqBat(System.Func<IXinQuyenService, MODELS.BaseResponse<object>> f)
        {
            try
            {
                var kq = f(HttpContext.RequestServices.GetRequiredService<IXinQuyenService>());
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("xq-chucnang")] public IActionResult XqChucNang() => XqBat(s => s.ChucNang());
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("xq-danhsach")] public IActionResult XqDanhSach(XinQuyenRequest r) => XqBat(s => s.DanhSach(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("xq-huy")] public IActionResult XqHuy(XinQuyenRequest r) => XqBat(s => s.Huy(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("xq-gui")]
        public IActionResult XqGui(XinQuyenRequest r) => XqBat(s =>
        {
            var kq = s.Gui(r ?? new());
            if (kq.Error) return new MODELS.BaseResponse<object> { Error = true, Message = kq.Message };
            kq.Data.TryGetValue("NguoiNhan", out var nn); kq.Data.TryGetValue("Id", out var id);
            Day(new MODELS.BASE.MODELNotification { NguoiNhan = nn?.ToString() ?? "", NguoiGui = s.NguoiDangNhap, Action = "TBNHANH", Message = id?.ToString() ?? "" });
            kq.Data.Remove("NguoiNhan");
            return new MODELS.BaseResponse<object> { Data = kq.Data };
        });
        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("xq-xuly")]
        public IActionResult XqXuLy(XinQuyenRequest r) => XqBat(s =>
        {
            var kq = s.XuLy(r ?? new());
            if (kq.Error) return new MODELS.BaseResponse<object> { Error = true, Message = kq.Message };
            kq.Data.TryGetValue("NguoiNhan", out var nn);
            if (!string.IsNullOrEmpty(nn?.ToString())) Day(new MODELS.BASE.MODELNotification { NguoiNhan = nn!.ToString(), NguoiGui = s.NguoiDangNhap, Action = "TBNHANH", Message = "XINQUYEN" });
            kq.Data.Remove("NguoiNhan");
            return new MODELS.BaseResponse<object> { Data = kq.Data };
        });
        private void Day(MODELS.BASE.MODELNotification m)
        {
            try { _ = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.INotificationHub>().SendMessage(m); } catch { /* không đẩy được: người nhận vẫn thấy khi tải trang / chuông */ }
        }
    }
}
