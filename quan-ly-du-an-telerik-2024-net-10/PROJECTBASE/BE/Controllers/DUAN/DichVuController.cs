using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.DICHVU;
using REPONSITORY.DUAN.DICHVU;

namespace BE.Controllers.DUAN
{
    // api/dichvu/* — Giai đoạn 2 (30/11/2026): heatmap nguồn lực, helpdesk SLA, thuê bao MRR/ARR
    [Route("api/dichvu")]
    [ApiController]
    public class DichVuController : BaseController<DichVuController>
    {
        private readonly IDichVuService _svc;
        public DichVuController(IDichVuService svc) { _svc = svc; }
        private IActionResult Bat<TD>(System.Func<MODELS.BaseResponse<TD>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("dichvu/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("nguonluc-heatmap")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult Heatmap(HeatmapRequest r) => Bat(() => _svc.Heatmap(r ?? new HeatmapRequest()), "nguonluc-heatmap");
        [HttpPost, Route("helpdesk-list")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult Helpdesk(HelpdeskRequest r) => Bat(() => _svc.Helpdesk(r ?? new HelpdeskRequest()), "helpdesk-list");
        [HttpPost, Route("helpdesk-phanhoi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult HelpdeskPhanHoi(HelpdeskIdRequest r) => Bat(() => _svc.HelpdeskPhanHoi(r?.Id ?? System.Guid.Empty), "helpdesk-phanhoi");
        [HttpPost, Route("thuebao")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThueBao(ThueBaoRequest r) => Bat(() => _svc.ThueBao(r ?? new ThueBaoRequest()), "thuebao");
        [HttpPost, Route("helpdesk-tao-congviec")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TaoCongViec(TaoCongViecTuYeuCauRequest r) => Bat(() => _svc.TaoCongViec(r), "helpdesk-tao-congviec");
        [HttpPost, Route("goigio")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult GoiGio(GoiGioRequest r) => Bat(() => _svc.GoiGio(r ?? new GoiGioRequest()), "goigio");
    }
}
