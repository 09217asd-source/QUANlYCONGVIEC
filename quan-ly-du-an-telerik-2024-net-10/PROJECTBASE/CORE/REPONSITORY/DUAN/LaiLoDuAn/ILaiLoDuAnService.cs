using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>P&amp;L dự án (lương phân bổ theo giờ công) · nguồn lực · nhắc hóa đơn · Server/License — gọi các SP sp_DUAN_*</summary>
    public partial interface ILaiLoDuAnService
    {
        /// <param name="mucXem">0 giờ công · 1 + doanh thu/chi phí ngoài lương · 2 đầy đủ (do BE suy ra từ quyền)</param>
        /// <param name="taiKhoanId">tài khoản đang đăng nhập (lọc dự án được phân công)</param>
        BaseResponse<object> LaiLoGetList(LaiLoDuAnRequest request, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
        BaseResponse<object> PhanBoTrangThai();
        BaseResponse<object> PhanBoTinh(LaiLoDuAnRequest request, bool xemTien);
        BaseResponse<object> PhanBoChot(LaiLoDuAnRequest request, string nguoiThucHien);
        BaseResponse<object> PhanBoMoKhoa(LaiLoDuAnRequest request);
        BaseResponse<object> NguonLuc(LaiLoDuAnRequest request);
        BaseResponse<object> NhacHoaDon(LaiLoDuAnRequest request);
        BaseResponse<object> XacNhanHoaDon(LaiLoDuAnRequest request, string nguoiSua);
        BaseResponse<object> ChiPhiDinhKyList(LaiLoDuAnRequest request);
        BaseResponse<object> ChiPhiDinhKySave(LaiLoDuAnRequest request, string nguoi);
        BaseResponse<object> ChiPhiDinhKyDelete(LaiLoDuAnRequest request, string nguoi);
        BaseResponse<object> TyGiaSave(LaiLoDuAnRequest request, string nguoi);
        BaseResponse<object> HopDongLichList();
        BaseResponse<object> HopDongLichSave(LaiLoDuAnRequest request, string nguoi);

        // 03/12/2026 — Điều hành tài chính dự án (sp_DUAN_DieuHanhTaiChinh*)
        BaseResponse<object> DieuHanh(LaiLoDuAnRequest request, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
        BaseResponse<object> DieuHanhGuiNhac(LaiLoDuAnRequest request, string nguoi);
        BaseResponse<object> DieuHanhSua(LaiLoDuAnRequest request, string nguoi);
        BaseResponse<object> DieuHanhLichSu(LaiLoDuAnRequest request);
        BaseResponse<object> DoiChieuChiPhi(LaiLoDuAnRequest request, int mucXem, bool chiDuAnDuocPhanCong);
        BaseResponse<object> DieuHanhPhucHoi(LaiLoDuAnRequest request, string nguoi);

        // 03/12/2026 — Tài chính dự án (chi thưởng, phân bổ) · Tài chính cá nhân (sp_DUAN_ChiThuong_*, sp_TaiChinhCaNhan)
        BaseResponse<object> ChiThuongDanhSach(LaiLoDuAnRequest request, Guid? taiKhoanId, bool chiDuAnChuTri);
        BaseResponse<object> ChiThuongChiTiet(LaiLoDuAnRequest request, Guid? taiKhoanId, bool chiDuAnChuTri);
        BaseResponse<object> ChiThuongLuu(LaiLoDuAnRequest request, string nguoi, Guid? taiKhoanId, bool duocChotChi);
        BaseResponse<object> ChiThuongLichSu(LaiLoDuAnRequest request);
        BaseResponse<object> ChiThuongPhanBo(LaiLoDuAnRequest request, string nguoi, Guid? taiKhoanId, bool duocChotChi);
        BaseResponse<object> ChiThuongCongKhai(LaiLoDuAnRequest request, string nguoi, bool quyenThaoTac);
        BaseResponse<object> TaiChinhCaNhan(LaiLoDuAnRequest request, Guid taiKhoanId);
        // 04/12/2026 — «Phòng quản lý»: việc KH / hoàn thành / thu nhập từng người trong phòng (sp_TaiChinh_PhongQuanLy)
        BaseResponse<object> TaiChinhPhong(LaiLoDuAnRequest request, Guid taiKhoanId, bool xemThuNhap);
    }
}
