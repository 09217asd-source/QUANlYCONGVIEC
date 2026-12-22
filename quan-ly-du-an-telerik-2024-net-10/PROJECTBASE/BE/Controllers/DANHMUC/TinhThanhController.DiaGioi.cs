using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DANHMUC.TINHTHANH;

namespace BE.Controllers.DANHMUC
{
    // 11/12/2026 — api/tinhthanh/dg-{ds|luu|xoa|phuchoi|ls}: màn «Địa giới hành chính» (Tỉnh · Quận · Phường) + «Trạng thái tài sản»
    // («03. Danh mục dùng chung», chỉ admin). Thân lệnh JSON { Cap: tinh|huyen|xa|tts, ... } → dbo.sp_DM_DiaGioi.
    // Quyền theo controller của từng cấp (không quyền mới): ds/ls = Xem; lưu = Thêm (mới) / Cập nhật (sửa); xoá = Xoá; phục hồi = Xoá hoặc Cập nhật.
    public partial class TinhThanhController
    {
        [HttpPost, Route("dg-{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]   // quyền kiểm bên trong theo cấp
        public IActionResult DiaGioi(string lenh, [FromBody] System.Text.Json.JsonElement thamSo)
        {
            try
            {
                lenh = (lenh ?? "").Trim().ToLowerInvariant();
                var cap = thamSo.ValueKind == System.Text.Json.JsonValueKind.Object && thamSo.TryGetProperty("Cap", out var c) ? (c.GetString() ?? "").ToLowerInvariant() : "";
                var ctl = cap switch { "tinh" => "tinhthanh", "huyen" => "quanhuyen", "xa" => "phuongxa", "tts" => "trangthaitaisan", _ => null };
                if (ctl == null) return Ok(new ApiResponse(false, 400, "Cấp danh mục không hợp lệ."));
                var moi = lenh == "luu" && !(thamSo.TryGetProperty("Id", out var id) && id.ValueKind != System.Text.Json.JsonValueKind.Null && !string.IsNullOrWhiteSpace(id.ToString()));
                var can = lenh switch
                {
                    "ds" or "ls" => new[] { ActionType.XEM },
                    "luu" => new[] { moi ? ActionType.THEMMOI : ActionType.CAPNHAT },
                    "xoa" => new[] { ActionType.XOA },
                    "phuchoi" => new[] { ActionType.XOA, ActionType.CAPNHAT },
                    _ => null
                };
                if (can == null) return Ok(new ApiResponse(false, 400, "Chức năng không hợp lệ."));
                if (!AttributePermission.CoQuyen(HttpContext, ctl, can)) return Ok(new ApiResponse(false, 403, "Bạn chưa có quyền thực hiện chức năng này."));
                var kq = HttpContext.RequestServices.GetRequiredService<IDiaGioiService>().Chay(lenh, thamSo.GetRawText());
                if (kq.Error) return Ok(new ApiResponse(false, 400, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
