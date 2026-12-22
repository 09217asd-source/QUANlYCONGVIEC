using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.NGHIEPVU
{
    // 11/12/2026 — lối vào menu «Quản lý Việc» theo thiết kế «Mô tả smartbee» (hình 1): «Phân công công việc» (màn 1.3 Giao việc)
    // và «Báo cáo nhanh» (màn 1.4). Menu dựng link bằng Url.Action nên không gắn được ?tham số → action chỉ chuyển hướng
    // sang màn gốc kèm link sâu có sẵn. Không quyền mới: SYS_MENU dòng riêng chép PHANQUYEN của xulycongvieccontroller.
    public partial class XuLyCongViecController
    {
        // 11/12/2026 khuya chủ dự án: «Phân công công việc» mở QLCV tab Phân việc (thay /XuLyCongViec/Index?ds=toigiao).
        // Mọi vai trò có dòng menu này (PROD 14 vai trò) đều có Xem quanlycongvieccontroller — không ai bị chặn.
        // 11/12/2026 khuya (lần 2) chủ dự án: «Sửa lại menu Giao việc — chức năng giao công việc của người có quyền (Lãnh đạo, Quản lý)
        // giao cho người khác theo thẩm quyền» → mở màn Giao việc (chế độ «Tôi giao» của Việc của tôi, hình 14), không còn tab Phân việc QLCV.
        // 12/12/2026 chủ dự án «Viết chức năng mới và cập nhật lại menu — chức năng cũ đặt tên khác: Xử lý công việc»:
        // menu «Giao việc» mở màn MỚI theo hình 1.3 (giao việc theo dòng kế hoạch dự án, sp_QCV_GiaoViec qua lệnh gv-ds của /QuanLyCongViec/KhoiLuong);
        // chế độ «Tôi giao» cũ của Việc của tôi đổi tên «Xử lý công việc», vẫn mở bằng /XuLyCongViec/Index?ds=toigiao (link hai chiều trên hai màn).
        public IActionResult MenuGiaoViec() => ChanTrangCon("xulycongviec_menugiaovieccontroller") ?? View("~/Views/NghiepVu/XuLyCongViec/GiaoViec.cshtml");

        // 11/12/2026 khuya chủ dự án: «Báo cáo nhanh» = mẫu «Tạo báo cáo dự án» (gắn Kế hoạch chi phí) — trang riêng, dữ liệu báo cáo dự án sẵn có
        // (DUAN_BAOCAO_TIENDO). Hộp báo cáo theo từng công việc ở Việc của tôi đổi tên «Báo cáo khối lượng». Lời nhắc thứ Sáu mở ?duan=<id>.
        public IActionResult MenuBaoCaoNhanh() => ChanTrangCon("xulycongviec_menubaocaonhanhcontroller") ?? Redirect("/XuLyCongViec/BaoCaoNhanh");
        public IActionResult BaoCaoNhanh() => View("~/Views/NghiepVu/XuLyCongViec/BaoCaoNhanh.cshtml");
    }
}
