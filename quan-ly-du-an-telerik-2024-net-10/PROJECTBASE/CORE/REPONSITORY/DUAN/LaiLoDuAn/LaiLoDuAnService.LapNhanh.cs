using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 06/12/2026 — Lập kế hoạch kinh phí nhanh (popup Lập/Sửa kế hoạch, wwwroot/js/sb-kh-lapnhanh.js).
    /// Chỉ đọc (sp_DUAN_KHCP_LapNhanh, DOCUMENTS/TaiChinh/khcp_lapnhanh_06-12.sql): dự án mẫu, dòng kế hoạch để chép, công việc đã chấm công.
    /// Dòng điền sẵn vào popup, người dùng xem lại rồi Lưu bằng đường lưu sẵn có. r.DuAnId = dự án đang lập, r.Id = dự án chép.
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        BaseResponse<object> KhcpLapNhanh(string lenh, LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> KhcpLapNhanh(string lenh, LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                // 06/12/2026 'LUONG' — nhân công hưởng lương nội suy (đơn giá giờ từ bảng lương) → chỉ người được xem lương (mức 2)
                CanCo(lenh != "LUONG" || mucXem >= 2, "Cần quyền xem lương để lập dòng nhân công hưởng lương.");
                var ts = new System.Collections.Generic.List<(string, object?)> { ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iNguonDuAnId", r.Id),
                    ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong) };
                if (lenh == "LUONG") ts.Add(("@iSoThangConLai", r.SoThangConLai));   // luong_duan_ghinhan_noisuy_06-12 / khcp_lapnhanh_luong_06-12.sql
                var bo = Chay("sp_DUAN_KHCP_LapNhanh", CommandType.StoredProcedure, ts.ToArray());
                return Ok(bo.FirstOrDefault() ?? new());
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
