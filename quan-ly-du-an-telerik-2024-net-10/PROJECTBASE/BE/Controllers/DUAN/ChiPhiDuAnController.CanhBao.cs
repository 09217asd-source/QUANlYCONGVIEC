using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 15/12/2026 — CẢNH BÁO DỰ ÁN: TIẾN ĐỘ · CHI PHÍ · DÒNG TIỀN (sp_DUAN_CanhBao).
    /// · canhbao-kiemviec: dải cảnh báo khi tạo / sửa việc (popup QLCV, Giao việc mới, hộp tạo nhanh) — quyền màn Công việc, KHÔNG chặn lưu.
    ///   Số tiền theo cùng mức với thanh sức khoẻ (tài chính đầy đủ / Kế toán / chủ trì / người xem chi phí trong phạm vi / QLDA được phân công).
    /// · canhbao-ds / canhbao-tinh: hộp «Cảnh báo dự án» — SP tự lọc theo 3 chức năng SYS_MENU (admin bật / tắt ở /VaiTro).
    /// · canhbao-ai: «✨ Diễn giải» — chỉ khi bấm; số liệu từ SP (quy tắc SQL), AI chỉ diễn giải «vì sao + nên làm gì trước»; lưu lại trong ngày.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        private int MucXemCanhBao(Guid? duAnId)
        {
            if (CoTaiChinhDayDu()) return 2;
            if (global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, MA_DINHMUC)) return 1;
            if (duAnId == null || duAnId == Guid.Empty) return 0;
            var trong = QuanLyDuAnController.TrongPhamViDuAn(HttpContext, duAnId);
            var chuTri = false;
            try { chuTri = ChuTriQuyen.LaChuTri(HttpContext, duAnId, ActionType.XEM); } catch { }
            if (chuTri) return 1;
            if (!trong) return 0;
            var (mucLaiLo, _) = QuyenLaiLo();
            return mucLaiLo >= 1 || global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, "quanlyduancontroller") ? 1 : 0;
        }

        [HttpPost, Route("canhbao-kiemviec")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult CanhBaoKiemViec(LaiLoDuAnRequest request)
            => Tra(LaiLo.CanhBaoDuAn("KIEM_VIEC", request, MucXemCanhBao(request.DuAnId), NguoiHienTai()), "CanhBaoKiemViec");

        [HttpPost, Route("canhbao-ds")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult CanhBaoDs(LaiLoDuAnRequest request)
            => Tra(LaiLo.CanhBaoDuAn("DS", request, 0, NguoiHienTai()), "CanhBaoDs");

        [HttpPost, Route("canhbao-tinh")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult CanhBaoTinh(LaiLoDuAnRequest request)
            => Tra(LaiLo.CanhBaoDuAn("TINH", request, 0, NguoiHienTai()), "CanhBaoTinh");

        private const string CB_AI_HUONG_DAN =
            "Bạn là trợ lý điều hành dự án của một công ty Việt Nam. Bạn nhận danh sách cảnh báo đã được hệ thống tính sẵn bằng quy tắc " +
            "(tiến độ, chi phí, dòng tiền) của MỘT dự án. Không bịa số, chỉ dùng số trong dữ liệu; không có số tiền thì không nói về tiền. " +
            "Viết tiếng Việt, 3–5 câu ngắn, giọng thẳng thắn, dễ hiểu cho người quản lý: (1) tình hình chung một câu; (2) vì sao các cảnh báo này " +
            "liên quan nhau (nếu có); (3) 2–3 việc nên làm TRƯỚC, nêu rõ ai (chủ trì / kế toán / tài chính) nên làm. " +
            "Trả về JSON đúng dạng {\"dien_giai\":\"...\"}, không thêm gì khác.";

        [HttpPost, Route("canhbao-ai")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public async Task<IActionResult> CanhBaoAi(LaiLoDuAnRequest request)
        {
            try
            {
                var muc = MucXemCanhBao(request.DuAnId);
                var dl = LaiLo.CanhBaoDuAn("AI_DULIEU", request, muc, NguoiHienTai());
                if (dl.Error) return Tra(dl, "CanhBaoAi");
                var node = dl.Data as JsonNode;
                var daHoi = node?["DaHoi"];
                var lamMoi = string.Equals(request.Lenh, "LAMMOI", StringComparison.OrdinalIgnoreCase);
                if (daHoi != null && !lamMoi)
                    return Ok(new ApiOkResponse(new { NoiDung = daHoi["NoiDung"]?.ToString(), Ai = daHoi["Ai"]?.ToString(), Luc = daHoi["NgayTao"]?.ToString(), DaLuu = true }));
                var co = node?["Co"] as JsonArray;
                if (co == null || co.Count == 0)
                    return Ok(new ApiOkResponse(new { NoiDung = "Dự án hiện không có cảnh báo nào — tiến độ, chi phí và dòng tiền đều trong ngưỡng.", Ai = (string?)null, DaLuu = false }));
                if (node is JsonObject o) o.Remove("DaHoi");
                using var het = new System.Threading.CancellationTokenSource(TimeSpan.FromSeconds(25));
                var (text, ai, loi) = await AiKhoa.HoiJson(HttpContext.RequestServices, "canhbao", CB_AI_HUONG_DAN,
                    "<du_lieu_du_an>\n" + node!.ToJsonString() + "\n</du_lieu_du_an>", 900, het.Token);
                if (text == null) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "CHUA_BAT"));
                var nd = text.Trim();
                int a = nd.IndexOf('{'), b = nd.LastIndexOf('}');
                if (a >= 0 && b > a)
                {
                    try
                    {
                        var kq = JsonSerializer.Deserialize<JsonElement>(nd[a..(b + 1)]);
                        if (kq.ValueKind == JsonValueKind.Object && kq.TryGetProperty("dien_giai", out var dg) && dg.ValueKind == JsonValueKind.String) nd = dg.GetString() ?? nd;
                    }
                    catch { }
                }
                if (nd.Length > 2000) nd = nd[..2000];
                var luu = new LaiLoDuAnRequest { DuAnId = request.DuAnId };
                LaiLo.CanhBaoDuAn("AI_LUU", luu, muc, NguoiHienTai(), JsonSerializer.Serialize(new { NoiDung = nd, Ai = ai }));
                return Ok(new ApiOkResponse(new { NoiDung = nd, Ai = ai, DaLuu = false }));
            }
            catch (OperationCanceledException) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "AI trả lời quá lâu — thử lại.")); }
            catch (Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
