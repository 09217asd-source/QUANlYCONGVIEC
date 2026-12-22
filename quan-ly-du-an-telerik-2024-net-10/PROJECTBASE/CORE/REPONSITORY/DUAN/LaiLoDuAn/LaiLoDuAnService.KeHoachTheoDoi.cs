using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 05/12/2026 — Quy trình chi phí (Mo ta quy trinh chi phi.docx, mục II): theo dõi kế hoạch dự trù ↔ chi phí thực tế thời gian thực.
    /// Một SP sp_DUAN_KHCP_TheoDoi (DOCUMENTS/TaiChinh/quytrinh_chiphi_05-12.sql) đọc nguồn chung fn_DUAN_ChiPhiThucTe + lương phân bổ.
    /// Dùng ở: Kế hoạch chi phí (Index — tab «Theo dõi thời gian thực»), Chi phí dự án/IndexNew, Ghi nhận chi phí thực tế (sb-khcp.js).
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        BaseResponse<object> KhcpDanhSach(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
        BaseResponse<object> KhcpNguon(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
        BaseResponse<object> KhcpCongViec(LaiLoDuAnRequest r, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
        BaseResponse<object> KhcpGoiY(LaiLoDuAnRequest r);
        BaseResponse<object> KhcpLienKet(LaiLoDuAnRequest r, string nguoi);
        BaseResponse<object> KhcpCanhBao(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
        /// <summary>Gọi từ ChuaChiScheduler (30'/lần) — SP tự chống gửi trùng trong ngày</summary>
        object KhcpCanhBaoGuiNhac();
        object KhcpNhacLapKeHoach();   // 12/12: dự án phát sinh chi phí chưa có kế hoạch → nhắc chủ trì + QL chấm công lập kế hoạch
    }

    public partial class LaiLoDuAnService
    {
        private List<List<Dictionary<string, object?>>> Khcp(string lenh, LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiPhanCong, string? nguoi = null)
            => Chay("sp_DUAN_KHCP_TheoDoi", CommandType.StoredProcedure,
                ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iTuNgay", r.TuNgay?.Date), ("@iDenNgay", r.DenNgay?.Date),
                ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiPhanCong), ("@iMucXem", mucXem),
                ("@iUserName", nguoi), ("@iDanhSach", r.DanhSach));

        public BaseResponse<object> KhcpDanhSach(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                var bo = Khcp("DS", r, mucXem, taiKhoanId, chiDuAnDuocPhanCong);
                return Ok(new { DuAn = bo.ElementAtOrDefault(0) ?? new(), Tong = bo.ElementAtOrDefault(1)?.FirstOrDefault(), TinhTrang = bo.ElementAtOrDefault(2) ?? new() });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KhcpNguon(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                CanCo(r.DuAnId.HasValue, "Chọn một dự án.");
                var bo = Khcp("NGUON", r, mucXem, taiKhoanId, chiDuAnDuocPhanCong);
                return Ok(new { Nguon = bo.ElementAtOrDefault(0) ?? new(), Thang = bo.ElementAtOrDefault(1) ?? new(), Khoan = bo.ElementAtOrDefault(2) ?? new() });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KhcpCongViec(LaiLoDuAnRequest r, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(r.DuAnId.HasValue, "Chọn một dự án.");
                var bo = Khcp("CV", r, 1, taiKhoanId, chiDuAnDuocPhanCong);
                return Ok(new { Dong = bo.ElementAtOrDefault(0) ?? new(), NgoaiKeHoach = bo.ElementAtOrDefault(1) ?? new(), DanhMuc = bo.ElementAtOrDefault(2) ?? new() });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KhcpGoiY(LaiLoDuAnRequest r)
        {
            try
            {
                CanCo(r.DuAnId.HasValue, "Chọn một dự án.");
                return Ok(Khcp("GOIY", r, 1, null, false).FirstOrDefault() ?? new());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KhcpLienKet(LaiLoDuAnRequest r, string nguoi)
        {
            try
            {
                CanCo(!string.IsNullOrWhiteSpace(r.DanhSach), "Chưa có liên kết nào để lưu.");
                return Ok(Khcp("LIENKET", r, 1, null, false, nguoi).FirstOrDefault()?.FirstOrDefault() ?? new());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KhcpCanhBao(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                return Ok(Khcp("CANHBAO", r, mucXem, taiKhoanId, chiDuAnDuocPhanCong).FirstOrDefault() ?? new());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public object KhcpCanhBaoGuiNhac()
            => Chay("sp_DUAN_KHCP_CanhBao_GuiNhac", CommandType.StoredProcedure).FirstOrDefault()?.FirstOrDefault() ?? new Dictionary<string, object?>();

        public object KhcpNhacLapKeHoach()
            => Chay("sp_DUAN_KHCP_NhacLapKeHoach", CommandType.StoredProcedure).FirstOrDefault()?.FirstOrDefault() ?? new Dictionary<string, object?>();
    }
}
