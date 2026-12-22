using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.DUAN;

namespace BE.Controllers.DUAN
{
    // api/congviec-morong/* (01/12/2026) — checklist, người theo dõi, nhãn trên công việc + OKR. FE /QuanLyCongViec/MoRongApi/{id} kiểm quyền xem QLCV;
    // quyền sửa mục tiêu OKR kiểm trong service (người tạo / người phụ trách / admin, ceo).
    [Route("api/congviec-morong")]
    [ApiController]
    public class CongViecMoRongController : BaseController<CongViecMoRongController>
    {
        private readonly ICongViecMoRongService _svc;
        public CongViecMoRongController(ICongViecMoRongService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("congviec-morong/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("tong-hop")][AttributePermission(Action = ActionType.NONE)] public IActionResult TongHop(CvMoRongRequest r) => Bat(() => _svc.TongHop(r ?? new()), "tong-hop");
        [HttpPost, Route("tom-tat")][AttributePermission(Action = ActionType.NONE)] public IActionResult TomTat(CvMoRongRequest r) => Bat(() => _svc.TomTat(r ?? new()), "tom-tat");
        [HttpPost, Route("con-dem")][AttributePermission(Action = ActionType.NONE)] public IActionResult ConDem(CvMoRongRequest r) => Bat(() => _svc.ConDem(r ?? new()), "con-dem");   // 10/12/2026 chỉ đếm, cảnh báo giờ ở việc chính
        [HttpPost, Route("checklist-luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult ChecklistLuu(CvMoRongRequest r) => Bat(() => _svc.ChecklistLuu(r ?? new()), "checklist-luu");
        [HttpPost, Route("checklist-danh-dau")][AttributePermission(Action = ActionType.NONE)] public IActionResult ChecklistDanhDau(CvMoRongRequest r) => Bat(() => _svc.ChecklistDanhDau(r ?? new()), "checklist-danh-dau");
        [HttpPost, Route("checklist-xoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult ChecklistXoa(CvMoRongRequest r) => Bat(() => _svc.ChecklistXoa(r ?? new()), "checklist-xoa");
        [HttpPost, Route("theo-doi")][AttributePermission(Action = ActionType.NONE)] public IActionResult TheoDoi(CvMoRongRequest r) => Bat(() => _svc.TheoDoi(r ?? new()), "theo-doi");
        [HttpPost, Route("viec-theo-doi")][AttributePermission(Action = ActionType.NONE)] public IActionResult ViecTheoDoi(CvMoRongRequest r) => Bat(() => _svc.ViecToiTheoDoi(r ?? new()), "viec-theo-doi");
        [HttpPost, Route("nhan")][AttributePermission(Action = ActionType.NONE)] public IActionResult Nhan(CvMoRongRequest r) => Bat(() => _svc.NhanDs(r ?? new()), "nhan");
        [HttpPost, Route("nhan-gan")][AttributePermission(Action = ActionType.NONE)] public IActionResult NhanGan(CvMoRongRequest r) => Bat(() => _svc.NhanGan(r ?? new()), "nhan-gan");
        [HttpPost, Route("okr")][AttributePermission(Action = ActionType.NONE)] public IActionResult Okr(CvMoRongRequest r) => Bat(() => _svc.OkrDs(r ?? new()), "okr");
        [HttpPost, Route("okr-muctieu-luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult OkrMucTieuLuu(CvMoRongRequest r) => Bat(() => _svc.OkrMucTieuLuu(r ?? new()), "okr-muctieu-luu");
        [HttpPost, Route("okr-ketqua-luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult OkrKetQuaLuu(CvMoRongRequest r) => Bat(() => _svc.OkrKetQuaLuu(r ?? new()), "okr-ketqua-luu");
        [HttpPost, Route("truong")][AttributePermission(Action = ActionType.NONE)] public IActionResult Truong(CvMoRongRequest r) => Bat(() => _svc.TruongDs(r ?? new()), "truong");
        [HttpPost, Route("truong-dinh-nghia")][AttributePermission(Action = ActionType.NONE)] public IActionResult TruongDinhNghia(CvMoRongRequest r) => Bat(() => _svc.TruongDinhNghiaLuu(r ?? new()), "truong-dinh-nghia");
        [HttpPost, Route("truong-gia-tri")][AttributePermission(Action = ActionType.NONE)] public IActionResult TruongGiaTri(CvMoRongRequest r) => Bat(() => _svc.TruongGiaTriLuu(r ?? new()), "truong-gia-tri");
        [HttpPost, Route("lich")][AttributePermission(Action = ActionType.NONE)] public IActionResult Lich(CvMoRongRequest r) => Bat(() => _svc.Lich(r ?? new()), "lich");
        [HttpPost, Route("okr-xoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult OkrXoa(CvMoRongRequest r) => Bat(() => _svc.OkrXoa(r ?? new()), "okr-xoa");
    }
}
