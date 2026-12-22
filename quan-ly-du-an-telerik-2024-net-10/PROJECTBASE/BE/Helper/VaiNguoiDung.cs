using Microsoft.Data.SqlClient;
using System.Data;

namespace BE.Helper
{
    /// <summary>
    /// 11/12/2026 — chủ dự án duyệt «Tư vấn menu theo mã nhân sự» (DOCUMENTS/HeThong/ThietKe_Menu_TheoMaNhanSu_11-12.md): menu = 2 lớp cộng dồn.
    ///   · LỚP CÁ NHÂN theo tiền tố mã nhân sự (THONGTINNHANSU.MaNhanSu qua TAIKHOAN.NhanSuId): NS01 / NS01_NS / NS02_CTV / NS04 → màn «của tôi».
    ///   · LỚP VAI suy từ dữ liệu sẵn có (không tạo quyền mới, không theo mã):
    ///       Leader      = chủ trì dự án (NguoiChuTriId) hoặc quản lý chấm công còn hiệu lực (CL_CHAMNHANH_QUANLY)
    ///       QLDA        = toàn quyền Quản lý dự án (QuanLyDuAnController.HasFullProjectControl)
    ///       TruongPhong = có nhân viên quản lý trực tiếp (TAIKHOAN.NguoiQuanLyId / TAIKHOAN_NGUOIQUANLY)
    ///       TaiChinh    = quyền Xem Dashboard tài chính hoặc Lương hàng tháng (nhóm Kế toán / Lương)
    ///       BanGiamDoc  = dbo.fn_QCV_LaBanGiamDoc (Cấu hình chung › Ban Giám đốc)
    ///       Admin       = tài khoản admin (thật)
    /// Chỉ ĐỌC, chỉ của người đăng nhập (token). Dùng để ẨN / HIỆN menu, tab; BE từng màn vẫn kiểm quyền thật.
    /// </summary>
    public static class VaiNguoiDung
    {
        public sealed class KetQua
        {
            public string? MaNhanSu { get; set; }
            public string NhomMa { get; set; } = "";       // NS01 | NS01_NS | NS02_CTV | NS04 | "" (không hồ sơ / mã cũ)
            public bool Leader { get; set; }
            public bool QLDA { get; set; }
            public bool TruongPhong { get; set; }
            public bool TaiChinh { get; set; }
            public bool BanGiamDoc { get; set; }
            public bool Admin { get; set; }
        }

        public static string NhomTuMa(string? ma)
        {
            var m = (ma ?? "").Trim().ToUpperInvariant();
            if (m.StartsWith("NS01_NS_")) return "NS01_NS";
            if (m.StartsWith("NS02_CTV_")) return "NS02_CTV";
            if (m.StartsWith("NS01_")) return "NS01";
            if (m.StartsWith("NS04_")) return "NS04";
            return "";
        }

        public static KetQua Doc(Microsoft.AspNetCore.Http.HttpContext http)
        {
            var kq = new KetQua();
            var u = http.User.Identity?.Name;
            if (string.IsNullOrWhiteSpace(u)) return kq;
            const string sql = @"
DECLARE @me UNIQUEIDENTIFIER, @ns UNIQUEIDENTIFIER, @hom date = CAST(GETDATE() AS date);
SELECT TOP 1 @me = Id, @ns = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
SELECT (SELECT TOP 1 MaNhanSu FROM dbo.THONGTINNHANSU WHERE Id = @ns),
       CAST(dbo.fn_QCV_LaBanGiamDoc(@u) AS INT),
       CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0)
              OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY x WHERE x.NguoiQuanLyId = @me AND ISNULL(x.IsDeleted, 0) = 0) THEN 1 ELSE 0 END,
       CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.NguoiChuTriId = @me AND ISNULL(d.IsDeleted, 0) = 0)
              OR (@ns IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                     WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @hom)) THEN 1 ELSE 0 END;";
            try
            {
                var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 30 };
                cmd.Parameters.Add("@u", SqlDbType.VarChar, 256).Value = u;
                using var rd = cmd.ExecuteReader();
                if (rd.Read())
                {
                    kq.MaNhanSu = rd.IsDBNull(0) ? null : rd.GetString(0);
                    kq.BanGiamDoc = !rd.IsDBNull(1) && rd.GetInt32(1) == 1;
                    kq.TruongPhong = rd.GetInt32(2) == 1;
                    kq.Leader = rd.GetInt32(3) == 1;
                }
            }
            catch { }
            kq.NhomMa = NhomTuMa(kq.MaNhanSu);
            kq.QLDA = BE.Controllers.DUAN.QuanLyDuAnController.HasFullProjectControl(http);
            kq.TaiChinh = AttributePermission.CoQuyen(http, "dashboardtaichinh", MODELS.COMMON.ActionType.XEM)
                       || AttributePermission.CoQuyen(http, "payroll", MODELS.COMMON.ActionType.XEM);
            kq.Admin = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(http);   // 12/12/2026: admin hoặc «Toàn quyền như admin» (không khi làm thay)
            return kq;
        }
    }
}
