using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.DUAN;

namespace BE.Controllers.DUAN
{
    // api/congviec-laplai/* (01/12/2026) — mẫu công việc lặp lại. FE /QuanLyCongViec/LapLaiApi/{id} kiểm quyền Quản lý công việc trước khi chuyển tiếp.
    // 10/12/2026: BE cũng kiểm cùng khoá (luu / sinh-ngay = Thêm hoặc Cập nhật, xoa = Xoá — như FE); sửa / xoá mẫu vẫn chỉ người tạo hoặc admin/ceo (service).
    [Route("api/congviec-laplai")]
    [ApiController]
    public class CongViecLapLaiController : BaseController<CongViecLapLaiController>
    {
        private readonly ICongViecLapLaiService _svc;
        public CongViecLapLaiController(ICongViecLapLaiService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("congviec-laplai/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.NONE)] public IActionResult DanhSach(LapLaiRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("du-an")][AttributePermission(Action = ActionType.NONE)] public IActionResult DuAn(LapLaiRequest r) => Bat(() => _svc.DuAn(r ?? new()), "du-an");
        [HttpPost, Route("luu")][AttributePermission(Action = ActionType.THEMMOI, HoacAction = ActionType.CAPNHAT, Controller = "quanlycongviec")] public IActionResult Luu(LapLaiRequest r) => Bat(() => _svc.Luu(r ?? new()), "luu");
        [HttpPost, Route("xoa")][AttributePermission(Action = ActionType.XOA, Controller = "quanlycongviec")] public IActionResult Xoa(LapLaiRequest r) => Bat(() => _svc.Xoa(r ?? new()), "xoa");
        // 13/12/2026 P1-B việc thường kỳ: gợi ý (của chính người dùng) · bỏ qua · điền sẵn từ một việc (SP tự kiểm người thuộc việc)
        [HttpPost, Route("goi-y")][AttributePermission(Action = ActionType.NONE)] public IActionResult GoiY(LapLaiRequest r) => Bat(() => _svc.GoiY(r ?? new()), "goi-y");
        [HttpPost, Route("bo-qua")][AttributePermission(Action = ActionType.NONE)] public IActionResult BoQua(LapLaiRequest r) => Bat(() => _svc.BoQua(r ?? new(), true), "bo-qua");
        [HttpPost, Route("bo-bo-qua")][AttributePermission(Action = ActionType.NONE)] public IActionResult BoBoQua(LapLaiRequest r) => Bat(() => _svc.BoQua(r ?? new(), false), "bo-bo-qua");
        [HttpPost, Route("tu-viec")][AttributePermission(Action = ActionType.NONE)] public IActionResult TuViec(LapLaiRequest r) => Bat(() => _svc.TuViec(r ?? new()), "tu-viec");
        [HttpPost, Route("sinh-ngay")][AttributePermission(Action = ActionType.THEMMOI, HoacAction = ActionType.CAPNHAT, Controller = "quanlycongviec")] public IActionResult SinhNgay(LapLaiRequest r) => Bat(() => _svc.SinhNgay(r ?? new()), "sinh-ngay");
    }
}
