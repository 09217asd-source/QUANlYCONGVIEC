using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 11/12/2026 khuya — TỔNG QUAN TÀI CHÍNH («Mô tả smartbee» 4.1): cấu hình kế hoạch năm / tỷ suất LN kỳ vọng / quy chế chia lợi nhuận
    /// + phương án phân phối theo kỳ (Lập → Trình → Duyệt → Chốt quyết toán). Một SP sp_TC_TongQuan (DOCUMENTS/TaiChinh/tc_tongquan_phanphoi_11-12.sql), trả một cột Json.
    /// Số thu / chi KHÔNG tính ở đây — màn dùng chung nguồn tab Điều hành (sp_DUAN_DieuHanhTaiChinh).
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        /// <param name="lenh">DOC | LS (đọc) · LUU_CH | PHUCHOI_CH | LAP | TRINH (CEO / Kế toán) · DUYET | TRALAI | CHOT | MOKHOA (CEO — SP kiểm)</param>
        BaseResponse<object> TaiChinhTongQuan(string lenh, LaiLoDuAnRequest r, int mucXem, bool sua, string? nguoi);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> TaiChinhTongQuan(string lenh, LaiLoDuAnRequest r, int mucXem, bool sua, string? nguoi)
        {
            try
            {
                CanCo(mucXem >= 2, "Cần quyền xem lợi nhuận (Bảng lương) để xem Tổng quan tài chính.");
                var bo = Chay("sp_TC_TongQuan", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iUserName", nguoi), ("@iNam", r.Nam), ("@iKy", r.Ky), ("@iSo", r.Thang),
                    ("@iMucXem", mucXem), ("@iSua", sua), ("@iJson", r.DanhSach));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
