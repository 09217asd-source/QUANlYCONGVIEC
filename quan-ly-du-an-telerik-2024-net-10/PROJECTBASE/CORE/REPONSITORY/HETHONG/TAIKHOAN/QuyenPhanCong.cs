using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS.HETHONG.TAIKHOAN.Dtos;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    /// <summary>
    /// 12/12/2026 (P0-3 «mọi quyền do admin phân công»): hỏi quyền hiệu lực của MỘT tài khoản trên MỘT chức năng SYS_MENU
    /// (vai trò ∪ nhóm ∪ cấp thêm ∪ uỷ quyền − hạn chế riêng) qua dbo.sp_HT_QuyenHieuLuc_Doc — thay so tên tài khoản viết cứng.
    /// Không áp «toàn quyền» admin/ceo: chỉ ai được admin bật ở /VaiTro mới có. Lỗi đọc → không có quyền.
    /// </summary>
    public static class QuyenPhanCong
    {
        public static bool CoXem(IUnitOfWork uow, string? userName, string ma)
        {
            if (uow == null || string.IsNullOrWhiteSpace(userName) || string.IsNullOrWhiteSpace(ma)) return false;
            return DocXem(uow, userName, ma) == true;
        }

        /// <summary>16/12/2026 — như <see cref="CoXem"/> nhưng phân biệt «không có quyền» (false) với «không đọc được» (null) để nơi gọi không nhớ kết quả lỗi.
        /// Mất kết nối → đọc lại một lần.</summary>
        private static bool? DocXem(IUnitOfWork uow, string userName, string ma)
        {
            bool Doc() => uow.GetRepository<MODELPhanQuyen>().ExcuteStoredProcedure("sp_HT_QuyenHieuLuc_Doc", new[]
            {
                new SqlParameter("@UserName", userName.Trim()),
                new SqlParameter("@Controller", ma)
            }).FirstOrDefault()?.IsXem == true;
            try
            {
                try { return Doc(); }
                catch (Exception ex) when (MatKetNoi(ex)) { return Doc(); }
            }
            catch { return null; }
        }

        /// <summary>Lỗi đứt đường truyền tới CSDL (kết nối cũ trong kho đã chết, rớt mạng một nhịp) — đọc lại là được. Không gồm hết giờ chờ (-2):
        /// đọc lại sẽ bắt người dùng chờ gấp đôi.</summary>
        internal static bool MatKetNoi(Exception? loi)
        {
            for (; loi != null; loi = loi.InnerException)   // lỗi mở kết nối được EF bọc trong InvalidOperationException
                if (loi is SqlException ex) return ex.Number != -2 && (ex.Class >= 20 || ex.Number is 64 or 121 or 233 or 10053 or 10054 or 10060);
            return false;
        }

        /// <summary>12/12/2026 — quyền SỬA hiệu lực của người gọi trên một chức năng SYS_MENU (như <see cref="Co"/> nhưng IsCapNhat; nhớ trong yêu cầu).</summary>
        public static bool CoSua(HttpContext? http, string ma)
        {
            var u = (http?.User?.Identity?.Name ?? "").Trim();
            if (u.Length == 0 || string.IsNullOrWhiteSpace(ma)) return false;
            var k = "sb_cnsua_" + ma.ToLowerInvariant();
            if (http!.Items[k] is bool nho) return nho;
            var kq = false;
            try
            {
                var uow = http.RequestServices?.GetService(typeof(IUnitOfWork)) as IUnitOfWork;
                var r = uow?.GetRepository<MODELPhanQuyen>().ExcuteStoredProcedure("sp_HT_QuyenHieuLuc_Doc", new[]
                {
                    new SqlParameter("@UserName", u),
                    new SqlParameter("@Controller", ma)
                }).FirstOrDefault();
                kq = r?.IsCapNhat == true;
            }
            catch { kq = false; }
            http.Items[k] = kq;
            return kq;
        }

        /// <summary>Mã chức năng SYS_MENU «Hệ thống · Toàn quyền như admin» (quantri_toanquyen_nhu_admin_12-12.sql; vai trò «Quản trị» có sẵn).</summary>
        public const string MA_TOANQUYEN = "hethong_toanquyencontroller";
        private static readonly System.Collections.Concurrent.ConcurrentDictionary<string, (bool Co, DateTime Het)> _nho = new();
        /// <summary>Xoá bộ nhớ «toàn quyền như admin» (gọi khi vừa đổi quyền; không gọi thì tự hết sau 1 phút).</summary>
        public static void XoaNho(string? userName) { if (!string.IsNullOrWhiteSpace(userName)) _nho.TryRemove(userName.Trim().ToLowerInvariant(), out _); }

        /// <summary>12/12/2026 — «toàn quyền như admin» của người gọi THẬT (không tính khi đang «làm thay», khoá Items «sb_lamthay» —
        /// như các chỗ so tên admin cũ): tài khoản «admin», hoặc người admin phân công chức năng <see cref="MA_TOANQUYEN"/> ở /VaiTro.
        /// Nhớ trong HttpContext.Items suốt một yêu cầu. Thay mọi so tên "admin" mang nghĩa đặc quyền (BE + CORE).</summary>
        public static bool LaToanQuyenAdmin(HttpContext? http)
        {
            if (http == null || http.Items["sb_lamthay"] != null) return false;
            var u = (http.User?.Identity?.Name ?? "").Trim();
            if (u.Length == 0) return false;
            if (u.Equals("admin", StringComparison.OrdinalIgnoreCase)) return true;
            if (http.Items["sb_toanquyenadmin"] is bool nho) return nho;
            // nhớ 1 phút / người (như bộ nhớ quyền BE) — không hỏi CSDL mỗi yêu cầu
            var khoa = u.ToLowerInvariant();
            if (_nho.TryGetValue(khoa, out var x) && x.Het > DateTime.UtcNow) { http.Items["sb_toanquyenadmin"] = x.Co; return x.Co; }
            var uow = http.RequestServices?.GetService(typeof(IUnitOfWork)) as IUnitOfWork;
            var doc = uow == null ? null : DocXem(uow, u, MA_TOANQUYEN);
            var kq = doc == true;
            if (doc != null) _nho[khoa] = (kq, DateTime.UtcNow.AddMinutes(1));   // 16/12: CSDL lỗi thì không nhớ, yêu cầu sau đọc lại
            http.Items["sb_toanquyenadmin"] = kq;
            return kq;
        }

        /// <summary>12/12/2026 P1-1 — người gọi được admin phân công chức năng SYS_MENU <paramref name="ma"/> (Xem), ĐÚNG theo phân quyền
        /// (vai trò ∪ nhóm ∪ cấp riêng − hạn chế; KHÔNG tự cho admin / «toàn quyền như admin»). Dùng thay so tên "ceo" viết cứng
        /// (giữ «ceo || Co(...)» để không ai mất quyền). Nhớ trong yêu cầu + 1 phút / người.</summary>
        public static bool Co(HttpContext? http, string ma)
        {
            var u = (http?.User?.Identity?.Name ?? "").Trim();
            if (u.Length == 0 || string.IsNullOrWhiteSpace(ma)) return false;
            var k = "sb_cn_" + ma.ToLowerInvariant();
            if (http!.Items[k] is bool nho) return nho;
            var khoa = u.ToLowerInvariant() + "|" + ma.ToLowerInvariant();
            if (_nho.TryGetValue(khoa, out var x) && x.Het > DateTime.UtcNow) { http.Items[k] = x.Co; return x.Co; }
            var uow = http.RequestServices?.GetService(typeof(IUnitOfWork)) as IUnitOfWork;
            var doc = uow == null ? null : DocXem(uow, u, ma);
            var kq = doc == true;
            if (doc != null) _nho[khoa] = (kq, DateTime.UtcNow.AddMinutes(1));   // 16/12: CSDL lỗi thì không nhớ, yêu cầu sau đọc lại
            http.Items[k] = kq;
            return kq;
        }

        /// <summary>ceo (tên tài khoản, giữ như cũ) hoặc được phân công chức năng <paramref name="ma"/>.</summary>
        public static bool CeoHoacCo(HttpContext? http, string ma)
            => string.Equals((http?.User?.Identity?.Name ?? "").Trim(), "ceo", StringComparison.OrdinalIgnoreCase) || Co(http, ma);

        /// <summary>Như <see cref="LaToanQuyenAdmin"/> nhưng gồm cả ceo (thay «Nguoi is "admin" or "ceo"»).</summary>
        public static bool LaQuanTriHoacCeo(HttpContext? http)
        {
            // giữ đúng như cũ cho 2 tài khoản tên ceo / admin (kể cả khi «làm thay»); người khác theo chức năng toàn quyền
            var u = (http?.User?.Identity?.Name ?? "").Trim();
            return u.Equals("ceo", StringComparison.OrdinalIgnoreCase) || u.Equals("admin", StringComparison.OrdinalIgnoreCase) || LaToanQuyenAdmin(http);
        }
    }
}
