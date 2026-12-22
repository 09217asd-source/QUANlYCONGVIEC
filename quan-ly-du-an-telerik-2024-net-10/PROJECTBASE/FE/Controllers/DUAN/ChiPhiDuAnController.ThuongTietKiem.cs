namespace FE.Controllers.DUAN
{
    /// <summary>
    /// 16/12/2026 — «Thưởng tiết kiệm» trong màn Chi phí dự án (IndexNew, nút 🏅 đầu dự án): xem / trình / duyệt phần tiết kiệm chi
    /// (wwwroot/js/sb-duan-tab-chiphi.js tab 6, API cps-* → sp_DUAN_ChiPhiSoSanh). Popup «Cập nhật dự án» còn 4 tab nên phần này chuyển về đây.
    /// Chỉ ẩn / hiện nút — cùng điều kiện BE QuanLyDuAnController.CanViewProjectContract; BE và SP vẫn kiểm thật.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        private bool XemThuongTietKiem()
        {
            try
            {
                if (FE.Helpers.Common.LaToanQuyen(GetUserName()) || CeoHoacCo("duan_moiduancontroller") || CoQuyenPhanCong("duan_hopdongcontroller")) return true;
                var da = GetPhanQuyen("quanlyduancontroller");
                if (da.IsThem && da.IsCapNhat && da.IsXoa) return true;
                return GetPhanQuyen("dashboardtaichinhcontroller").IsXem
                    || (GetPhanQuyen("quanlychicontroller").IsXem && GetPhanQuyen("quanlythucontroller").IsXem && GetPhanQuyen("payrollcontroller").IsXem);
            }
            catch { return false; }
        }
    }
}
