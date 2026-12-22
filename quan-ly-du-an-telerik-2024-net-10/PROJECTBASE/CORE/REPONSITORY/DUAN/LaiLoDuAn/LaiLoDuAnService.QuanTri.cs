using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 13/12/2026 — QUẢN TRỊ CHI PHÍ · QUỸ GIỜ · LỜI/LỖ — Đợt 1 (sp_DUAN_QuanTriChiPhi, DOCUMENTS/DuAn/duan_quantri_chiphi_dot1_13-12.sql)
    /// = «ProjectBudgetEngineService» của đặc tả: sức khoẻ dự án tính sống (DUAN), nhắc lập dự trù 1 lần/ngày/dự án (NHAC),
    /// cờ dự án nội bộ do Kế toán tick (NOIBO_DS / NOIBO_LUU). mucXem: -1 chỉ trạng thái · 0 giờ + % · ≥ 1 kèm tiền.
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        BaseResponse<object> QuanTriChiPhi(string lenh, LaiLoDuAnRequest r, int mucXem, bool suaKT, string? nguoi, bool suaGoi = false);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> QuanTriChiPhi(string lenh, LaiLoDuAnRequest r, int mucXem, bool suaKT, string? nguoi, bool suaGoi = false)
        {
            try
            {
                if (lenh is "DUAN" or "NHAC" or "GIAITRINH_DS" or "GIAITRINH_LUU" or "TIENDO_LUU") CanCo(r.DuAnId.HasValue && r.DuAnId != Guid.Empty, "Chọn một dự án.");
                // Đợt 5: @iSuaGoi (quyền «Dự án · Gói việc khoán giờ») chỉ gửi cho lệnh gói khoán
                var bo = lenh.StartsWith("GOIKHOAN")
                    ? Chay("sp_DUAN_QuanTriChiPhi", CommandType.StoredProcedure,
                        ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iUserName", nguoi), ("@iMucXem", mucXem), ("@iSuaKT", suaKT), ("@iDanhSach", r.DanhSach), ("@iSuaGoi", suaGoi))
                    : Chay("sp_DUAN_QuanTriChiPhi", CommandType.StoredProcedure,
                        ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iUserName", nguoi), ("@iMucXem", mucXem), ("@iSuaKT", suaKT), ("@iDanhSach", r.DanhSach));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
