using Microsoft.Data.SqlClient;

namespace BE.Helper
{
    /// <summary>
    /// 10/12/2026 — chủ dự án đồng ý quy tắc khoá phiếu Đề nghị thanh toán (dntt) / Thanh toán tạm ứng (tttu) / Tạm ứng (tu), cả phiếu cha lẫn dòng chi tiết:
    ///   · người đề nghị sửa được khi phiếu CHƯA gửi duyệt (Level 0 — mới lập hoặc bị trả về);
    ///   · người duyệt ĐANG GIỮ phiếu (NguoiXacNhanId = mình) sửa được;
    ///   · phiếu đã duyệt xong (IsDuyet = 1: đủ trưởng phòng + kế toán + giám đốc) hoặc đã chi (ĐNTT TrangThaiChiId = 1) → khoá, chỉ ceo sửa (= mở khoá).
    /// admin (tài khoản hệ thống) như ceo. Phiếu chưa lưu (không tìm thấy) → cho qua (không có gì để bảo vệ).
    /// Duyệt / trả về đi route xet-duyet riêng (service tự gọi Update bên trong) → không qua hàm này.
    /// </summary>
    public static class KhoaPhieuTaiChinh
    {
        private sealed record Loai(string Bang, string BangDong, string CotCha, bool CoTrangThaiChi, string CotNguoiLap = "NguoiDeNghi", string MaDuyet = "");
        private static readonly Dictionary<string, Loai> _loai = new(StringComparer.OrdinalIgnoreCase)
        {
            ["dntt"] = new("DM_QUANLYDENGHITHANHTOAN", "DM_QUANLYDENGHITHANHTOAN_CHITIET", "QuanLyDeNghiThanhToanId", true, "NguoiDeNghi", "DN"),
            ["tttu"] = new("DM_QUANLYTHANHTOANTAMUNG", "DM_QUANLYTHANHTOANTAMUNG_CHITIET", "QuanLyThanhToanTamUngId", false, "NguoiDeNghi", "TT"),
            // 10/12/2026 khuya: cùng quy tắc cho phiếu Tạm ứng (dòng chi tiết lưu kèm phiếu cha, không có route dòng riêng)
            ["tu"] = new("DM_QUANLYTAMUNG", "", "", true, "NguoiYeuCau", "TU"),
        };

        private static SqlConnection Mo(HttpContext h)
        {
            var enc = h.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = h.RequestServices.GetRequiredService<IConfiguration>();
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext"))); cn.Open(); return cn;
        }

        /// <summary>Kiểm trên phiếu cha (Id phiếu).</summary>
        public static void KiemTraPhieu(HttpContext h, string loai, IEnumerable<Guid?> phieuIds) => KiemTra(h, loai, phieuIds, false);

        /// <summary>Kiểm qua dòng chi tiết (Id dòng) → tra ra phiếu cha.</summary>
        public static void KiemTraDong(HttpContext h, string loai, IEnumerable<Guid?> dongIds) => KiemTra(h, loai, dongIds, true);

        private static void KiemTra(HttpContext h, string loai, IEnumerable<Guid?> ids, bool laDong)
        {
            var L = _loai[loai];
            var ds = (ids ?? Enumerable.Empty<Guid?>()).Where(x => x.HasValue && x.Value != Guid.Empty).Select(x => x!.Value).Distinct().ToList();
            if (ds.Count == 0) return;
            var ten = (h.User?.Identity?.Name ?? "").Trim();
            if (ten.Length == 0) throw new Exception("Vui lòng đăng nhập.");
            if (ten.Equals("ceo", StringComparison.OrdinalIgnoreCase) || ten.Equals("admin", StringComparison.OrdinalIgnoreCase) || global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(h)) return;   // 12/12/2026: + «Toàn quyền như admin»

            using var cn = Mo(h);
            using var cmd = cn.CreateCommand();
            var ts = string.Join(",", ds.Select((g, i) => { cmd.Parameters.AddWithValue("@p" + i, g); return "@p" + i; }));
            cmd.Parameters.AddWithValue("@ten", ten);
            var nguon = laDong
                ? $"SELECT DISTINCT d.{L.CotCha} FROM dbo.{L.BangDong} d WHERE d.Id IN ({ts})"
                : ts;
            cmd.CommandText = $@"
                DECLARE @toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @ten AND ISNULL(IsDeleted, 0) = 0);
                SELECT p.Id,
                       Khoa = CAST(CASE WHEN ISNULL(p.IsDuyet, 0) = 1 {(L.CoTrangThaiChi ? "OR CAST(p.TrangThaiChiId AS VARCHAR(10)) = '1'" : "")} THEN 1 ELSE 0 END AS BIT),
                       DuocSua = CAST(CASE WHEN p.NguoiXacNhanId = @toi THEN 1
                                           WHEN LOWER(p.{L.CotNguoiLap}) = LOWER(@ten) AND ISNULL(p.Level, 0) = 0 THEN 1 ELSE 0 END AS BIT),
                       TuChoi = CAST(CASE WHEN OBJECT_ID('dbo.TC_DUYET_PHIEU_TUCHOI') IS NOT NULL
                                           AND EXISTS (SELECT 1 FROM dbo.TC_DUYET_PHIEU_TUCHOI t WHERE t.Loai = '{L.MaDuyet}' AND t.RefId = p.Id) THEN 1 ELSE 0 END AS BIT)
                FROM dbo.{L.Bang} p
                WHERE p.Id IN ({nguon}) AND ISNULL(p.isDeleted, 0) = 0;";
            using var r = cmd.ExecuteReader();
            while (r.Read())
            {
                // 14/12/2026 — luồng duyệt 4 bước: phiếu bị TỪ CHỐI (sp_TC_DuyetPhieu tuchoi) khoá hẳn, chỉ ceo / admin mở; muốn đề nghị lại thì lập phiếu mới
                if (r.GetBoolean(3))
                    throw new Exception("Phiếu đã bị từ chối nên đã khoá — vui lòng lập phiếu mới nếu vẫn cần đề nghị.");
                if (r.GetBoolean(1))
                    throw new Exception("Phiếu đã duyệt xong / đã chi nên đã khoá — chỉ ceo được sửa.");
                if (!r.GetBoolean(2))
                    throw new Exception("Phiếu đang ở bước duyệt của người khác — chỉ người đề nghị (khi chưa gửi duyệt) hoặc người đang giữ phiếu được sửa.");
            }
        }
    }
}
