using MODELS;
using MODELS.DUAN.DanhGiaHieuQua;
using System;

namespace REPONSITORY.DUAN.DanhGiaHieuQua
{
    /// <summary>Đánh giá hiệu quả công việc (điểm Hhq) — gọi các SP sp_DG_* (DOCUMENTS/NhanSu/Luong/danhgia_giaidoan2.sql)</summary>
    public interface IDanhGiaHieuQuaService
    {
        /// <param name="taiKhoanId">tài khoản đang đăng nhập</param>
        /// <param name="quanTri">được xem/quyết định mọi người (BE suy ra từ quyền xem lương)</param>
        BaseResponse<object> ChiTiet(DanhGiaHieuQuaRequest request, Guid taiKhoanId, bool quanTri);
        BaseResponse<object> Luu(DanhGiaHieuQuaRequest request, Guid taiKhoanId, string userName, bool quanTri);
        BaseResponse<object> CaNhan(DanhGiaHieuQuaRequest request, Guid taiKhoanId, bool quanTri);
        /// <summary>Tổng hợp nhóm: điểm kỳ của mình + cấp dưới (quản trị: mọi người)</summary>
        BaseResponse<object> Nhom(DanhGiaHieuQuaRequest request, Guid taiKhoanId, bool quanTri);
    }
}
