using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 15/12/2026 — CẢNH BÁO DỰ ÁN: TIẾN ĐỘ · CHI PHÍ · DÒNG TIỀN (sp_DUAN_CanhBao, DOCUMENTS/DuAn/duan_canhbao_tiendo_taichinh_15-12.sql).
    /// KIEM_VIEC: dải cảnh báo khi tạo / sửa việc (không chặn lưu) · DS / TINH: hộp «Cảnh báo dự án» theo 3 chức năng SYS_MENU
    /// · AI_DULIEU / AI_LUU: số liệu cho «✨ Diễn giải» + lưu bản diễn giải trong ngày. mucXem ≥ 1 mới kèm số tiền.
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        BaseResponse<object> CanhBaoDuAn(string lenh, LaiLoDuAnRequest r, int mucXem, string? nguoi, string? duLieu = null);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> CanhBaoDuAn(string lenh, LaiLoDuAnRequest r, int mucXem, string? nguoi, string? duLieu = null)
        {
            try
            {
                if (lenh is "KIEM_VIEC" or "AI_DULIEU" or "AI_LUU") CanCo(r.DuAnId.HasValue && r.DuAnId != Guid.Empty, "Chọn một dự án.");
                var bo = Chay("sp_DUAN_CanhBao", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iUserName", nguoi), ("@iDuAnId", r.DuAnId == Guid.Empty ? null : r.DuAnId),
                    ("@iDuLieu", duLieu ?? r.DanhSach), ("@iMucXem", mucXem));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
