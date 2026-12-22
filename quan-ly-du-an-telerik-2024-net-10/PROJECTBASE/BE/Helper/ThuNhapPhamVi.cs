using Microsoft.Data.SqlClient;
using System.Data;

namespace BE.Helper
{
    /// <summary>
    /// 11/12/2026 — «Mô tả smartbee» 3.3.2 Thu nhập, chủ dự án: «có 4 loại xem màn hình này: Cá nhân, Trưởng phòng, BGĐ, quản lý tài chính …
    /// mọi người đều xem được cá nhân mình, nếu có thêm quyền Trưởng phòng, BGĐ, quản lý tài chính thì xem thêm các màn hình khác theo thẩm quyền».
    /// Không tạo quyền mới — thẩm quyền suy từ dữ liệu sẵn có:
    ///   · Quản lý tài chính = quyền Xem một màn lương sẵn có (ThueTncnController.MAN_QUYEN) → xem mọi số lương như trước.
    ///   · Ban Giám đốc      = dbo.fn_QCV_LaBanGiamDoc (Cấu hình chung › Ban Giám đốc, chỉ CEO lưu) → xem tổng hợp TOÀN CÔNG TY (chỉ đọc).
    ///   · Trưởng phòng     = người quản lý trực tiếp của ít nhất một tài khoản (TAIKHOAN.NguoiQuanLyId / TAIKHOAN_NGUOIQUANLY)
    ///                        → chỉ phòng ban của mình + phòng ban của người mình quản lý (THONGTINNHANSU.PhongBanId), chỉ đọc.
    ///   · Mọi người       = «ot-ds» với TkId = chính mình (tab «Nhập giờ công OT»).
    /// Ngoại lệ chỉ mở 2 lệnh đọc «tong-thu-nhap», «ot-ds»; Trưởng phòng BẮT BUỘC gửi PhongBanId thuộc phạm vi (SP lọc theo phòng).
    /// </summary>
    public static class ThuNhapPhamVi
    {
        public static readonly HashSet<string> LENH = new(StringComparer.OrdinalIgnoreCase) { "tong-thu-nhap", "ot-ds" };

        public sealed class KetQua
        {
            public bool BanGiamDoc { get; set; }
            public List<(Guid Id, string Ten)> PhongBan { get; } = new();
            public bool TruongPhong => PhongBan.Count > 0;
        }

