using System;
using System.Collections.Generic;
using MODELS;
using MODELS.HETHONG.TAIKHOAN.Dtos;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    // Quản trị tài khoản trong TaiKhoan/Index (08/12/2026): reset mật khẩu, xem mật khẩu tạm,
    // khoá/mở khoá, khoá theo nhân sự nghỉ, đồng bộ TK←NS, rà soát trùng/thiếu/lệch.
    public partial interface ITAIKHOANService
    {
        BaseResponse<MODELResetMatKhau> ResetMatKhauAdmin(Guid taiKhoanId);
        BaseResponse<MODELMatKhauTam> XemMatKhauTam(Guid taiKhoanId);
        BaseResponse<MODELKhoaMo> KhoaMo(Guid taiKhoanId, string hanhDong, string lyDo);
        BaseResponse<List<MODELKhoaNghi>> KhoaTheoNghi(bool chayThat);
        BaseResponse<bool> DongBoTuNS(Guid taiKhoanId);
        BaseResponse<List<MODELRaSoatTrung>> RaSoatTrung();
        BaseResponse<List<MODELNSGoiY>> GanLaiNSGoiY(Guid taiKhoanId);
        BaseResponse<bool> GanLaiNS(Guid taiKhoanId, Guid nhanSuId);
    }
}
