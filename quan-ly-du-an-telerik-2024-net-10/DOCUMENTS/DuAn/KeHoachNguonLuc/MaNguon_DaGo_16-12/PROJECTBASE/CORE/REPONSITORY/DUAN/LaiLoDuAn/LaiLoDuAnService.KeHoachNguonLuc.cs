using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    // 16/12/2026 — màn «Kế hoạch thực hiện dự án» (3 tab Nhân sự · Máy móc · Chi phí khác): sp_DUAN_KeHoachNguonLuc,
    // sp_DUAN_KHNL_Duyet, sp_DUAN_KHNL_Nguon; DOCUMENTS/DuAn/KeHoachNguonLuc/kehoach_nguonluc_dot1|dot2_16-12.sql. Máy chủ tính lại tiền, kiểm bản đang sửa (RowVer) và lưu trong một giao dịch.
    public partial interface ILaiLoDuAnService
    {
        /// <param name="lenh">DOC | LICHSU (đọc) · LAP | LUU | HUY (ghi) · TRINH | DUYET | TRALAI (duyệt) · TAISAN | NHANSU (nguồn lực để chọn)</param>
        BaseResponse<object> KeHoachNguonLuc(string lenh, LaiLoDuAnRequest r, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, string? nguoi, bool xemHopDong);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> KeHoachNguonLuc(string lenh, LaiLoDuAnRequest r, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, string? nguoi, bool xemHopDong)
        {
            try
            {
                CanCo(r.DuAnId.HasValue, "Chọn một dự án.");
                var bo = Chay(lenh is "TRINH" or "DUYET" or "TRALAI" ? "sp_DUAN_KHNL_Duyet" : lenh is "TAISAN" or "NHANSU" ? "sp_DUAN_KHNL_Nguon" : "sp_DUAN_KeHoachNguonLuc", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iDanhSach", r.DanhSach), ("@iNguoi", nguoi),
                    ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong), ("@iXemHD", xemHopDong));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? new System.Text.Json.Nodes.JsonArray() : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
