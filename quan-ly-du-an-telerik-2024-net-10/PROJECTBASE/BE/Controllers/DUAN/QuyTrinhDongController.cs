using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.QUYTRINHDONG.Requests;
using REPONSITORY.DUAN.QUYTRINHDONG;

namespace BE.Controllers.DUAN;

[ApiController,Route("api/[controller]")]
public class QuyTrinhDongController(IQUYTRINHDONGService service) : BaseController<QuyTrinhDongController>
{
    private IActionResult ThucHien(Func<string, BaseResponse<object>> action)
    {
        IActionResult Loi(string thongBao) => Ok(new ApiResponse(false,400,thongBao));
        var ten = User.Identity?.Name;
        if (string.IsNullOrWhiteSpace(ten) || User.Identity?.IsAuthenticated != true || HttpContext.Items[UyQuyenLamThayMiddleware.KHOA] != null)
            return Loi("Vui lòng dùng tài khoản chính chủ.");
        if (!ModelState.IsValid) return Loi(CommonFunc.GetModelStateAPI(ModelState));
        try
        {
            var kq = action(ten);
            return kq.Error ? Loi(kq.Message) : Ok(new ApiOkResponse(kq.Data));
        }
        catch (Exception ex)
        {
            LogError(ten + " / Quy trình động",ex);
            return Loi("Chưa xử lý được yêu cầu. Tải lại để kiểm tra trạng thái và liên hệ quản trị nếu lỗi lặp lại.");
        }
    }

    [HttpPost("get-list"),AttributePermission(Action=ActionType.XEM)]
    public IActionResult GetList() => ThucHien(ten => service.GetList(ten,
        AttributePermission.CoQuyen(HttpContext,"quytrinhdong",ActionType.THEMMOI)));

    [HttpPost("get-nguoi"),AttributePermission(Action=ActionType.CAPNHAT)]
    public IActionResult GetNguoi() => ThucHien(service.GetNguoi);

    [HttpPost("insert"),AttributePermission(Action=ActionType.THEMMOI)]
    public IActionResult Insert(PostQuyTrinhDongRequest r) => ThucHien(ten => service.Insert(ten,r));

    [HttpPost("chay-thu"),AttributePermission(Action=ActionType.THEMMOI)]
    public IActionResult ChayThu(LenhQuyTrinhDongRequest r) => ThucHien(ten => service.XuLy(ten,r,"THU"));

    [HttpPost("gui"),AttributePermission(Action=ActionType.THEMMOI)]
    public IActionResult Gui(LenhQuyTrinhDongRequest r) => ThucHien(ten => service.XuLy(ten,r,"GUI"));

    [HttpPost("duyet"),AttributePermission(Action=ActionType.DUYET)]
    public IActionResult Duyet(LenhQuyTrinhDongRequest r) => ThucHien(ten => service.XuLy(ten,r,"DUYET"));

    [HttpPost("tra"),AttributePermission(Action=ActionType.DUYET)]
    public IActionResult Tra(LenhQuyTrinhDongRequest r) => ThucHien(ten => service.XuLy(ten,r,"TRA"));
}
