using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 07/12/2026 — lối vào từ menu «Chấm công – Sản lượng dự án» (chủ dự án: «bổ sung toàn bộ chức năng liên quan đến chấm công quản lý lao động
    // vào nhóm chấm công – sản lượng»). Menu dựng link bằng Url.Action(Action, Controller) nên không gắn được ?tham số → action chỉ chuyển hướng
    // sang màn gốc kèm link sâu có sẵn. Không quyền mới: quyền thật vẫn xét ở màn đích + module (SYS_MENU dòng riêng chép PHANQUYEN màn gốc).
    public partial class ChamCongNhanSuDuAnController
    {
        // «Nhập nhanh sản lượng» — sb-sanluong-nhanh.js (?slnhanh=1) nạp ở màn Chấm công sản lượng
        public IActionResult MenuSanLuongNhanh() => Redirect("/ChamCongNhanSuDuAn/Index?slnhanh=1");

        // «Sổ chấm công dự án (BM12)» — sb-bm12.js nạp ở _Layout (?bm12=1)
        public IActionResult MenuSoChamCong() => Redirect("/ChamCongNhanSuDuAn/Index?bm12=1");
    }
}
