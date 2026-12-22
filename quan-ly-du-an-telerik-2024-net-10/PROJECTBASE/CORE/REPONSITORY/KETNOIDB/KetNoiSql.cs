// 12/12/2026 — ĐA ĐƠN VỊ: kết nối SQL tự mở (ngoài EF) cũng mang SESSION_CONTEXT('UserId') của người gọi.
// Trước đây ~92 chỗ «new SqlConnection(...)» (Sổ lương / thuế / chi lương / điểm tháng / quyền dự án…) không qua DonViSessionInterceptor
// → RLS không lọc + khoá / duyệt lương theo đơn vị coi như job. Nay mọi chỗ đó gọi KetNoiSql.Tao(chuỗi): khi kết nối MỞ thì đặt
// SESSION_CONTEXT('UserId') chỉ đọc giống hệt bộ chặn EF (BE/Helper/SercurityFilter.cs). Không có người dùng (job nền, đăng nhập,
// ngoài request) → không đặt gì: dữ liệu như cũ. Người gọi lấy qua KetNoiSql.NguoiGoi do BE gán lúc khởi động (Program.cs).
// CỐ Ý KHÔNG dùng (cần dò toàn CSDL): ThongTinNhanSuService.CccdToanCsdl / DonViLamViec (KetNoiKhongLoc), TAIKHOANService.BanQuyen, CapNhatSql.
using System.Data;
using Microsoft.Data.SqlClient;

namespace DATABASECONNECT.Infrastructure
{
    public static class KetNoiSql
    {
        /// <summary>Trả Id tài khoản đang gọi (claim Name của JWT) hoặc null. BE gán khi khởi động.</summary>
        public static Func<Guid?>? NguoiGoi { get; set; }

        /// <summary>12/12/2026 B3b-2: đơn vị phụ người gọi đang «làm việc cho» (header X-SB-DVTINH) hoặc null. BE gán khi khởi động.</summary>
        public static Func<Guid?>? DonViTinh { get; set; }

        /// <summary>Lệnh đặt SESSION_CONTEXT('DonViTinh') — chỉ khi tài khoản «xem tất cả» hoặc đang chọn đúng đơn vị đó (dùng chung với bộ chặn EF).</summary>
        public const string LENH_DONVITINH = "IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @u AND m.IsDangChon = 1 AND m.IsActived = 1 AND (m.IsXemTatCa = 1 OR m.DonViId = @dv)) "
                                           + "EXEC sys.sp_set_session_context N'DonViTinh', @dv;";

        /// <summary>Thay cho «new SqlConnection(chuỗi)»: cùng đối tượng SqlConnection, thêm gắn người gọi khi mở.</summary>
        public static SqlConnection Tao(string chuoi)
        {
            var cn = new SqlConnection(chuoi);
            cn.StateChange += GanNguoiGoi;
            return cn;
        }

        private static void GanNguoiGoi(object? s, StateChangeEventArgs e)
        {
            if (e.CurrentState != ConnectionState.Open || s is not SqlConnection cn) return;
            Guid? u = null;
            try { u = NguoiGoi?.Invoke(); } catch { u = null; }   // ngoài request / HttpContext đã huỷ → coi như job
            if (u == null || u == Guid.Empty) return;
            using var cmd = cn.CreateCommand();
            cmd.CommandText = "IF SESSION_CONTEXT(N'UserId') IS NULL EXEC sys.sp_set_session_context N'UserId', @u, 1; "
                            + "ELSE IF TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')) <> @u THROW 50001, N'Phiên kết nối CSDL lẫn người dùng', 1;";
            cmd.Parameters.Add(new SqlParameter("@u", SqlDbType.UniqueIdentifier) { Value = u.Value });
            Guid? dv = null;
            try { dv = DonViTinh?.Invoke(); } catch { dv = null; }
            if (dv != null && dv != Guid.Empty)
            {
                cmd.CommandText += " " + LENH_DONVITINH;
                cmd.Parameters.Add(new SqlParameter("@dv", SqlDbType.UniqueIdentifier) { Value = dv.Value });
            }
            cmd.ExecuteNonQuery();
        }
    }
}