        public static KetQua Doc(Microsoft.AspNetCore.Http.HttpContext http)
        {
            var kq = new KetQua();
            var nguoi = http.User.Identity?.Name;
            if (string.IsNullOrWhiteSpace(nguoi)) return kq;
            using var cn = MoKetNoi(http);
            // 13/12/2026 «Thu nhập» theo vai trò — mọi quyền do admin phân công (DOCUMENTS/NhanSu/Luong/thunhap_theo_vaitro_sysmenu_13-12.sql):
            //   Ban Giám đốc = quyền Xem chức năng SYS_MENU luong_thunhap_toancongtycontroller (admin toàn quyền hệ thống luôn có);
            //   Trưởng phòng = quyền Xem luong_thunhap_phongcontroller VÀ là người quản lý trực tiếp (phạm vi dữ liệu như cũ).
            //   CSDL chưa có dòng SYS_MENU (chưa chạy SQL) → cách cũ: fn_QCV_LaBanGiamDoc / mọi người quản lý trực tiếp.
            bool coPhong = true;
            using (var cmd = new SqlCommand(@"
DECLARE @dCty BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_toancongtycontroller' AND ISNULL(IsActived, 1) = 1) THEN 1 ELSE 0 END;
DECLARE @dPhong BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_phongcontroller' AND ISNULL(IsActived, 1) = 1) THEN 1 ELSE 0 END;
DECLARE @mt BIT = CASE WHEN @dCty = 1 OR @dPhong = 1 THEN dbo.fn_HT_QuyenRieng_MienTru(@u) ELSE 0 END;
SELECT BanGiamDoc = CASE WHEN @dCty = 0 THEN CAST(dbo.fn_QCV_LaBanGiamDoc(@u) AS INT)
                         WHEN @mt = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'luong_thunhap_toancongtycontroller') & 1 = 1 THEN 1 ELSE 0 END,
       CoPhong = CASE WHEN @dPhong = 0 OR @mt = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'luong_thunhap_phongcontroller') & 1 = 1 THEN 1 ELSE 0 END;", cn) { CommandTimeout = 30 })
            {
                cmd.Parameters.Add("@u", SqlDbType.VarChar, 256).Value = nguoi;
                using var rd0 = cmd.ExecuteReader();
                if (rd0.Read()) { kq.BanGiamDoc = Convert.ToInt32(rd0.GetValue(0)) == 1; coPhong = Convert.ToInt32(rd0.GetValue(1)) == 1; }
            }
            if (!coPhong) return kq;
            const string sql = @"
DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
;WITH nv AS (
    SELECT t.Id FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0
    UNION SELECT x.TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY x WHERE x.NguoiQuanLyId = @me AND ISNULL(x.IsDeleted, 0) = 0)
SELECT DISTINCT pb.Id, pb.TenGoi
FROM dbo.V_TAIKHOAN_NHANSU v JOIN dbo.DM_PHONGBAN pb ON pb.Id = v.PhongBanId
WHERE EXISTS (SELECT 1 FROM nv) AND (v.TaiKhoanId = @me OR v.TaiKhoanId IN (SELECT Id FROM nv))
ORDER BY pb.TenGoi;";
            using (var cmd = new SqlCommand(sql, cn) { CommandTimeout = 30 })
            {
                cmd.Parameters.Add("@u", SqlDbType.NVarChar, 256).Value = nguoi;
                using var rd = cmd.ExecuteReader();
                while (rd.Read()) kq.PhongBan.Add((rd.GetGuid(0), rd.IsDBNull(1) ? "" : rd.GetString(1)));
            }
            return kq;
        }

        /// <summary>Người không có quyền màn lương: được gọi lệnh này với tham số này không? (BGĐ: mọi phạm vi; Trưởng phòng: PhongBanId thuộc phạm vi)</summary>
        public static bool DuocDoc(Microsoft.AspNetCore.Http.HttpContext http, string thaoTac, System.Text.Json.JsonElement thamSo, out string lyDo)
        {
            lyDo = "Bạn không có quyền với dữ liệu lương / thuế TNCN này.";
            if (!LENH.Contains(thaoTac ?? "")) return false;
            // «Nhập giờ công OT» — mọi người (chủ dự án 11/12 khuya): đọc OT của CHÍNH MÌNH (TkId = tài khoản đăng nhập)
            if (string.Equals(thaoTac, "ot-ds", StringComparison.OrdinalIgnoreCase) && thamSo.ValueKind == System.Text.Json.JsonValueKind.Object
                && thamSo.TryGetProperty("TkId", out var tk) && tk.ValueKind == System.Text.Json.JsonValueKind.String && Guid.TryParse(tk.GetString(), out var tkId))
            {
                var claim = http.User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
                if (Guid.TryParse(claim, out var toi) && toi == tkId) return true;
            }
            KetQua pv;
            try { pv = Doc(http); } catch { return false; }
            if (pv.BanGiamDoc) return true;
            if (!pv.TruongPhong) return false;
            Guid pb = Guid.Empty;
            if (thamSo.ValueKind == System.Text.Json.JsonValueKind.Object && thamSo.TryGetProperty("PhongBanId", out var p) && p.ValueKind == System.Text.Json.JsonValueKind.String)
                Guid.TryParse(p.GetString(), out pb);
            if (pb != Guid.Empty && pv.PhongBan.Any(x => x.Id == pb)) return true;
            lyDo = "Trưởng phòng chỉ xem được thu nhập của phòng ban mình quản lý — hãy chọn phòng ban.";
            return false;
        }

