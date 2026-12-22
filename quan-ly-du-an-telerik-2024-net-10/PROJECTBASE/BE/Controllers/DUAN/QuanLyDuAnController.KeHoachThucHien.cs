using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using REPONSITORY.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN;

// 14/12/2026 — «Cập nhật / Thêm dự án» tab 03 «Kế hoạch thực hiện» (lập kế hoạch kinh phí của dự án) TÁCH RỜI «Lập kế hoạch kinh phí»
// (màn Kế hoạch chi phí). Chủ dự án: «hai chức năng… tách rời ra chứ không phải liên kết»; «người có thẩm quyền vào cập nhật dự án thì
// cập nhật luôn… tự động lưu trong đây, chỉnh sửa trong đây, không cần qua bước quy trình phê duyệt».
// → Quyền theo màn Quản lý dự án (không còn mượn quyền màn Kế hoạch chi phí):
//    đọc / lịch sử: dự án trong phạm vi người gọi (TrongPhamViDuAn);
//    lưu / phục hồi: người được SỬA dự án như popup Cập nhật dự án (SuaDuocDuAn = toàn quyền QLDA ∨ chủ trì ∨ quản lý chấm công dự án).
// 14/12 chiều (chủ dự án): tab Kế hoạch là chức năng riêng nhưng LƯU VÀO CHÍNH bảng «Lập kế hoạch kinh phí» + «Ghi nhận chi phí», không bước duyệt
// (sp_DUAN_KeHoachThucHien bản duan_khth_ghi_khcp_ghinhan_14-12.sql). Ghi nhận chi phí: khth-chi-luu / khth-chi-lich-su / khth-chi-phuc-hoi, cùng quyền lưu kế hoạch.
// Route cũ kehoachchiphi/khth-* (KeHoachChiPhiController.ThucHien.cs) giữ nguyên để bản FE cũ không gãy; FE mới gọi quanlyduan/khth-*.
public partial class QuanLyDuAnController
{
    [HttpPost, Route("khth-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthDoc(LaiLoDuAnRequest request) => KeHoachThucHien("DOC", request);

    [HttpPost, Route("khth-lich-su")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthLichSu(LaiLoDuAnRequest request) => KeHoachThucHien("LICHSU", request);

    [HttpPost, Route("khth-luu")]
    [AttributePermission(Action = ActionType.XEM)]   // quyền thật = SuaDuocDuAn (như popup Cập nhật dự án)
    public IActionResult KhthLuu(LaiLoDuAnRequest request) => KeHoachThucHien("LUU", request);

    [HttpPost, Route("khth-phuc-hoi")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthPhucHoi(LaiLoDuAnRequest request) => KeHoachThucHien("PHUCHOI", request);

    [HttpPost, Route("khth-chi-luu")]
    [AttributePermission(Action = ActionType.XEM)]   // quyền thật = SuaDuocDuAn
    public IActionResult KhthChiLuu(LaiLoDuAnRequest request) => KeHoachThucHien("CHI_LUU", request);

    [HttpPost, Route("khth-chi-lich-su")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthChiLichSu(LaiLoDuAnRequest request) => KeHoachThucHien("CHI_LICHSU", request);

    [HttpPost, Route("khth-chi-phuc-hoi")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthChiPhucHoi(LaiLoDuAnRequest request) => KeHoachThucHien("CHI_PHUCHOI", request);

    // 15/12: phiên bản kế hoạch như công ty lớn — dự toán trước hợp đồng → kế hoạch gốc (sau ký) → điều chỉnh (có lý do).
    // Đọc: trong phạm vi dự án. Ghi (Lenh = CHUP · XOA · THAMSO · PHUTHUOC · RUIRO · RUIROXOA · LICH · MOC · MOCXOA · TIENDO · PHUTRACH — 15/12 phụ thuộc công việc + sổ rủi ro & vấn đề + lịch làm việc + mốc quan trọng + khai % tiến độ + người phụ trách): người sửa được dự án (như lưu kế hoạch).
    [HttpPost, Route("khth-pb-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthPhienBanDoc(LaiLoDuAnRequest request) => KeHoachPhienBan("DS", request);

    [HttpPost, Route("khth-pb-ghi")]
    [AttributePermission(Action = ActionType.XEM)]   // quyền thật = SuaDuocDuAn
    public IActionResult KhthPhienBanGhi(LaiLoDuAnRequest request)
    {
        var l = (request?.Lenh ?? "").Trim().ToUpperInvariant();
        if (l != "CHUP" && l != "XOA" && l != "THAMSO" && l != "PHUTHUOC" && l != "RUIRO" && l != "RUIROXOA" && l != "LICH" && l != "MOC" && l != "MOCXOA" && l != "TIENDO" && l != "PHUTRACH") return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lệnh phiên bản không hợp lệ."));
        return KeHoachPhienBan(l, request!);
    }

    // 15/12: «Chép kế hoạch từ dự án khác» — danh sách mẫu (chỉ dự án trong phạm vi người gọi, trừ người thấy 100% dự án);
    // nội dung mẫu đọc qua khth-doc (kiểm TrongPhamViDuAn của dự án mẫu); chép chỉ trên màn hình, ghi khi người dùng bấm Lưu (SuaDuocDuAn).
    [HttpPost, Route("khth-mau-ds")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthMauDs(LaiLoDuAnRequest request)
    {
        try
        {
            var lailo = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();
            var tim = (request?.DanhSach ?? "").Trim();
            var kq = lailo.KeHoachMauDs(request?.DuAnId, HttpContext.User.Identity?.Name ?? "", XemToanBoDuAn(HttpContext), tim.Length > 200 ? tim[..200] : tim);
            if (kq.Error) throw new Exception(kq.Message);
            return Ok(new ApiOkResponse(CanViewProjectContract(HttpContext) || kq.Data == null ? kq.Data : LocTien(kq.Data, false)));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / Lỗi KhthMauDs", HttpContext.User.Identity?.Name), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    private IActionResult KeHoachPhienBan(string lenh, LaiLoDuAnRequest request)
    {
        try
        {
            if (request?.DuAnId == null || request.DuAnId == Guid.Empty) throw new Exception("Lưu Thông tin chung của dự án trước.");
            bool ghi = lenh != "DS";
            if (ghi ? !SuaDuocDuAn(HttpContext, request.DuAnId.Value) : !TrongPhamViDuAn(HttpContext, request.DuAnId.Value))
                return Cam(ghi ? "Bạn chỉ được chốt phiên bản kế hoạch cho dự án mình chủ trì hoặc quản lý." : "Dự án không thuộc phạm vi của bạn.");
            var lailo = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();
            var kq = lailo.KeHoachPhienBan(lenh, request, HttpContext.User.Identity?.Name ?? "system");
            if (kq.Error) throw new Exception(kq.Message);
            return Ok(new ApiOkResponse(LocTien(kq.Data, request.DuAnId.Value)));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / Lỗi KeHoachPhienBan {1}", HttpContext.User.Identity?.Name, lenh), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    // 14/12 tối: tab 01 «Hợp đồng và mốc thời gian» — thời gian thực hiện → hạn chót tự tính; cùng quyền như popup Cập nhật dự án (không cần quyền xem hợp đồng)
    [HttpPost, Route("hopdong-thoihan-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HopDongThoiHanDoc(LaiLoDuAnRequest request) => HopDongThoiHan("DOC", request);

    [HttpPost, Route("hopdong-thoihan-luu")]
    [AttributePermission(Action = ActionType.XEM)]   // quyền thật = SuaDuocDuAn
    public IActionResult HopDongThoiHanLuu(LaiLoDuAnRequest request) => HopDongThoiHan("LUU", request);

    private IActionResult HopDongThoiHan(string lenh, LaiLoDuAnRequest request)
    {
        try
        {
            bool ghi = lenh == "LUU";
            // 14/12 tối: dự án chưa lưu (popup Thêm mới) chỉ đọc ngày lễ để tính hạn chót — không dữ liệu dự án nào
            if (!ghi && (request?.DuAnId == null || request.DuAnId == Guid.Empty)) { request ??= new LaiLoDuAnRequest(); request.DuAnId = null; }
            else if (request?.DuAnId == null || request.DuAnId == Guid.Empty) throw new Exception("Lưu Thông tin chung của dự án trước.");
            if (request.DuAnId != null && (ghi ? !SuaDuocDuAn(HttpContext, request.DuAnId.Value) : !TrongPhamViDuAn(HttpContext, request.DuAnId.Value)))
                return Cam(ghi ? "Bạn không được sửa dự án này." : "Dự án không thuộc phạm vi của bạn.");
            var lailo = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();
            var kq = lailo.HopDongThoiHan(lenh, request, HttpContext.User.Identity?.Name ?? "system");
            if (kq.Error) throw new Exception(kq.Message);
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / Lỗi HopDongThoiHan {1}", HttpContext.User.Identity?.Name, lenh), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    private IActionResult KeHoachThucHien(string lenh, LaiLoDuAnRequest request)
    {
        try
        {
            if (request?.DuAnId == null || request.DuAnId == Guid.Empty) throw new Exception("Lưu Thông tin chung của dự án trước.");
            var duAnId = request.DuAnId.Value;
            bool ghi = lenh == "LUU" || lenh == "PHUCHOI" || lenh == "CHI_LUU" || lenh == "CHI_PHUCHOI";
            if (ghi ? !SuaDuocDuAn(HttpContext, duAnId) : !TrongPhamViDuAn(HttpContext, duAnId))
                return Cam(ghi  ? "Bạn chỉ được lập kế hoạch / ghi nhận chi phí cho dự án mình chủ trì hoặc quản lý." : "Dự án không thuộc phạm vi của bạn.");
            if (lenh is "LICHSU" or "CHI_LICHSU" && !XemTienKeHoach(HttpContext, duAnId)) return Cam(KHONG_XEM_TIEN);
            var id = HttpContext.User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
            Guid? tk = Guid.TryParse(id, out var g) ? g : null;
            var lailo = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();
            // phạm vi đã xét ở trên → không lọc thêm ở SQL
            var kq = lailo.KeHoachThucHien(lenh, request, tk, false, HttpContext.User.Identity?.Name ?? "system");
            if (kq.Error) throw new Exception(kq.Message);
            return Ok(new ApiOkResponse(LocTien(kq.Data, duAnId)));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / Lỗi KeHoachThucHien (QLDA) {1}", HttpContext.User.Identity?.Name, lenh), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
}
