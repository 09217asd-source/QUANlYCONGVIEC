using BE.Helper;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using MODELS.DUAN.KeHoachChiPhi.Requests;
using System.Data;

namespace BE.Controllers.DUAN
{
    // 12/12/2026 — LUỒNG DUYỆT KẾ HOẠCH CHI PHÍ NHANH, CÓ THÔNG BÁO (chủ dự án «Làm theo đề xuất»; SQL DOCUMENTS/TaiChinh/khcp_duyet_thongbao_12-12.sql).
    //  · MÁY CHỦ quyết trạng thái khi Lưu (bỏ TrangThai máy khách gửi): người duyệt được dự án → Đã duyệt (2) một bước; người khác → Chờ duyệt (1) + báo người duyệt.
    //  · Người duyệt = quyền DUYỆT màn Kế hoạch chi phí do admin cấp (mặc định Tài chính – Kế toán, CEO) trong phạm vi dự án — dbo.fn_DUAN_KHCP_NguoiDuyet.
    //    Người chủ trì không tự duyệt kế hoạch theo lệ chủ trì (ChuTriQuyen chặn DUYỆT màn Kế hoạch chi phí).
    //  · 16/12/2026 — chủ dự án «Khoá»: kế hoạch ĐÃ DUYỆT không sửa trực tiếp, bắt buộc đi qua «Điều chỉnh kế hoạch»:
    //      – lập ở tab «Kế hoạch thực hiện» (Cập nhật dự án), hoặc tab đó đang mở bản điều chỉnh → chặn ở đây, chỉ điều chỉnh ở tab đó (bản đã duyệt giữ hiệu lực);
    //      – có dòng lập ở màn này (tab kia không sửa được các dòng đó) → điều chỉnh tại đây, bắt buộc ghi lý do; dòng của tab kia giữ nguyên.
    //  · (cũ 12/12) Sửa kế hoạch ĐÃ DUYỆT: không chặn — bản cũ vào lịch sử, phiên bản + 1 (DeNghiDieuChinh sẵn có), rồi duyệt lại theo quy tắc trên.
    //  · Gửi duyệt / Duyệt / Trả lại → chuông (sp_DUAN_KHCP_Duyet_ThongBao). Lỗi thông báo không làm hỏng thao tác lưu.
    public partial class KeHoachChiPhiController
    {
        /// <summary>Người gọi duyệt được kế hoạch dự án này không (admin luôn được). SQL chưa cài → theo quyền Duyệt màn như cũ.</summary>
        private bool CoQuyenDuyetKeHoach(Guid duAnId)
        {
            var nguoi = HttpContext.User?.Identity?.Name ?? "";
            if (global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(HttpContext)) return true;   // 12/12/2026: + «Toàn quyền như admin»
            try
            {
                using var cn = ChiPhiPhanCap.MoKetNoi(HttpContext);
                using var cmd = new SqlCommand("SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@da) WHERE UserName = @u) THEN 1 ELSE 0 END", cn) { CommandTimeout = 30 };
                cmd.Parameters.Add("@da", SqlDbType.UniqueIdentifier).Value = duAnId;
                cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                return Convert.ToInt32(cmd.ExecuteScalar() ?? 0) == 1;
            }
            catch (SqlException ex) when (ex.Number == 208 || ex.Number == 4121) { return AttributePermission.CoQuyen(HttpContext, "kehoachchiphi", ActionType.DUYET); }
        }

        /// <summary>(DuAnId, TrangThai, NguoiSua) hiện tại của kế hoạch; null khi không thấy.</summary>
        private (Guid DuAnId, int TrangThai, string? NguoiSua)? DocKeHoach(Guid id)
        {
            using var cn = ChiPhiPhanCap.MoKetNoi(HttpContext);
            using var cmd = new SqlCommand("SELECT DuAnId, TrangThai, NguoiSua FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @id AND ISNULL(IsDeleted, 0) = 0", cn) { CommandTimeout = 30 };
            cmd.Parameters.Add("@id", SqlDbType.UniqueIdentifier).Value = id;
            using var rd = cmd.ExecuteReader();
            if (!rd.Read()) return null;
            return (rd.GetGuid(0), rd.IsDBNull(1) ? 0 : Convert.ToInt32(rd.GetValue(1)), rd.IsDBNull(2) ? null : rd.GetString(2));
        }

