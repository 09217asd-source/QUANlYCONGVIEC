using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 06/12/2026 — Kế hoạch THU dự án ↔ thực thu ↔ hồ sơ thanh toán, đưa vào kế hoạch chi phí (chủ dự án: «quản lý thu dự án và đưa vào kế hoạch»).
    /// Một SP sp_DUAN_KHCP_Thu (DOCUMENTS/TaiChinh/khcp_thu_06-12.sql) đọc/ghi dữ liệu thu sẵn có: đợt thanh toán HĐ, phiếu thu,
    /// thu trước/cấn trừ (KT_HOPDONG_THUTRUOC), Theo dõi thu & hồ sơ lưu (TC_THU_THEODOI). Không bảng mới.
    /// Dùng ở: /ChiPhiDuAn/IndexNew (sb-cp-thu.js) và popup Lập/Sửa kế hoạch chi phí (sb-kh-thu.js).
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        /// <param name="lenh">DS | DUAN | LS (đọc) · LUU | XOA | HOSO | GANPHIEU | PHUCHOI (ghi)</param>
        BaseResponse<object> KhcpThu(string lenh, LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, string? nguoi);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> KhcpThu(string lenh, LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, string? nguoi)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí / doanh thu dự án.");
                var ghi = lenh is "LUU" or "XOA" or "HOSO" or "GANPHIEU" or "PHUCHOI";
                if (ghi) CanCo(!string.IsNullOrWhiteSpace(r.DanhSach), "Chưa có dữ liệu để lưu.");
                if (lenh is "DUAN" or "LS") CanCo(r.DuAnId.HasValue, "Chọn một dự án.");
                var bo = Chay("sp_DUAN_KHCP_Thu", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong),
                    ("@iMucXem", mucXem), ("@iUserName", nguoi), ("@iDanhSach", r.DanhSach), ("@iLyDo", r.LyDo));
                if (lenh == "DUAN")
                    return Ok(new
                    {
                        Tong = bo.ElementAtOrDefault(0)?.FirstOrDefault(),
                        Dot = bo.ElementAtOrDefault(1) ?? new(),
                        ThucThu = bo.ElementAtOrDefault(2) ?? new(),
                        Thang = bo.ElementAtOrDefault(3) ?? new(),
                        HopDong = bo.ElementAtOrDefault(4) ?? new(),
                        PhuLuc = bo.ElementAtOrDefault(5) ?? new(),
                        PhieuChuaGan = bo.ElementAtOrDefault(6) ?? new()
                    });
                if (ghi) return Ok(bo.LastOrDefault()?.FirstOrDefault() ?? new());
                return Ok(bo.FirstOrDefault() ?? new());
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
