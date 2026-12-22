using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 13/12/2026 — «Cập nhật dự án» tab 04 Chi phí thực tế · 05 Chênh lệch · 06 Phân chia lợi nhuận:
    /// sp_DUAN_ChiPhiSoSanh (DOCUMENTS/DuAn/duan_capnhat_tab_chiphi_13-12.sql). SP trả một cột Json → trả nguyên cây JSON.
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        /// <param name="lenh">DOC · CHIA_LS (đọc) · CHIA_TRINH · CHIA_DUYET · CHIA_TRALAI · CHIA_MOLAI (ghi)</param>
        BaseResponse<object> ChiPhiSoSanh(string lenh, LaiLoDuAnRequest r, bool xemHD, int mucXem, string? nguoi);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> ChiPhiSoSanh(string lenh, LaiLoDuAnRequest r, bool xemHD, int mucXem, string? nguoi)
        {
            try
            {
                CanCo(xemHD, "Chỉ CEO / người toàn quyền Quản lý dự án / Kế toán xem chi phí và phân chia lợi nhuận dự án.");
                CanCo(r.DuAnId.HasValue, "Lưu Thông tin chung của dự án trước.");
                var bo = Chay("sp_DUAN_ChiPhiSoSanh", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iNguoi", nguoi), ("@iXemHD", xemHD), ("@iMucXem", mucXem), ("@iLyDo", r.LyDo));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
