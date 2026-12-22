using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using System.Data;

namespace REPONSITORY.HETHONG
{
    /// <summary>
    /// 14/12/2026 (Đợt 0 — vận hành): mọi job nền chạy qua đây.
    /// 1) KHOÁ MỘT MÁY: sp_getapplock 'SBJOB:<tên>' mức phiên, chờ 0 giây — hai bản BE (cập nhật không gián đoạn / nhiều máy chủ / IIS chồng tiến trình)
    ///    không chạy cùng một job một lúc (trước đây job tính lương chạy song song, từng ghi đè tháng 10 + 11).
    /// 2) NHẬT KÝ: dbo.HT_JOB_NHATKY (bắt đầu / kết thúc / lỗi / máy) qua dbo.sp_HT_Job_Ghi — xem ở «Sức khoẻ hệ thống».
    ///    chiGhiLoi = true: job chạy dày (mỗi 30 giây–5 phút) chỉ ghi lần lỗi, không làm đầy bảng.
    /// An toàn khi thiếu SQL: không mở được kết nối / thiếu thủ tục → vẫn chạy như cũ (không bao giờ làm job ngừng vì khoá).
    /// SQL: DOCUMENTS/HeThong/Dot0_BaoMat/job_khoa_nhatky_14-12.sql
    /// </summary>
    public static class KhoaJob
    {
        private static string? ChuoiKetNoi(IServiceProvider sp)
        {
            try
            {
                using var scope = sp.CreateScope();
                var enc = scope.ServiceProvider.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = scope.ServiceProvider.GetRequiredService<IConfiguration>();
                return enc.DecryptText(cfg.GetConnectionString("DatabaseContext"));
            }
            catch { return null; }
        }

        private static long? GhiBatDau(SqlConnection cn, string ten)
        {
            try
            {
                using var cmd = new SqlCommand("dbo.sp_HT_Job_Ghi", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 30 };
                cmd.Parameters.AddWithValue("@iLenh", "BATDAU");
                cmd.Parameters.AddWithValue("@iTen", ten);
                cmd.Parameters.AddWithValue("@iMay", Environment.MachineName + "#" + Environment.ProcessId);
                var r = cmd.ExecuteScalar();
                return r == null || r is DBNull ? null : Convert.ToInt64(r);
            }
            catch { return null; }
        }

        private static void GhiKetThuc(SqlConnection cn, long? id, string ten, bool loi, string? thongDiep, bool chiGhiLoi)
        {
            try
            {
                if (id == null && chiGhiLoi && loi) id = GhiBatDau(cn, ten);
                if (id == null) return;
                using var cmd = new SqlCommand("dbo.sp_HT_Job_Ghi", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 30 };
                cmd.Parameters.AddWithValue("@iLenh", loi ? "LOI" : "XONG");
                cmd.Parameters.AddWithValue("@iId", id.Value);
                cmd.Parameters.AddWithValue("@iThongDiep", (object?)thongDiep ?? DBNull.Value);
                cmd.ExecuteNonQuery();
            }
            catch { }
        }

        private static SqlConnection? GiuKhoa(string? chuoi, string ten)
        {
            if (string.IsNullOrWhiteSpace(chuoi)) return null;
            SqlConnection? cn = null;
            try
            {
                cn = new SqlConnection(chuoi);
                cn.Open();
                using var cmd = new SqlCommand("DECLARE @r INT; EXEC @r = sp_getapplock @Resource = @t, @LockMode = 'Exclusive', @LockOwner = 'Session', @LockTimeout = 0; SELECT @r", cn) { CommandTimeout = 15 };
                cmd.Parameters.AddWithValue("@t", "SBJOB:" + ten);
                var r = Convert.ToInt32(cmd.ExecuteScalar());
                if (r >= 0) return cn;
                cn.Dispose();
                throw new KhoaDangGiuException();
            }
            catch (KhoaDangGiuException) { throw; }
            catch { cn?.Dispose(); return null; }   // không khoá được vì lỗi kết nối → chạy như cũ
        }

        private static void TraKhoa(SqlConnection? cn, string ten)
        {
            if (cn == null) return;
            try
            {
                using var cmd = new SqlCommand("EXEC sp_releaseapplock @Resource = @t, @LockOwner = 'Session'", cn) { CommandTimeout = 15 };
                cmd.Parameters.AddWithValue("@t", "SBJOB:" + ten);
                cmd.ExecuteNonQuery();
            }
            catch { }
            finally { cn.Dispose(); }
        }

        private sealed class KhoaDangGiuException : Exception { }

        /// <summary>Chạy một lượt job. Trả false nếu máy khác đang chạy job này (lượt này bỏ qua). Lỗi của việc được ghi nhật ký rồi ném lại cho nơi gọi.</summary>
        public static bool Chay(IServiceProvider sp, string ten, Action viec, bool chiGhiLoi = false)
        {
            SqlConnection? cn;
            try { cn = GiuKhoa(ChuoiKetNoi(sp), ten); }
            catch (KhoaDangGiuException) { return false; }
            var id = cn != null && !chiGhiLoi ? GhiBatDau(cn, ten) : null;
            try
            {
                viec();
                if (cn != null) GhiKetThuc(cn, id, ten, false, null, chiGhiLoi);
                return true;
            }
            catch (Exception ex)
            {
                if (cn != null) GhiKetThuc(cn, id, ten, true, ex.GetBaseException().Message, chiGhiLoi);
                throw;
            }
            finally { TraKhoa(cn, ten); }
        }

        /// <summary>Bản bất đồng bộ của <see cref="Chay"/>.</summary>
        public static async Task<bool> ChayAsync(IServiceProvider sp, string ten, Func<Task> viec, bool chiGhiLoi = false)
        {
            SqlConnection? cn;
            try { cn = GiuKhoa(ChuoiKetNoi(sp), ten); }
            catch (KhoaDangGiuException) { return false; }
            var id = cn != null && !chiGhiLoi ? GhiBatDau(cn, ten) : null;
            try
            {
                await viec();
                if (cn != null) GhiKetThuc(cn, id, ten, false, null, chiGhiLoi);
                return true;
            }
            catch (Exception ex)
            {
                if (cn != null) GhiKetThuc(cn, id, ten, true, ex.GetBaseException().Message, chiGhiLoi);
                throw;
            }
            finally { TraKhoa(cn, ten); }
        }
    }
}