        /// <summary>
        /// 13/12/2026 chủ dự án «Mở thêm» Tiền lương cho trưởng phòng: người KHÔNG có quyền màn lương nhưng là Trưởng phòng (luong_thunhap_phongcontroller +
        /// quản lý trực tiếp) hoặc Ban Giám đốc được ĐỌC các lệnh của trang /Luong/TienLuong (chỉ xem — không lệnh ghi nào):
        ///   · «bl-tonghop» bảng lương tháng → Trưởng phòng BẮT BUỘC gửi PhongBanId thuộc phạm vi; máy chủ chỉ trả dòng của nhân sự thuộc phòng đó.
        ///   · «ld-ds» / «sl-chitra-ds» / «tlbh-ds» / «ns-donvi» = trạng thái duyệt / chi trả, tỷ lệ BH, tên đơn vị — không có số tiền từng người.
        /// Điều chỉnh (sl-dc-*), tệp (tep-ds), thiết lập vẫn chỉ người có quyền lương.
        /// </summary>
        public static readonly HashSet<string> LENH_TIENLUONG = new(StringComparer.OrdinalIgnoreCase) { "bl-tonghop", "ld-ds", "sl-chitra-ds", "tlbh-ds", "ns-donvi" };

        /// <summary>Trả: null = không được đọc; Guid.Empty = đọc toàn bộ (Ban Giám đốc / lệnh không có số từng người); khác = chỉ phòng này (lọc kết quả).</summary>
        public static Guid? PhongTienLuong(Microsoft.AspNetCore.Http.HttpContext http, string thaoTac, System.Text.Json.JsonElement thamSo, out string lyDo)
        {
            lyDo = "Bạn không có quyền với dữ liệu lương / thuế TNCN này.";
            if (!LENH_TIENLUONG.Contains(thaoTac ?? "")) return null;
            KetQua pv;
            try { pv = Doc(http); } catch { return null; }
            if (pv.BanGiamDoc) return Guid.Empty;
            if (!pv.TruongPhong) return null;
            if (!string.Equals(thaoTac, "bl-tonghop", StringComparison.OrdinalIgnoreCase)) return Guid.Empty;
            Guid pb = Guid.Empty;
            if (thamSo.ValueKind == System.Text.Json.JsonValueKind.Object && thamSo.TryGetProperty("PhongBanId", out var p) && p.ValueKind == System.Text.Json.JsonValueKind.String)
                Guid.TryParse(p.GetString(), out pb);
            if (pb != Guid.Empty && pv.PhongBan.Any(x => x.Id == pb)) return pb;
            lyDo = "Trưởng phòng chỉ xem được bảng lương của phòng ban mình quản lý — hãy chọn phòng ban.";
            return null;
        }

        /// <summary>Nhân sự (THONGTINNHANSU.Id) đang thuộc phòng ban — dùng lọc dòng «bl-tonghop» cho Trưởng phòng.</summary>
        public static HashSet<Guid> NhanSuCuaPhong(Microsoft.AspNetCore.Http.HttpContext http, Guid phongBanId)
        {
            var kq = new HashSet<Guid>();
            using var cn = MoKetNoi(http);
            using var cmd = new SqlCommand("SELECT Id FROM dbo.THONGTINNHANSU WHERE PhongBanId = @pb AND ISNULL(IsDeleted, 0) = 0", cn) { CommandTimeout = 30 };
            cmd.Parameters.Add("@pb", SqlDbType.UniqueIdentifier).Value = phongBanId;
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) kq.Add(rd.GetGuid(0));
            return kq;
        }

        private static SqlConnection MoKetNoi(Microsoft.AspNetCore.Http.HttpContext http)
        {
            var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            return cn;
        }
    }
}
