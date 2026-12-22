using MODELS.HETHONG.TAIKHOAN.Dtos;

namespace FE.Controllers
{
    // 13/12/2026 — hướng B (chủ dự án): quyền ĐỌC / GHI số lương của các chức năng dời từ PayrollController sang LuongController.
    // Đợt 1: xét theo chức năng cũ «payrollcontroller» (Lương hàng tháng) như trước, không ai đổi quyền.
    // Đợt 2: chức năng mới «luong_dulieucontroller» (Lương · Dữ liệu lương) HỢP với mã cũ trong thời gian chuyển tiếp.
    public partial class LuongController
    {
        public const string MA_QUYEN_DULIEU_LUONG = "luong_dulieucontroller";
        public const string MA_QUYEN_DULIEU_LUONG_CU = "payrollcontroller";

        protected MODELPhanQuyen QuyenDuLieuLuong()
        {
            var moi = GetPhanQuyen(MA_QUYEN_DULIEU_LUONG);
            var cu = GetPhanQuyen(MA_QUYEN_DULIEU_LUONG_CU);
            if (moi == null) return cu;
            if (cu == null) return moi;
            moi.IsXem |= cu.IsXem; moi.IsThem |= cu.IsThem; moi.IsCapNhat |= cu.IsCapNhat;
            moi.IsXoa |= cu.IsXoa; moi.IsDuyet |= cu.IsDuyet; moi.IsThongKe |= cu.IsThongKe;
            return moi;
        }
    }
}
