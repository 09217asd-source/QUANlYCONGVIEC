using System.Collections.Generic;
using MODELS;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.TAIKHOAN.Requests;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    // 11/12/2026 — giao diện từng tài khoản (DOCUMENTS/HeThong/taikhoan_giaodien_11-12.sql).
    public partial interface ITAIKHOANService
    {
        BaseResponse<bool> GiaoDienLuu(string userName, TaiKhoanGiaoDienRequest r);
        BaseResponse<List<MODELTaiKhoanGiaoDien>> GiaoDienDs();
        BaseResponse<List<MODELTaiKhoanNguoiQuanLyNho>> NguoiQuanLyDsTatCa();
    }
}
