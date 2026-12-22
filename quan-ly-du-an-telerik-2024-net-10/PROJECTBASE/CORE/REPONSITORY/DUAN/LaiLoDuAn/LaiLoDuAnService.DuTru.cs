using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 06/12/2026 — DỰ TRÙ kế hoạch chi phí theo NGƯỜI LAO ĐỘNG × CÔNG VIỆC (danh mục CongViecController) + đối chiếu chấm công sản lượng.
    /// Một SP sp_DUAN_KHCP_DuTru (DOCUMENTS/TaiChinh/khcp_dutru_nguoi_congviec_06-12.sql), bảng DUAN_KEHOACH_CHIPHI_DUTRU(+_LS).
    /// SP trả một cột Json → trả nguyên cây JSON. Dùng ở popup Lập/Sửa kế hoạch chi phí (sb-kh-dutru.js) và Nhập nhanh sản lượng («So với kế hoạch»).
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        /// <param name="lenh">DS | TINH | LS | SOSANH | TIM (đọc) · LUU | PHUCHOI (ghi)</param>
        BaseResponse<object> KhcpDuTru(string lenh, LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, string? nguoi);
        /// <param name="lenh">DS | DS_LUONG | CT | CT_LUONG (chỉ đọc) — 07/12/2026 nhóm chi sản lượng / lương nội suy / khác</param>
        BaseResponse<object> KhcpNhomChi(string lenh, LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
        /// <summary>11/12/2026 — dữ liệu «Kế hoạch triển khai» (sp_DUAN_KeHoachTrienKhai, chỉ đọc) để BE dựng tệp Word.</summary>
        BaseResponse<System.Text.Json.Nodes.JsonNode> KeHoachTrienKhai(Guid? duAnId, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
        /// <summary>11/12/2026 — khoán ngầm dự án (sp_DUAN_KHOAN): DUAN | LUU | PHUCHOI | CAUHINH | CAUHINH_LUU (chỉ xemKhoan) · CANHBAO (mức, không số tiền).</summary>
        BaseResponse<object> Khoan(string lenh, LaiLoDuAnRequest r, bool xemKhoan, int mucXem, string? nguoi);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> KhcpNhomChi(string lenh, LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                if (lenh.StartsWith("CT")) CanCo(r.DuAnId.HasValue, "Chọn một dự án.");
                var bo = Chay("sp_DUAN_KHCP_NhomChi", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iDanhSach", r.DanhSach), ("@iTaiKhoanId", taiKhoanId),
                    ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong), ("@iMucXem", mucXem));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<System.Text.Json.Nodes.JsonNode> KeHoachTrienKhai(Guid? duAnId, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            var kq = new BaseResponse<System.Text.Json.Nodes.JsonNode>();
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                CanCo(duAnId.HasValue, "Chọn một dự án.");
                var bo = Chay("sp_DUAN_KeHoachTrienKhai", CommandType.StoredProcedure,
                    ("@iDuAnId", duAnId), ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong), ("@iMucXem", mucXem));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                CanCo(!string.IsNullOrWhiteSpace(json), "Không đọc được kế hoạch của dự án.");
                kq.Data = System.Text.Json.Nodes.JsonNode.Parse(json)!;
            }
            catch (Exception ex) { kq.Error = true; kq.Message = ex.Message; }
            return kq;
        }

        public BaseResponse<object> Khoan(string lenh, LaiLoDuAnRequest r, bool xemKhoan, int mucXem, string? nguoi)
        {
            try
            {
                if (lenh != "CANHBAO") CanCo(xemKhoan, "Chỉ CEO / Kế toán xem và sửa khoán dự án.");
                if (lenh != "CAUHINH" && lenh != "CAUHINH_LUU") CanCo(r.DuAnId.HasValue, "Chọn một dự án.");
                var bo = Chay("sp_DUAN_KHOAN", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iXemKhoan", xemKhoan), ("@iMucXem", mucXem), ("@iUserName", nguoi), ("@iDanhSach", r.DanhSach));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KhcpDuTru(string lenh, LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, string? nguoi)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                if (lenh != "TIM") CanCo(r.DuAnId.HasValue, "Chọn một dự án.");
                var bo = Chay("sp_DUAN_KHCP_DuTru", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong),
                    ("@iMucXem", mucXem), ("@iUserName", nguoi), ("@iDanhSach", r.DanhSach));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
