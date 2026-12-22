using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DUAN;

// 11/12/2026 khuya — chủ dự án «Đồng ý, cho mở thẳng phần lập kế hoạch mới»: menu «Quản lý dự án › Thông tin dự án › Lập kế hoạch dự án»
// (tài liệu «Mô tả smartbee» 2.2 tab 03 Kế hoạch thực hiện: Hạng mục → Công việc → Khối lượng → … → Chi phí, Import Excel, xuất Word
// «Kế hoạch triển khai») mở màn lập kế hoạch mới /ChiPhiDuAn/IndexNew (cùng màn bước 3 «Thêm dự án»). Màn cũ /KeHoach vẫn giữ.
// Menu dựng bằng SYS_MENU.Action → đổi Action 'index' → 'lapmoi' bằng DOCUMENTS/DuAn/menu_lapkehoach_moi_11-12.sql (chạy SAU khi deploy FE).
// Không tạo quyền mới: màn đích tự kiểm quyền của nó (Chi phí dự án / Kế hoạch chi phí).
public partial class KeHoachController
{
    public IActionResult LapMoi(string? duAnId)
        => Redirect("/ChiPhiDuAn/IndexNew" + (string.IsNullOrWhiteSpace(duAnId) ? "" : "?duAnId=" + System.Uri.EscapeDataString(duAnId) + "&lap=1"));
}