        /// <summary>16/12/2026: kế hoạch ĐÃ DUYỆT có bị khoá ở màn Chi phí dự án không (LyDoKhoa = null: điều chỉnh tại đây được, kèm lý do) + số dòng thuộc tab «Kế hoạch thực hiện».</summary>
        private (string? LyDoKhoa, int SoDongTab04) DocKhoaDaDuyet(Guid keHoachId, Guid duAnId)
        {
            using var cn = ChiPhiPhanCap.MoKetNoi(HttpContext);
            int tab04, khac;
            using (var cmd = new SqlCommand(@"SELECT ISNULL(SUM(CASE WHEN GhiChu LIKE N'[[]KHTT]%' OR GhiChu LIKE N'[[]KHNL]%' THEN 1 ELSE 0 END), 0), COUNT(*)
                FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId = @id AND ISNULL(IsDeleted, 0) = 0", cn) { CommandTimeout = 30 })
            {
                cmd.Parameters.Add("@id", SqlDbType.UniqueIdentifier).Value = keHoachId;
                using var rd = cmd.ExecuteReader();
                rd.Read();
                tab04 = Convert.ToInt32(rd.GetValue(0)); khac = Convert.ToInt32(rd.GetValue(1)) - tab04;
            }
            string? dangMo = null;
            try
            {
                using var cmd = new SqlCommand("SELECT dbo.fn_DUAN_KHTH_DieuChinh(@da)", cn) { CommandTimeout = 30 };
                cmd.Parameters.Add("@da", SqlDbType.UniqueIdentifier).Value = duAnId;
                dangMo = cmd.ExecuteScalar() as string;
            }
            catch (SqlException ex) when (ex.Number == 208 || ex.Number == 4121) { }   // SQL 4 tab chưa cài: chưa có bản điều chỉnh nào
            if (dangMo != null) return ("Dự án đang có bản điều chỉnh kế hoạch ở tab «Kế hoạch thực hiện» — sửa tiếp ở đó.", tab04);
            if (tab04 > 0 && khac == 0) return ("Kế hoạch đã duyệt, lập ở tab «Kế hoạch thực hiện» của dự án — bấm «Lập kế hoạch điều chỉnh» ở tab đó để thay đổi.", tab04);
            return (null, tab04);
        }

        private void ThongBaoDuyet(Guid keHoachId, string loai, string? nguoiNhan = null)
        {
            try
            {
                using var cn = ChiPhiPhanCap.MoKetNoi(HttpContext);
                using var cmd = new SqlCommand("dbo.sp_DUAN_KHCP_Duyet_ThongBao", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                cmd.Parameters.Add("@iKeHoachId", SqlDbType.UniqueIdentifier).Value = keHoachId;
                cmd.Parameters.Add("@iLoai", SqlDbType.VarChar, 10).Value = loai;
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = (object?)HttpContext.User?.Identity?.Name ?? DBNull.Value;
                cmd.Parameters.Add("@iNguoiNhan", SqlDbType.NVarChar, 100).Value = (object?)nguoiNhan ?? DBNull.Value;
                cmd.ExecuteNonQuery();
            }
            catch (Exception ex) { LogError($"{HttpContext.User?.Identity?.Name} / Lỗi thông báo duyệt kế hoạch chi phí", ex); }
        }

        /// <summary>Trước khi lưu: máy chủ quyết trạng thái; kế hoạch đã duyệt → lưu bản cũ vào lịch sử + tăng phiên bản.</summary>
        private void ChuanBiLuu(PostKeHoachChiPhiRequest request, bool laSua)
        {
            if (laSua && request.Id.HasValue && request.Id.Value != Guid.Empty)
            {
                var cu = DocKeHoach(request.Id.Value) ?? throw new Exception("Không tìm thấy kế hoạch chi phí.");
                request.DuAnId = cu.DuAnId;   // không cho đổi dự án qua lệnh sửa
                if (cu.TrangThai == 2)
                {
                    var khoa = DocKhoaDaDuyet(request.Id.Value, cu.DuAnId);
                    if (khoa.LyDoKhoa != null) throw new Exception(khoa.LyDoKhoa);
                    var lyDo = (request.LyDoDieuChinh ?? "").Trim();
                    if (lyDo.Length == 0) throw new Exception("Kế hoạch đã duyệt — ghi lý do điều chỉnh trước khi lưu.");
                    var dc = _service.DeNghiDieuChinh(new DeNghiDieuChinhRequest { Id = request.Id.Value, LyDoDieuChinh = lyDo.Length > 500 ? lyDo[..500] : lyDo });
                    if (dc.Error) throw new Exception(dc.Message);
                    if (dc.Data != null) request.PhienBan = dc.Data.PhienBan;
                }
                else if (DocKhoaDaDuyet(request.Id.Value, cu.DuAnId).LyDoKhoa != null) throw new Exception("Kế hoạch lập ở tab «Kế hoạch thực hiện» của dự án — sửa ở tab đó.");   // 16/12 KHTH: một nơi nhập, không duyệt vòng qua đây
            }
            request.TrangThai = CoQuyenDuyetKeHoach(request.DuAnId) ? 2 : 1;
        }
    }
}
