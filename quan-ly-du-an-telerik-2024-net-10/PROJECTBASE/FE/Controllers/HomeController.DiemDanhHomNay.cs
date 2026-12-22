using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 12/12/2026 — chủ dự án: «Trong nhóm Chấm công – Sản lượng: bổ sung thêm chức năng menu Điểm danh hôm nay cho Ban Giám đốc».
    // Mục menu = dòng SYS_MENU home_menudiemdanhhomnaycontroller (nhóm «Chấm công – Sản lượng dự án», chỉ Xem — admin bật / tắt ở Phân quyền).
    // Menu dựng link bằng Url.Action(Action, Controller) nên không gắn được ?tham số → action chỉ chuyển hướng về Trang chủ kèm ?sbddhn=1,
    // sb-ddhn.js tự mở bảng «Điểm danh hôm nay» (bấm từ menu thì mở tại chỗ, không qua action này).
    // Quyền thật xét ở máy chủ mỗi lệnh ddhn-* (dbo.fn_CC_DDHN_CoQuyen: ceo · uỷ quyền từ ceo · quyền Xem chức năng này · admin)
    // — DOCUMENTS/ChamCong/CongTy/cc_diemdanh_homnay_menu_quyen_12-12.sql.
    public partial class HomeController
    {
        public IActionResult MenuDiemDanhHomNay() => Redirect("/Home/Index?sbddhn=1");
    }
}
