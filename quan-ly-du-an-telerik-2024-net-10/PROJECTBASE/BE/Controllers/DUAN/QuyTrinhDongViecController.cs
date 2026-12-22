using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.QUYTRINHDONG;
using REPONSITORY.DUAN.QUYTRINHDONG;

namespace BE.Controllers.DUAN;

[ApiController, Route("api/[controller]")]
public class QuyTrinhDongViecController(IQUYTRINHDONGVIECService service) : BaseController<QuyTrinhDongViecController>
{
    private bool CoQuyen(string controller, ActionType action) =>
        AttributePermission.CoQuyen(HttpContext,controller,action);

    private IActionResult ThucHien(string lenh, Func<string,bool,BaseResponse<object>> action)
    {
        var user = User.Identity?.Name;
        if (string.IsNullOrEmpty(user) || User.Identity?.IsAuthenticated != true ||
            HttpContext.Items[UyQuyenLamThayMiddleware.KHOA] != null)
            return Ok(new ApiResponse(false,403,"Cần tài khoản chính chủ."));
        try
        {
            if (!ModelState.IsValid) return Ok(new ApiResponse(false,400,CommonFunc.GetModelStateAPI(ModelState)));
            var admin = CoQuyen("quytrinhdong",ActionType.CAPNHAT);
            var sua = CoQuyen("quanlycongviec",ActionType.CAPNHAT);
            var duyet = CoQuyen("xulycongviec",ActionType.DUYET);
            bool hopLe = lenh switch
            {
                "XEM" => admin || CoQuyen("quanlycongviec",ActionType.XEM) || CoQuyen("xulycongviec",ActionType.XEM),
                "GUI" => sua,
                "TUCHOT" => sua && duyet,
                "TRA" or "DUYET" => duyet,
                "DOISOAT" or "PHANCONG" => admin,
                _ => false
            };
            if (!hopLe) return Ok(new ApiResponse(false,403,"Không có quyền thực hiện thao tác này."));
            var result = action(user,admin);
            return result.Error ? Ok(new ApiResponse(false,400,result.Message)) : Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(user + " / Việc theo quy trình",ex);
            return Ok(new ApiResponse(false,400,"Không xử lý được. Hãy tải lại việc và kiểm tra cài đặt quy trình."));
        }
    }

    public record DuKienRequest(Guid DuAnId, Guid? LoaiCongViecId, Guid? NguoiThucHienId);

    [HttpPost("du-kien"),AttributePermission(Controller="quanlycongviec",Action=ActionType.THEMMOI)]
    public IActionResult DuKien(DuKienRequest r) => ThucHien("XEM",
        (ten,_) => service.DuKien(ten,r.DuAnId,r.LoaiCongViecId,r.NguoiThucHienId));

    public record ChiTietRequest(Guid Id);

    [HttpPost("chi-tiet"),AttributePermission(Action=ActionType.NONE)]
    public IActionResult ChiTiet(ChiTietRequest r) =>
        ThucHien("XEM",(ten,quanTri) => service.ChiTiet(ten,quanTri,r.Id));

    [HttpPost("danh-sach"),AttributePermission(Action=ActionType.NONE)]
    public IActionResult GetList() => ThucHien("XEM",service.GetList);

    [HttpPost("xu-ly"),AttributePermission(Action=ActionType.NONE)]
    public IActionResult XuLy(PostQuyTrinhDongViecRequest request) =>
        ThucHien(request?.Lenh ?? "",(ten,quanTri) => service.XuLy(ten,quanTri,request!));
}
