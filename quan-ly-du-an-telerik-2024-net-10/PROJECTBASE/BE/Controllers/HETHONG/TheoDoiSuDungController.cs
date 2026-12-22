using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.HETHONG.THEODOISUDUNG;

namespace BE.Controllers.HETHONG
{
    // api/theodoisudung/* — Theo dõi sử dụng: ghi lượt dùng (fire-and-forget) + thống kê nhiều/ít nhất (05/12/2026).
    [Route("api/theodoisudung")]
    [ApiController]
    public class TheoDoiSuDungController : BaseController<TheoDoiSuDungController>
    {
        private readonly ITheoDoiSuDungService _svc;
        public TheoDoiSuDungController(ITheoDoiSuDungService svc) { _svc = svc; }

        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("theodoisudung/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        [HttpPost, Route("ghi")][AttributePermission(Action = ActionType.NONE)] public IActionResult Ghi(TheoDoiSuDungRequest r) => Bat(() => _svc.Ghi(r ?? new()), "ghi");
        [HttpPost, Route("goi-y")][AttributePermission(Action = ActionType.NONE)] public IActionResult GoiY(TheoDoiSuDungRequest r) => Bat(() => _svc.GoiY(r ?? new()), "goi-y");   // 07/12: trang chủ tự học — chỉ của chính mình
        [HttpPost, Route("caidat-vung")][AttributePermission(Action = ActionType.NONE)] public IActionResult CaiDatVung(TheoDoiSuDungRequest r) => Bat(() => _svc.CaiDatVung(r ?? new()), "caidat-vung");   // 14/12: múi giờ / ngôn ngữ của chính mình
        [HttpPost, Route("thong-ke")][AttributePermission(Action = ActionType.XEM)] public IActionResult ThongKe(TheoDoiSuDungRequest r) => Bat(() => _svc.ThongKe(r ?? new()), "thong-ke");
    }
}
