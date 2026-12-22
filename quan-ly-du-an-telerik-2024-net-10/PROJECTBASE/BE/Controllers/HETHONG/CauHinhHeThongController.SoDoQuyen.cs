using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.PHANQUYENTRACUU;
using System.Linq;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 06/12/2026 — api/cauhinhhethong/sodo-quyen: tab «Sơ đồ phân quyền» (sơ đồ tư duy vai trò → tài khoản → chức năng → quyền,
    // + quyền phân hệ dùng chung PhanHeQuyen, uỷ quyền đang hiệu lực, cờ ADMIN_LA_CEO). CHỈ ĐỌC — dùng chung quyền XEM trang Cấu hình hệ thống.
    // SQL: DOCUMENTS/HeThong/phanquyen_sodo_tuduy_06-12.sql (sp_HT_PhanQuyen_SoDo)
    public partial class CauHinhHeThongController
    {
        [HttpPost, Route("sodo-quyen")][AttributePermission(Action = ActionType.XEM)]
        public IActionResult SoDoQuyen()
        {
            try
            {
                var kq = HttpContext.RequestServices.GetRequiredService<IPhanQuyenTraCuuService>().SoDo();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                // quyền phân hệ dùng chung: danh sách ở C# (MODELS.COMMON.PhanHeQuyen) — gửi kèm để sơ đồ dùng đúng một nguồn với FE/BE xét quyền
                var phanHe = PhanHeQuyen.DanhSach.Select(x => new { Ma = x.Key, Goc = x.Value.Goc, Ten = x.Value.Ten, TienTo = x.Value.TienTo }).ToList();
                return Ok(new ApiOkResponse(new { SoDo = kq.Data, PhanHe = phanHe }));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
