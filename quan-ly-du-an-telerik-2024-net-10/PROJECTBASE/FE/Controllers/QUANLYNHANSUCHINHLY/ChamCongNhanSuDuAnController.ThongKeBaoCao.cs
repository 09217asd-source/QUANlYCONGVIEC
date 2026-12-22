using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 09/12/2026 (chủ dự án) — «Thống kê báo cáo chấm công»: tab «Tổng quan» + «Nhật ký» (Chấm công nhanh, sb-chamnhanh.js) tách khỏi màn
    // Chấm công sản lượng thành chức năng riêng trong nhóm menu «Chấm công – Sản lượng dự án». Cột trái = danh sách thẻ dự án (sb-duan-toi.js
    // tự áp cho #DuAnIdFilter dưới /ChamCongNhanSuDuAn), chọn dự án rồi mới nạp dữ liệu. Không quyền mới: cùng quyền màn Chấm công sản lượng
    // (GetPhanQuyen); dữ liệu theo dự án vẫn do module xét (fn_CL_CHAMNHANH_Quyen).
    public partial class ChamCongNhanSuDuAnController
    {
        // 10/12/2026 (chủ dự án «Gộp Thống kê báo cáo chấm công vào tab màn gốc»): màn gốc Chấm công sản lượng đã có sẵn đúng 2 tab
        // «Tổng quan» + «Nhật ký» (cùng module, cùng quyền) → đường dẫn cũ chuyển về tab tương ứng; menu riêng ẩn
        // (SQL DOCUMENTS/HeThong/menu_gop_thongkebaocao_chamcong_10-12.sql). View ThongKeBaoCao.cshtml giữ lại để quay lại khi cần.
        public IActionResult ThongKeBaoCao(string? tab = null)
        {
            var log = string.Equals(tab, "nhatky", System.StringComparison.OrdinalIgnoreCase) || string.Equals(tab, "log", System.StringComparison.OrdinalIgnoreCase);
            return Redirect("/ChamCongNhanSuDuAn?cn=" + (log ? "log" : "tq"));
        }
    }
}
