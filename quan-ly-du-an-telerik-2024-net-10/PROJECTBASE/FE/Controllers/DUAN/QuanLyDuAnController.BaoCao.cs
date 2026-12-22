using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    // 09/12/2026 — Màn «Báo cáo & Thống kê» (nhóm Quản lý dự án): danh sách dự án theo ĐÚNG thẩm quyền như Quản lý dự án,
    // chỉ XEM/theo dõi; chọn dự án → mẫu báo cáo load cột phải (tái dùng SBDaXem), nút «Mở lớn» bật popup.
    // Số liệu tài chính theo đúng quy định Quản lý dự án (ViewBag.XemChiPhi). + Cấu hình người báo cáo định kỳ (dùng trong Phân công).
    public partial class QuanLyDuAnController
    {
        // Proxy cấu hình người báo cáo định kỳ (BE tự kiểm quyền chủ trì/ceo)
        [HttpPost]
        public IActionResult BaoCaoCauHinh([FromBody] object body)
        {
            var res = this.PostAPI(URL_API.QUANLYDUAN_BAOCAO_CAUHINH, body ?? new { });
            if (!res.Status) return Json(new { IsSuccess = false, res.Message });
            return Json(new { IsSuccess = true, Data = res.Data });
        }

        // 13/12/2026 — «Báo cáo tổng hợp»: chức năng RIÊNG nhóm Thống kê - Báo cáo (SYS_MENU quanlyduan_baocaotonghopcontroller, chủ dự án chọn B).
        // Xét Xem theo chính dòng đó (mặc định vai trò nền «Cá nhân (tối giản)» — DOCUMENTS/DuAn/baocao_tonghop_menu_quyen_13-12.sql), admin tắt là chặn.
        // Bố cục theo hình (Tổng hợp chung · Báo cáo · Thống kê) = cùng view + cùng nguồn số với Báo cáo & Thống kê dự án, không tính song song.
        public IActionResult BaoCaoTongHop()
        {
            var chan = ChanTrangCon("quanlyduan_baocaotonghopcontroller");
            if (chan != null) return chan;
            ViewBag.TieuDeBaoCao = "Báo cáo & Thống kê";   // 13/12/2026 chủ dự án: dời vào nhóm Quản lý dự án, đổi tên «Báo cáo & Thống kê»
            return BaoCaoThongKe();
        }

        // Màn Báo cáo & Thống kê (2 cột)
        public IActionResult BaoCaoThongKe()
        {
            try
            {
                // số liệu tài chính theo đúng quy định Quản lý dự án (như ViewBag.XemChiPhi màn Index)
                ViewBag.XemChiPhi = GetPhanQuyen("dashboardtaichinhcontroller").IsXem
                    || (GetPhanQuyen("quanlychicontroller").IsXem && GetPhanQuyen("quanlythucontroller").IsXem && GetPhanQuyen("payrollcontroller").IsXem);
                try { ViewBag.ChuTri = JsonConvert.SerializeObject(ChuTriDuocSua().Select(x => x.ToString().ToLowerInvariant())); } catch { ViewBag.ChuTri = "[]"; }
                try { ViewBag.UserXem = GetUserName(); } catch { ViewBag.UserXem = ""; }
            }
            catch { }
            // 11/12: view nằm ở Views/DuAn/QuanLyDuAn (không phải Views/QuanLyDuAn) → phải chỉ đường dẫn đầy đủ như Index
            return View("~/Views/DuAn/QuanLyDuAn/BaoCaoThongKe.cshtml");
        }
    }
}
