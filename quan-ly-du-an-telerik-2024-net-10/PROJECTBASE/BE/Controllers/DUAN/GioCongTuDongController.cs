using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.DUAN.QUANLYCONGVIEC;

namespace BE.Controllers.DUAN
{
    // api/giocongtudong/* — danh mục định mức giờ nhập liệu + cấu hình tự sinh công việc (Phase 19, 30/11/2026)
    [Route("api/giocongtudong")]
    [ApiController]
    public class GioCongTuDongController : BaseController<GioCongTuDongController>
    {
        private readonly IGioCongTuDongService _svc;
        public GioCongTuDongController(IGioCongTuDongService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("giocongtudong/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        public class IdReq { public System.Guid Id { get; set; } }

        // 10/12/2026: định mức giờ nhập liệu + cấu hình tự sinh việc ảnh hưởng giờ công / điểm của MỌI người (danh mục dùng chung) → chỉ admin/ceo
        // hoặc người có quyền Cập nhật «Cấu hình hệ thống» (quyền sẵn có). Không dùng khoá Quản lý công việc vì gần như mọi tài khoản có Thêm/Sửa ở đó.
        private IActionResult? ChanGhi()
        {
            if (AttributePermission.LaAdminCeoThat(HttpContext) || AttributePermission.CoQuyen(HttpContext, "cauhinhhethong", ActionType.CAPNHAT)) return null;
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Chỉ quản trị (admin/ceo) hoặc người có quyền cập nhật Cấu hình hệ thống được sửa định mức giờ nhập liệu."));
        }

        [HttpPost, Route("loai-list")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult LoaiList() => Bat(() => _svc.LoaiList(), "loai-list");
        [HttpPost, Route("loai-luu")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult LoaiLuu(GioCongLoaiRow r) => ChanGhi() ?? Bat(() => _svc.LoaiLuu(r ?? new GioCongLoaiRow()), "loai-luu");
        [HttpPost, Route("loai-xoa")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult LoaiXoa(IdReq r) => ChanGhi() ?? Bat(() => _svc.LoaiXoa(r?.Id ?? System.Guid.Empty), "loai-xoa");
        [HttpPost, Route("cauhinh")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult CauHinh() => Bat(() => _svc.CauHinh(), "cauhinh");
        [HttpPost, Route("cauhinh-luu")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult CauHinhLuu(GioCongCauHinhRow r) => ChanGhi() ?? Bat(() => _svc.CauHinhLuu(r ?? new GioCongCauHinhRow()), "cauhinh-luu");
    }
}
