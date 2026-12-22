using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 12/12/2026 — ĐỊNH MỨC CHI PHÍ DỰ ÁN 2 TẦNG + DỰ TRÙ TRIỂN KHAI (sp_DUAN_DINHMUC, DOCUMENTS/DuAn/duan_dinhmuc_chiphi_2tang_12-12.sql).
    /// Tầng 1 bộ chuẩn (MAU / MAU_LUU), tầng 2 theo hợp đồng (HD / HD_LUU), gắn loại hạng mục (HM_LOAI), phân bổ nhóm công việc (PHANBO_LUU).
    /// Một nguồn dùng chung cho popup Cập nhật dự án và Kế hoạch chi phí (sb-duan-dinhmuc.js).
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        BaseResponse<object> DinhMuc(string lenh, LaiLoDuAnRequest r, bool suaDinhMuc, int mucXem, string? nguoi);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> DinhMuc(string lenh, LaiLoDuAnRequest r, bool suaDinhMuc, int mucXem, string? nguoi)
        {
            try
            {
                if (!lenh.StartsWith("MAU") && lenh != "CV_LOAI_LUU") CanCo(r.DuAnId.HasValue, "Chọn một dự án.");
                else CanCo(suaDinhMuc || mucXem >= 1, "Cần quyền xem «Kế toán · Định mức chi phí dự án» hoặc chi phí dự án.");
                var bo = Chay("sp_DUAN_DINHMUC", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iUserName", nguoi), ("@iSuaDinhMuc", suaDinhMuc), ("@iMucXem", mucXem), ("@iDanhSach", r.DanhSach));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
