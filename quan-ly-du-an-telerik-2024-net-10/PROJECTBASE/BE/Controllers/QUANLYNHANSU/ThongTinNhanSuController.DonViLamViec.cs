using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using System.Text.Json;

namespace BE.Controllers.QUANLYNHANSU
{
    // 12/12/2026 — ĐA ĐƠN VỊ CÁCH B, ĐỢT B2: quan hệ làm việc (một người làm ở nhiều đơn vị) — api/thongtinnhansu/nsdv-{lệnh}.
    // Quyền dùng chung màn Thông tin nhân sự: tra CCCD / gửi / huỷ đề nghị = Thêm; xem = Xem; đóng / mở lại quan hệ = Cập nhật.
    // Duyệt / từ chối: NONE ở đây — sp_HR_NhanSu_DonVi chỉ cho ceo (dbo.fn_HT_LaCeo) ở chế độ «xem tất cả».
    // SQL: DOCUMENTS/HeThong/dadonvi_B2_quanhe_lamviec_12-12.sql · service: ThongTinNhanSuService.DonViLamViec.cs
    public partial class ThongTinNhanSuController
    {
        private IActionResult NsdvBat(string lenh, JsonElement thamSo)
        {
            try
            {
                var kq = _service.NsDonVi(lenh, thamSo, HttpContext.User.Identity?.Name);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi nsdv-" + lenh), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("nsdv-tim")][AttributePermission(Action = ActionType.THEMMOI)] public IActionResult NsdvTim([FromBody] JsonElement t) => NsdvBat("tim", t);
        [HttpPost, Route("nsdv-denghi")][AttributePermission(Action = ActionType.THEMMOI)] public IActionResult NsdvDeNghi([FromBody] JsonElement t) => NsdvBat("denghi", t);
        [HttpPost, Route("nsdv-huy")][AttributePermission(Action = ActionType.THEMMOI)] public IActionResult NsdvHuy([FromBody] JsonElement t) => NsdvBat("huy", t);
        [HttpPost, Route("nsdv-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsdvDs([FromBody] JsonElement t) => NsdvBat("ds", t);
        [HttpPost, Route("nsdv-choduyet")][AttributePermission(Action = ActionType.NONE)] public IActionResult NsdvChoDuyet([FromBody] JsonElement t) => NsdvBat("choduyet", t);
        [HttpPost, Route("nsdv-ls")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsdvLs([FromBody] JsonElement t) => NsdvBat("ls", t);
        [HttpPost, Route("nsdv-dong")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsdvDong([FromBody] JsonElement t) => NsdvBat("dong", t);
        [HttpPost, Route("nsdv-molai")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsdvMoLai([FromBody] JsonElement t) => NsdvBat("molai", t);
        [HttpPost, Route("nsdv-duyet")][AttributePermission(Action = ActionType.NONE)] public IActionResult NsdvDuyet([FromBody] JsonElement t) => NsdvBat("duyet", t);
        // B3b: tính lương đơn vị phụ — ChiXem=1 cần quyền xem lương, tính cần quyền ghi lương (cùng các màn lương sẵn có).
        [HttpPost, Route("nsdv-luong")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult NsdvLuong([FromBody] JsonElement t)
        {
            try
            {
                var chiXem = t.ValueKind == JsonValueKind.Object && t.TryGetProperty("ChiXem", out var cx)
                             && (cx.ValueKind == JsonValueKind.True || (cx.ValueKind == JsonValueKind.Number && cx.GetInt32() == 1));
                if (chiXem) KiemTraXemLuong(); else KiemTraGhiLuong();
                var kq = _service.NsLuongDonViPhu(t, HttpContext.User.Identity?.Name);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi nsdv-luong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        // B3c 12/12/2026: sửa loại NV / phòng ban / chức vụ / mức lương của quan hệ phụ = Cập nhật hồ sơ (như sửa MucLuong ở hồ sơ; SP kiểm đơn vị + lý do + nhật ký).
        [HttpPost, Route("nsdv-sua")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsdvSua([FromBody] JsonElement t) => NsdvBat("sua", t);
        // B3c: các đơn vị có người làm thêm — ô «Nhập cho đơn vị» trên màn lương (cần quyền xem lương như nsdv-luong ChiXem).
        [HttpPost, Route("nsdv-dvphu")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult NsdvDvPhu([FromBody] JsonElement t)
        {
            try { KiemTraXemLuong(); }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
            return NsdvBat("dvphu", t);
        }
        [HttpPost, Route("nsdv-tuchoi")][AttributePermission(Action = ActionType.NONE)] public IActionResult NsdvTuChoi([FromBody] JsonElement t) => NsdvBat("tuchoi", t);
    }
}
