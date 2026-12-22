using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace FE.Controllers
{
    // 07/12/2026 — «＋ Thêm» danh mục ngay trong ô chọn của màn nghiệp vụ (sb-dm-themnhanh.js). Quyền dùng chung, không tạo quyền mới:
    // được thêm khi có Thêm/Sửa ở MỘT màn nghiệp vụ dùng danh mục (MODELS.COMMON.DanhMucThemNhanh) hoặc ở chính danh mục (admin). BE kiểm lại thật.
    public partial class HomeController
    {
        /// <summary>?ds=chucdanh,dantoc… → { chucdanh: true, … } — chỉ để hiện/ẩn nút «＋ Thêm» trong ô chọn.</summary>
        [HttpGet]
        public IActionResult DmThemNhanhQuyen(string ds)
        {
            var kq = new Dictionary<string, bool>();
            var laAdmin = FE.Helpers.Common.LaToanQuyen(GetUserName());   // 12/12/2026: + «Toàn quyền như admin»
            foreach (var l in (ds ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries).Select(x => x.ToLowerInvariant()).Distinct().Take(30))
            {
                if (!DanhMucThemNhanh.Goc.ContainsKey(l)) { kq[l] = false; continue; }
                kq[l] = laAdmin || DanhMucThemNhanh.ControllerGoc(l).Append(l + "controller")
                    .Any(c => { var q = GetPhanQuyen(c); return q != null && (q.IsThem || q.IsCapNhat); });
            }
            return Json(new { IsSuccess = true, Data = kq });
        }

        [HttpPost]
        public async Task<IActionResult> DmThemNhanh([FromBody] DanhMucThemNhanhRequest r)
        {
            try
            {
                var kq = await PostAPIAsync("cauhinhhethong/danhmuc-themnhanh", r ?? new());
                var duLieu = kq.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = kq.Status, Message = kq.Status ? "" : kq.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
