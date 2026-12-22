using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 11/12/2026 — Khoản treo theo dự án (sp_DUAN_KhoanTreo, DOCUMENTS/TaiChinh/khoantreo_duan_11-12.sql): tạm ứng chờ duyệt / chưa chi / chưa hoàn ứng,
    /// thanh toán tạm ứng chờ duyệt, đề nghị thanh toán chờ duyệt / chưa chi + tình trạng ngân sách (cùng nguồn Kế hoạch chi phí).
    /// Cảnh báo chéo giữa 3 tab Tạm ứng – Thanh toán và Kế hoạch chi phí / Chi phí dự án / Ghi nhận chi phí. Chỉ đọc.
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        BaseResponse<object> KhoanTreo(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, bool theoDuAn);
        void KhoanTreoNhac();
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> KhoanTreo(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, bool theoDuAn)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                var bo = Chay("sp_DUAN_KhoanTreo", CommandType.StoredProcedure,
                    ("@iLenh", theoDuAn ? "DUAN" : "DS"), ("@iDuAnId", r.DuAnId),
                    ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong), ("@iMucXem", mucXem));
                return Ok(bo.ElementAtOrDefault(0) ?? new List<Dictionary<string, object?>>());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>Lịch 30' (ChuaChiScheduler): vượt kế hoạch theo phiếu + nhắc tạm ứng treo hằng ngày — SP tự chống trùng, chỉ gửi từ 8 giờ.</summary>
        public void KhoanTreoNhac() => Chay("sp_DUAN_KhoanTreo", CommandType.StoredProcedure, ("@iLenh", "NHAC"));
    }
}
