using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.DIEMTHANG;

namespace BE.Controllers.QUANLYNHANSU
{
    // api/diemthang/thuong-* — Cấu hình thưởng động (12/12/2026, đợt 1). Cùng nhóm route Điểm đánh giá & KPI (quyền dùng chung, không quyền mới).
    // Quyền kiểm ở SQL dbo.fn_THUONG_Quyen: sửa = ceo / Duyệt «Điểm đánh giá & KPI» (+ Kế toán ở phạm vi dự án); xem thêm chủ trì dự án mình.
    // thuong-gialap / thuong-kiem CHỈ ĐỌC. Ghi ảnh chụp chốt (GHI) không mở qua API — chỉ từ luồng chốt (đợt 4).
    [Route("api/diemthang")]
    [ApiController]
    public class ThuongCauHinhController : BaseController<ThuongCauHinhController>
    {
        private readonly IThuongCauHinhService _svc;
        public ThuongCauHinhController(IThuongCauHinhService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("diemthang/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        private static System.Text.Json.JsonElement R(System.Text.Json.JsonElement? r) => r ?? System.Text.Json.JsonDocument.Parse("{}").RootElement;
        [HttpPost, Route("thuong-thamso")][AttributePermission(Action = ActionType.NONE)] public IActionResult ThamSo([FromBody] System.Text.Json.JsonElement? r) => Bat(() => _svc.ThamSo(R(r)), "thuong-thamso");
        [HttpPost, Route("thuong-congthuc")][AttributePermission(Action = ActionType.NONE)] public IActionResult CongThuc([FromBody] System.Text.Json.JsonElement? r) => Bat(() => _svc.CongThuc(R(r)), "thuong-congthuc");
        [HttpPost, Route("thuong-kiem")][AttributePermission(Action = ActionType.NONE)] public IActionResult Kiem([FromBody] System.Text.Json.JsonElement? r) => Bat(() => _svc.Kiem(R(r)), "thuong-kiem");
        [HttpPost, Route("thuong-gialap")][AttributePermission(Action = ActionType.NONE)] public IActionResult GiaLap([FromBody] System.Text.Json.JsonElement? r) => Bat(() => _svc.GiaLap(R(r)), "thuong-gialap");
        [HttpPost, Route("thuong-chot")][AttributePermission(Action = ActionType.NONE)] public IActionResult Chot([FromBody] System.Text.Json.JsonElement? r) => Bat(() => _svc.Chot(R(r)), "thuong-chot");
        // 12/12 đợt 10–12: giải ngân phần giữ lại · giả lập chi thưởng dự án theo cấp (quyền kiểm ở SQL: fn_THUONG_Quyen / fn_THUONG_QuyenGiaLap)
        [HttpPost, Route("thuong-giulai")][AttributePermission(Action = ActionType.NONE)] public IActionResult GiuLai([FromBody] System.Text.Json.JsonElement? r) => Bat(() => _svc.GiuLai(R(r)), "thuong-giulai");
        [HttpPost, Route("thuong-gialap-duan")][AttributePermission(Action = ActionType.NONE)] public IActionResult GiaLapDuAn([FromBody] System.Text.Json.JsonElement? r) => Bat(() => _svc.GiaLapDuAn(R(r)), "thuong-gialap-duan");
    }
}
