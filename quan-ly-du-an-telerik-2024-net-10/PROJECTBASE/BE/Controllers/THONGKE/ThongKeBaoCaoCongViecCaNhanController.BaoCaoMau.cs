using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.THONGKE;

// 04/12/2026 — Báo cáo công việc cá nhân theo mẫu (hình Drive #32–#39, #45, #50, #137): tổng hợp + chi tiết + theo tuần + theo dự án.
// Chỉ đọc, DÙNG CHUNG quyền XEM màn «Báo cáo công việc cá nhân». SP mặc định là chính người đăng nhập; quản trị chọn được người khác.
public partial class ThongKeBaoCaoCongViecCaNhanController
{
    [HttpPost, Route("bc-mau")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult BaoCaoMau(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().BaoCaoCaNhan(r ?? new());
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "bc-mau: " + ex.Message)); }
    }

    // 04/12/2026 — danh sách người cho ô chọn (họ tên + phòng ban + đơn vị). Danh bạ nội bộ như TaiKhoan/get-all-combobox → mọi người đã đăng nhập (NONE).
    [HttpPost, Route("ds-nguoi")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult DsNguoiChon(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().DsNguoiChon();
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "ds-nguoi: " + ex.Message)); }
    }

    // 04/12/2026 — lưới «Công việc theo dự án» trong tab Báo cáo công việc (hình BC cá nhân-5). Chỉ đọc, quyền XEM màn này; SP tự giới hạn phạm vi.
    [HttpPost, Route("viec-da")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ViecTheoDuAn(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().ViecTheoDuAn(r);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "viec-da: " + ex.Message)); }
    }

    // 04/12/2026 — Bàn làm việc (trang chủ, mọi người đã đăng nhập → NONE): thẻ tổng hợp theo hình Drive nhóm 1.
    // SP tự giới hạn: số liệu tài chính toàn công ty chỉ trả cho quản trị; việc / lịch công tác chỉ của chính mình (quản trị: toàn công ty).
    [HttpPost, Route("ban-th")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult BanLamViecTongHop(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().BanLamViecTongHop(r);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "ban-th: " + ex.Message)); }
    }

    // 05/12/2026 — Bàn làm việc › «Tổng quan công ty» (hình Drive Dashboard, nhóm 16). NONE như ban-th: SP chỉ trả số khi quản trị.
    [HttpPost, Route("ban-db")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult BanLamViecDashboard(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().BanLamViecDashboard(r);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "ban-db: " + ex.Message)); }
    }

    // 04/12/2026 — «Theo hạn» (hình Hiday): Dự án › Đang thực hiện + Quản lý việc › Phòng quản lý / Việc cá nhân.
    // Mọi người đã đăng nhập (NONE): SP chỉ trả dự án/việc của chính mình hoặc phòng mình (quản trị chọn người).
    [HttpPost, Route("theo-han")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TheoHan(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().TheoHan(r);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "theo-han: " + ex.Message)); }
    }

    // 04/12/2026 — bảng «Theo nhóm việc» đầu tab Diễn biến (hình Drive NV-CN chi tiet). Chỉ đọc, quyền XEM; SP chỉ cho xem việc của mình (quản trị chọn người).
    [HttpPost, Route("nhom-viec")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ChiTietNhomViec(BaoCaoMauRequest r)
    {
        try
        {
            r ??= new();
            // màn cá nhân KHÔNG nhận DuAnId (xem theo dự án đi qua quyền «Quản lý dự án»: api/quanlyduan/nhom-viec)
            var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(r.Json) ? "{}" : r.Json); o.Remove("DuAnId"); r.Json = o.ToString(Newtonsoft.Json.Formatting.None);
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().ChiTietNhomViec(r);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "nhom-viec: " + ex.Message)); }
    }

    // 04/12/2026 — tab «Diễn biến công việc» (hình Drive ban CN / ban TP-QL-GĐ): còn hạn / sắp trễ hạn / trễ hạn + thanh diễn biến. Chỉ đọc, quyền XEM.
    [HttpPost, Route("dien-bien")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult DienBienViec(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().DienBienViec(r ?? new());
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "dien-bien: " + ex.Message)); }
    }

    // 04/12/2026 — tab «Dự án của tôi» (hình Drive BC cá nhân-3): DA chủ trì · có tham gia · đang duy trì. Chỉ đọc, quyền XEM màn này.
    [HttpPost, Route("da-toi")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult DuAnCuaToi(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().DuAnCuaToi(r ?? new());
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "da-toi: " + ex.Message)); }
    }
}
