using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 06/12/2026 — Tạm ứng công tác trong kế hoạch chi phí (sp_DUAN_KHCP_TamUng, DOCUMENTS/TaiChinh/khcp_tamung_06-12.sql).
    /// THONGKE: phiếu tạm ứng của dự án (tạm ứng / chi thêm / thu hồi / chi phí thuần) + tổng + Id dòng kế hoạch «Tạm ứng công tác».
    /// TUTHEM : thêm dòng 0đ «Tạm ứng công tác (chi − thu hồi)» vào kế hoạch mới nhất của dự án có tạm ứng đã chi (lịch 30' ChuaChiScheduler).
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        BaseResponse<object> KhcpTamUng(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
        void KhcpTamUngTuThem();
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> KhcpTamUng(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                var bo = Chay("sp_DUAN_KHCP_TamUng", CommandType.StoredProcedure,
                    ("@iLenh", "THONGKE"), ("@iDuAnId", r.DuAnId),
                    ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong));
                return Ok(new
                {
                    Phieu = bo.ElementAtOrDefault(0) ?? new List<Dictionary<string, object?>>(),
                    Tong = bo.ElementAtOrDefault(1)?.FirstOrDefault() ?? new Dictionary<string, object?>()
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public void KhcpTamUngTuThem()
            => Chay("sp_DUAN_KHCP_TamUng", CommandType.StoredProcedure, ("@iLenh", "TUTHEM"), ("@iNguoi", "tu-dong:tamung"));
    }
}
