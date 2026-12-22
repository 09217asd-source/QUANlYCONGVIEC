using System;
using MODELS;
using MODELS.HETHONG;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    // 12/12/2026 — đăng nhập Google (DOCUMENTS/HeThong/dangnhap_google_chanphien_12-12.sql): BE đã xác minh Google + tìm đúng tài khoản liên kết.
    public partial interface ITAIKHOANService
    {
        BaseResponse<MODELTaiKhoan> DangNhapTheoTaiKhoan(Guid taiKhoanId);
    }
}
