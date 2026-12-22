using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 12/12/2026 — KẾ HOẠCH CHI PHÍ TOÀN CÔNG TY NĂM («Mô tả smartbee» 4.2): nhân sự NS01 / NS02 + chi phí vận hành, Lưu nháp → Trình → Duyệt (CEO),
    /// lịch sử + phục hồi. Một SP sp_TC_KeHoachNam (DOCUMENTS/TaiChinh/tc_kehoach_nam_11-12.sql), trả một cột Json. Số theo tháng do màn tính.
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        /// <param name="lenh">DOC | LAY | LS (đọc) · LUU | PHUCHOI | TRINH (CEO / Kế toán) · DUYET | TRALAI | MOKHOA (CEO — SP kiểm)</param>
        BaseResponse<object> TaiChinhKeHoachNam(string lenh, LaiLoDuAnRequest r, int mucXem, bool sua, string? nguoi);
        /// <summary>12/12/2026 — Kế hoạch phòng ban năm (sp_TC_KeHoachPhong, tc_kehoach_phong_12-12.sql); r.Id = PhongBanId.</summary>
        BaseResponse<object> TaiChinhKeHoachPhong(string lenh, LaiLoDuAnRequest r, int mucXem, bool sua, string? nguoi);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> TaiChinhKeHoachNam(string lenh, LaiLoDuAnRequest r, int mucXem, bool sua, string? nguoi)
        {
            try
            {
                CanCo(mucXem >= 2, "Cần quyền xem lương (Bảng lương) để xem kế hoạch chi phí nhân sự.");
                var bo = Chay("sp_TC_KeHoachNam", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iUserName", nguoi), ("@iNam", r.Nam), ("@iMucXem", mucXem), ("@iSua", sua), ("@iJson", r.DanhSach));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TaiChinhKeHoachPhong(string lenh, LaiLoDuAnRequest r, int mucXem, bool sua, string? nguoi)
        {
            try
            {
                CanCo(mucXem >= 2, "Cần quyền xem lương (Bảng lương) để xem kế hoạch phòng ban.");
                var bo = Chay("sp_TC_KeHoachPhong", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iUserName", nguoi), ("@iNam", r.Nam), ("@iPhongBanId", r.Id), ("@iMucXem", mucXem), ("@iSua", sua), ("@iJson", r.DanhSach));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
