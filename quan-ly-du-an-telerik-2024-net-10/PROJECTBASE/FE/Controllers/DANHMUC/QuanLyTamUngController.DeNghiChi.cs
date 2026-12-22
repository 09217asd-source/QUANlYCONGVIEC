using FE.Helpers;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DANHMUC
{
    /// <summary>
    /// 16/12/2026 — «Đề nghị chi»: MỘT màn thay ba màn Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán (chủ dự án «làm cho giống công ty lớn,
    /// bỏ các màn hình dư thừa» · «làm lại chức năng hoàn toàn mới, phân quyền lại, ẩn chức năng cũ, khi cần admin phân lại»).
    /// GET /QuanLyTamUng/DeNghiChi?muc=toi|duyet|het&amp;loai=TU|TT|DN&amp;duAnId=&amp;phieu= — quyền theo chức năng SYS_MENU quanlytamung_denghichicontroller.
    /// Dữ liệu + duyệt: /&lt;Màn&gt;/DuyetPhieuApi sẵn có (sp_TC_DuyetPhieu); lập / sửa: trang Lap của từng loại — cùng form, cùng luồng duyệt.
    /// </summary>
    public partial class QuanLyTamUngController
    {
        [HttpGet]
        public IActionResult DeNghiChi()
        {
            var chan = ChanTheoDong(DeNghiChiLoi.QUYEN);
            if (chan != null) return chan;
            var q = GetPhanQuyen(DeNghiChiLoi.QUYEN);
            bool coDong = q?.IsXem == true;   // CSDL chưa chạy SQL (chưa có dòng chức năng) → theo quyền từng màn cũ
            object Loai(string ma)
            {
                var c = GetPhanQuyen(ma);
                return new { xem = c?.IsXem == true, them = c?.IsThem == true && (!coDong || q!.IsThem), sua = c?.IsCapNhat == true && (!coDong || q!.IsCapNhat), xoa = c?.IsXoa == true && (!coDong || q!.IsXoa) };
            }
            ViewBag.CauHinh = System.Text.Json.JsonSerializer.Serialize(new
            {
                toi = GetUser()?.UserName ?? GetUserName(),
                manCu = CoQuyenPhanCong(DeNghiChiLoi.QUYEN_CU),
                TU = Loai("quanlytamungcontroller"),
                TT = Loai("quanlythanhtoantamungcontroller"),
                DN = Loai("quanlydenghithanhtoancontroller")
            });
            return View("~/Views/DanhMuc/QuanLyTamUng/DeNghiChi.cshtml");
        }
    }
}
