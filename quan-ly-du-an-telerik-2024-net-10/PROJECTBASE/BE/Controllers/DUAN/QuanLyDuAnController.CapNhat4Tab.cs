using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using REPONSITORY.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN;

// 16/12/2026 — «Cập nhật dự án» 4 tab (thiết kế chủ dự án 16/12; DOCUMENTS/DuAn/duan_capnhat_4tab_16-12.sql). Quyền kiểm ở máy chủ:
//   đọc            dự án trong phạm vi người gọi (TrongPhamViDuAn); số tiền dự toán chỉ trả khi XemTienKeHoach (QuanLyDuAnController.XemTien.cs)
//   lưu            người được sửa dự án (SuaDuocDuAn = toàn quyền QLDA ∨ chủ trì ∨ quản lý dự án)
//   số hợp đồng    chỉ trả / nhận khi CanViewProjectContract
//   duyệt          người có quyền Duyệt màn Kế hoạch chi phí trong phạm vi dự án (fn_DUAN_KHCP_NguoiDuyet, admin phân công) — thủ tục kiểm
public partial class QuanLyDuAnController
{
    [HttpPost, Route("bosung-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult BoSungDoc(LaiLoDuAnRequest request) => CapNhat4Tab("bosung", "DOC", request, false);

    [HttpPost, Route("bosung-ma")]   // mã dự án đã dùng chưa (chỉ trả tên dự án trùng mã)
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult BoSungMa(LaiLoDuAnRequest request) => CapNhat4Tab("bosung", "MA", request, false);

    [HttpPost, Route("bosung-khach")]   // MST, địa chỉ, người liên hệ từ danh mục khách hàng
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult BoSungKhach(LaiLoDuAnRequest request) => CapNhat4Tab("bosung", "KHACH", request, false);

    [HttpPost, Route("bosung-luu")]
    [AttributePermission(Action = ActionType.XEM)]   // quyền thật = SuaDuocDuAn
    public IActionResult BoSungLuu(LaiLoDuAnRequest request) => CapNhat4Tab("bosung", "LUU", request, true);

    [HttpPost, Route("khth-nl-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthNguonLucDoc(LaiLoDuAnRequest request) => CapNhat4Tab("nguonluc", "DOC", request, false);

    [HttpPost, Route("khth-nl-nhan-su")]   // 16/12 đặc tả 7.5: danh mục nhân sự + khả năng bố trí (không có mức lương từng người)
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthNguonLucNhanSu(LaiLoDuAnRequest request) => CapNhat4Tab("nguonluc", "NHANSU", request, true);   // true = chỉ người được sửa dự án

    [HttpPost, Route("khth-nl-lich-su")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthNguonLucLichSu(LaiLoDuAnRequest request) => CapNhat4Tab("nguonluc", "LICHSU", request, false);

    [HttpPost, Route("khth-nl-luu")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthNguonLucLuu(LaiLoDuAnRequest request) => CapNhat4Tab("nguonluc", "LUU", request, true);

    [HttpPost, Route("khth-nl-phuc-hoi")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthNguonLucPhucHoi(LaiLoDuAnRequest request) => CapNhat4Tab("nguonluc", "PHUCHOI", request, true);

    [HttpPost, Route("khth-duyet")]   // Lenh = DOC · TRINH · RUT · DUYET · TRALAI · DIEUCHINH · HUYDC (bỏ bản điều chỉnh) · KTKIEM (16/12: Kế toán kiểm tra — Đạt / Cần sửa, chức năng SYS_MENU kiểm trong thủ tục)
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult KhthDuyet(LaiLoDuAnRequest request)
    {
        var l = (request?.Lenh ?? "DOC").Trim().ToUpperInvariant();
        if (l is not ("DOC" or "TRINH" or "RUT" or "DUYET" or "TRALAI" or "DIEUCHINH" or "HUYDC" or "KTKIEM"))
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lệnh không hợp lệ."));
        return CapNhat4Tab("duyet", l, request!, false);   // người duyệt có thể không được sửa dự án → thủ tục kiểm từng lệnh
    }

    private IActionResult CapNhat4Tab(string loai, string lenh, LaiLoDuAnRequest request, bool ghi)
    {
        try
        {
            request ??= new LaiLoDuAnRequest();
            var ten = HttpContext.User.Identity?.Name ?? "system";
            bool traCuu = lenh is "MA" or "KHACH";   // tra danh mục khi dự án chưa lưu
            if (!traCuu)
            {
                if (request.DuAnId == null || request.DuAnId == Guid.Empty) throw new Exception("Lưu Thông tin chung của dự án trước.");
                if (ghi ? !SuaDuocDuAn(HttpContext, request.DuAnId.Value) : !TrongPhamViDuAn(HttpContext, request.DuAnId.Value))
                    return Cam(ghi ? "Bạn chỉ được sửa dự án mình chủ trì hoặc quản lý." : "Dự án không thuộc phạm vi của bạn.");
                if (lenh == "LICHSU" && !XemTienKeHoach(HttpContext, request.DuAnId.Value)) return Cam(KHONG_XEM_TIEN);
            }
            var dv = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();
            bool xemHD = CanViewProjectContract(HttpContext);
            BaseResponse<object> kq = loai switch
            {
                "bosung" => dv.ThongTinBoSung(lenh, request, xemHD, ten),
                "nguonluc" => dv.KeHoachNguonLuc(lenh, request, xemHD, ten),
                _ => dv.KeHoachDuyet(lenh, request, ten.Equals("ceo", StringComparison.OrdinalIgnoreCase) || REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(HttpContext),
                    SuaDuocDuAn(HttpContext, request.DuAnId!.Value), ten)
            };
            if (kq.Error) throw new Exception(kq.Message);
            return Ok(new ApiOkResponse(traCuu ? kq.Data : LocTien(kq.Data, request.DuAnId!.Value)));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / Lỗi CapNhat4Tab {1} {2}", HttpContext.User.Identity?.Name, loai, lenh), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
}
