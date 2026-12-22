using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;

namespace BE.Controllers.DUAN
{
    // 12/12/2026 — PHÂN CẤP QUYỀN THEO DỰ ÁN 3 màn chi phí (BE/Helper/ChiPhiPhanCap.cs, DOCUMENTS/TaiChinh/DeXuat_PhanCap_ChiPhiDuAn_12-12.md).
    //  - api/kehoachchiphi/phan-cap: phạm vi của người đang gọi {MoiDuAn, DuAn:[{DuAnId, Muc}]} — FE hiện nút theo từng dòng dự án.
    //    Chỉ trả thông tin của chính người gọi → không cần quyền màn (NONE), dùng chung cho Chi phí dự án / Ghi nhận chi phí.
    //  - LocTheoPhanCap: ô chọn dự án chỉ giữ dự án trong phạm vi khi không xem mọi dự án.
    public partial class KeHoachChiPhiController
    {
        [HttpPost, Route("phan-cap")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult PhanCap()
        {
            try
            {
                var nguoi = HttpContext.User?.Identity?.Name;
                if (string.IsNullOrWhiteSpace(nguoi)) throw new Exception("Vui lòng đăng nhập.");
                bool moi;
                try { moi = ChiPhiPhanCap.MoiDuAn(HttpContext); }
                catch { return Ok(new ApiOkResponse(new { MoiDuAn = true, DuAn = Array.Empty<object>(), ChuaCai = true })); }   // SQL chưa chạy
                var ds = ChiPhiPhanCap.DsCuaToi(HttpContext).Select(x => new { DuAnId = x.Key, Muc = x.Value }).ToList();
                return Ok(new ApiOkResponse(new { MoiDuAn = moi, DuAn = ds }));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi KeHoachChiPhi PhanCap", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        private List<MODELCombobox>? LocTheoPhanCap(List<MODELCombobox>? ds) => LocTheoPhanCap(HttpContext, ds);

        internal static List<MODELCombobox>? LocTheoPhanCap(Microsoft.AspNetCore.Http.HttpContext http, List<MODELCombobox>? ds)
        {
            if (ds == null || ChiPhiPhanCap.MoiDuAnAnToan(http)) return ds;
            try
            {
                var cua = ChiPhiPhanCap.DsCuaToi(http);
                return ds.Where(x => Guid.TryParse(x.Value, out var g) && cua.ContainsKey(g)).ToList();
            }
            catch { return new List<MODELCombobox>(); }
        }
    }
}
