using System;
using System.Collections.Generic;
using System.Linq;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;

namespace REPONSITORY.QUANLYNHANSU.THONGTINNHANSU
{
    // 12/12/2026 — ĐA ĐƠN VỊ CÁCH B (một người một hồ sơ, gắn được nhiều đơn vị): SỐ CCCD DUY NHẤT TRONG TOÀN CSDL
    //  - Hồ sơ chịu RLS đơn vị → truy vấn EF chỉ thấy hồ sơ đơn vị mình → kiểm trùng cũ bỏ sót hồ sơ của đơn vị khác.
    //  - Dò trên kết nối riêng KHÔNG đặt SESSION_CONTEXT (RLS cho qua) — cùng cách DemTaiKhoanHoatDongToanCsdl (TAIKHOANService.BanQuyen.cs).
    //  - Hồ sơ người gọi KHÔNG được thấy: chỉ nói tên đơn vị, không lộ họ tên / mã của đơn vị khác.
    //  - CSDL chặn cứng bằng chỉ mục UX_THONGTINNHANSU_CCCD_Khoa (DOCUMENTS/HeThong/dadonvi_B1_cccd_duynhat_12-12.sql) — đây chỉ là báo lỗi dễ hiểu.
    //  - Số giả (một chữ số lặp lại / bắt đầu 0000) không tính trùng — giống cột CCCD_Khoa.
    public partial class ThongTinNhanSuService
    {
        private const string SQL_CCCD_CHUAN = "REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(n.CCCD)), N' ', N''), N'.', N''), N'-', N'')";

        private static bool LaCccdGia(string cccd)
        {
            if (string.IsNullOrEmpty(cccd)) return true;
            if (cccd.StartsWith("0000")) return true;
            return cccd.All(ch => ch == cccd[0]);
        }

        private SqlConnection? KetNoiKhongLoc()
        {
            string? cs = null;
            try { if (_unitOfWork is IUnitOfWork<QUANLYDUAN_2024Context> u) cs = u.Context.Database.GetConnectionString(); } catch { cs = null; }
            if (string.IsNullOrWhiteSpace(cs)) return null;
            // Không dùng bể kết nối → chắc chắn chưa có SESSION_CONTEXT('UserId') của người dùng trước
            var cn = new SqlConnection(new SqlConnectionStringBuilder(cs) { Pooling = false }.ConnectionString);
            cn.Open();
            return cn;
        }

        /// <summary>Ném lỗi nếu CCCD (đã chuẩn hoá) đã có ở một hồ sơ khác chưa xoá, ở BẤT KỲ đơn vị nào.</summary>
        private void KiemTrungCccdToanCsdl(string? cccdChuan, Guid? boQuaId, string goiY)
        {
            cccdChuan = NhanSuChuanHoa.CCCD(cccdChuan);
            if (LaCccdGia(cccdChuan)) return;
            Guid? idTrung = null; string? ma = null, ten = null, donVi = null;
            try
            {
                using var cn = KetNoiKhongLoc();
                if (cn != null)
                {
                    using var cmd = cn.CreateCommand();
                    cmd.CommandText = $@"SELECT TOP (1) n.Id, n.MaNhanSu, n.HoTen, d.TenGoi
                        FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_DONVI d ON d.Id = n.DonViId
                        WHERE n.IsDeleted = 0 AND {SQL_CCCD_CHUAN} = @k AND (@b IS NULL OR n.Id <> @b)
                          AND SESSION_CONTEXT(N'UserId') IS NULL";
                    cmd.Parameters.AddWithValue("@k", cccdChuan);
                    cmd.Parameters.AddWithValue("@b", (object?)boQuaId ?? DBNull.Value);
                    using var r = cmd.ExecuteReader();
                    if (r.Read())
                    {
                        idTrung = r.GetGuid(0);
                        ma = r.IsDBNull(1) ? "" : r.GetString(1);
                        ten = r.IsDBNull(2) ? "" : r.GetString(2);
                        donVi = r.IsDBNull(3) ? "" : r.GetString(3).Trim();
                    }
                }
            }
            catch { idTrung = null; /* lỗi kết nối riêng → dò như cũ bên dưới; CSDL vẫn chặn bằng chỉ mục */ }

            if (idTrung == null)
            {
                var thay = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                    .GetAll(x => !x.IsDeleted && x.CCCD != null && (boQuaId == null || x.Id != boQuaId)
                              && x.CCCD.Replace(" ", "").Replace(".", "").Replace("-", "") == cccdChuan)
                    .Select(x => new { x.MaNhanSu, x.HoTen }).FirstOrDefault();
                if (thay != null)
                    throw new Exception($"Số CCCD {cccdChuan} đã có ở hồ sơ {thay.MaNhanSu} – {thay.HoTen}. {goiY}");
                return;
            }

            // Người gọi có thấy hồ sơ đó không (RLS qua EF)?
            var duocThay = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().GetAll(x => x.Id == idTrung.Value).Any();
            if (duocThay)
                throw new Exception($"Số CCCD {cccdChuan} đã có ở hồ sơ {ma} – {ten}. {goiY}");
            throw new Exception($"Số CCCD {cccdChuan} đã có hồ sơ nhân sự ở đơn vị «{(string.IsNullOrEmpty(donVi) ? "khác" : donVi)}». "
                + "Mỗi người chỉ có một hồ sơ dùng chung các đơn vị — đề nghị quản trị gắn người này vào đơn vị của bạn thay vì thêm hồ sơ mới.");
        }

        /// <summary>Mọi CCCD (đã chuẩn hoá, chữ thường) của hồ sơ chưa xoá trong toàn CSDL — cho nhập file. Lỗi → tập rỗng.</summary>
        private HashSet<string> TapCccdToanCsdl()
        {
            var tap = new HashSet<string>();
            try
            {
                using var cn = KetNoiKhongLoc();
                if (cn == null) return tap;
                using var cmd = cn.CreateCommand();
                cmd.CommandText = $"SELECT DISTINCT LOWER({SQL_CCCD_CHUAN}) FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND ISNULL(n.CCCD, N'') <> N'' AND SESSION_CONTEXT(N'UserId') IS NULL";
                using var r = cmd.ExecuteReader();
                while (r.Read()) if (!r.IsDBNull(0)) { var c = r.GetString(0); if (!LaCccdGia(c)) tap.Add(c); }
            }
            catch { }
            return tap;
        }

        /// <summary>Lỗi trùng chỉ mục CCCD từ CSDL (hai người lưu cùng lúc / đường ghi khác) → câu dễ hiểu; không phải → null.</summary>
        private static string? ThongBaoTrungCccdCsdl(Exception ex)
        {
            for (var e = ex; e != null; e = e.InnerException)
                if (e.Message != null && e.Message.Contains("UX_THONGTINNHANSU_CCCD_Khoa"))
                    return "Số CCCD này đã có ở một hồ sơ nhân sự khác (có thể ở đơn vị khác). Mỗi người chỉ có một hồ sơ — kiểm tra lại số CCCD hoặc đề nghị quản trị gắn người đó vào đơn vị của bạn.";
            return null;
        }
    }
}
