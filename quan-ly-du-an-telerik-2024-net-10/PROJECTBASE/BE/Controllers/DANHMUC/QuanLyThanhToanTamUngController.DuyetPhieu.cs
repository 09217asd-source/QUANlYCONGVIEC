using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.DANHMUC;

// 14/12/2026 — luồng duyệt 4 bước phiếu thanh toán tạm ứng (sp_TC_DuyetPhieu, DOCUMENTS/TaiChinh/tc_duyetphieu_4buoc_14-12.sql):
// tc-duyet/{trangthai|ls|cho-toi|ds|dem} = Xem màn; tc-duyet-nhanh = Duyệt màn (như xet-duyet); tc-tuchoi = Xem màn (SP chỉ cho người đang giữ phiếu hoặc chức năng «Duyệt thay»).
public partial class QuanLyThanhToanTamUngController
{
    [HttpPost, Route("tc-duyet/{lenh}")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TcDuyetDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        => string.Equals(lenh, "tuchoi", StringComparison.OrdinalIgnoreCase)
            ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."))
            : DuyetPhieuTC.Goi(this, "TT", lenh, r);

    [HttpPost, Route("tc-tuchoi")] [BE.Helper.TcBaoNgay]
    [AttributePermission(Action = ActionType.XEM)]   // người duyệt có thể chỉ có quyền Xem màn — SP chỉ cho người đang giữ phiếu / «Duyệt thay»
    public IActionResult TcTuChoi([FromBody] System.Text.Json.JsonElement? r) => DuyetPhieuTC.Goi(this, "TT", "tuchoi", r);

    /// <summary>16/12/2026 — đánh dấu «Đã chi» / bỏ đánh dấu: cần Xem màn, SP chỉ cho kế toán / ceo.</summary>
    [HttpPost, Route("tc-dachi")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TcDaChi([FromBody] TcDanhDauChiRequest r) => DuyetPhieuTC.DanhDauChi(this, "TT", r);

    /// <summary>Duyệt / trả lại nhanh nhiều phiếu (không ghi lại nội dung phiếu) — quyền Duyệt màn như route xet-duyet.</summary>
    [HttpPost, Route("tc-duyet-nhanh")] [BE.Helper.TcBaoNgay]
    [AttributePermission(Action = ActionType.DUYET)]
    public IActionResult TcDuyetNhanh([FromBody] TcDuyetNhanhRequest r) => DuyetPhieuTC.DuyetNhanh(this, r, _service.DuyetNhanh);
}
