using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;
using System.Text.Json.Nodes;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 16/12/2026 — «Chấm công sản lượng (New)»: api/ChamCongNhanSuDuAn/moi-{duan|xem|ls|dd|ghi|duyet|tk} + khoang|lo|lo-xem (nhập từ tệp «Bảng chấm công», xem lại / hoàn tác theo lần).
    // Quyền xét THẬT ở đây bằng dbo.fn_CL_CCMOI_Quyen (dòng SYS_MENU của màn mới giao phạm vi dự án) trước khi gọi thủ tục ghi SẴN CÓ:
    //   dd = sp_CL_CHAMNHANH 'dd-luu' · ghi = sp_CL_SANLUONG_NHANH 'ghi' · duyet = sp_CL_CHAMNHANH tk- / dx- / dk-. Không có đường ghi riêng → số và tiền cùng một nguồn với màn cũ.
    // Người không có «Xem tiền công» thì tiền bị bỏ khỏi dữ liệu trả về, không chỉ ẩn trên màn.
    // SQL: DOCUMENTS/ChamCong/ChamCongSanLuongMoi/chamcong_sanluong_moi_16-12.sql
    public partial class ChamCongNhanSuDuAnController
    {
        private static readonly HashSet<string> _moiLenh = new(StringComparer.Ordinal) { "duan", "xem", "ls", "dd", "ghi", "duyet", "tk", "khoang", "lo", "lo-xem" };
        private static readonly HashSet<string> _moiDuyet = new(StringComparer.Ordinal) { "tk-duyet", "tk-tuchoi", "dx-duyet", "dx-tuchoi", "dk-duyet", "dk-tuchoi" };

        private string MoiGoi(SqlConnection cn, string sp, string lenh, JsonObject j, string nguoi)
        {
            using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
            cmd.Parameters.AddWithValue("@iLenh", lenh);
            cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = j.ToJsonString();
            cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
            if (sp == "dbo.sp_CL_CHAMNHANH")
            {
                string Cat(string? s, int n) => string.IsNullOrEmpty(s) ? "" : s.Length > n ? s[..n] : s;
                cmd.Parameters.Add("@iIP", SqlDbType.VarChar, 64).Value = Cat(j["_ip"]?.ToString() ?? HttpContext.Connection.RemoteIpAddress?.ToString(), 64);
                cmd.Parameters.Add("@iThietBi", SqlDbType.NVarChar, 400).Value = Cat(j["_tb"]?.ToString() ?? Request.Headers.UserAgent.ToString(), 400);
            }
            var sb = new System.Text.StringBuilder();
            using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
            return sb.Length == 0 ? "null" : sb.ToString();
        }

        /// <summary>Mỗi tháng một ngày đại diện của các bản tự khai / đăng ký sắp duyệt (để hỏi tháng có khoá không).</summary>
        private static List<DateTime> MoiNgayDuyet(SqlConnection cn, string viec, JsonObject j)
        {
            var dk = viec == "dk-duyet";
            using var cmd = new SqlCommand("SELECT MIN(n.Ngay) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND n.TrangThai IN (0, 2) AND "
                + (dk ? "n.DangKyId = TRY_CONVERT(UNIQUEIDENTIFIER, @i)" : "n.Id IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@i))") + " GROUP BY YEAR(n.Ngay), MONTH(n.Ngay)", cn);
            cmd.Parameters.Add("@d", SqlDbType.VarChar, 40).Value = j["DuAnId"]?.ToString() ?? "";
            cmd.Parameters.Add("@i", SqlDbType.NVarChar, -1).Value = dk ? j["Id"]?.ToString() ?? "" : (j["Ids"] as JsonArray)?.ToJsonString() ?? "[]";
            var ds = new List<DateTime>(); using var rd = cmd.ExecuteReader(); while (rd.Read()) if (!rd.IsDBNull(0)) ds.Add(rd.GetDateTime(0)); return ds;
        }

        // Nhập từ tệp: mỗi lần nhập có một mã lô, ghi vào cột LyDo của lịch sử ô sẵn có (CL_CHAMCONG_O_LS) → xem lại và hoàn tác theo lần, không có bảng riêng.
        private const string LO_NHAP = "Nhập từ tệp", LO_HOAN = "Hoàn tác nhập từ tệp";
        private static string? MoiLo(JsonNode? lo)
        {
            var id = lo?["Id"]?.ToString() ?? "";
            if (!System.Text.RegularExpressions.Regex.IsMatch(id, "^[0-9a-f]{12}$")) return null;
            if (lo?["Hoan"]?.ToString() is "1" or "true") return $"{LO_HOAN} #{id}";
            var tep = (lo?["Tep"]?.ToString() ?? "").Replace("#", " ").Trim(); if (tep.Length > 120) tep = tep[..120];
            return $"{LO_NHAP} «{tep}» #{id}";
        }

        private static JsonNode? MoiDoc(SqlConnection cn, string sql, params (string Ten, SqlDbType Kieu, int Dai, object Gt)[] ts)
        {
            using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var x in ts) cmd.Parameters.Add(x.Ten, x.Kieu, x.Dai).Value = x.Gt;
            var sb = new System.Text.StringBuilder();
            using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
            return sb.Length == 0 ? null : JsonNode.Parse(sb.ToString());
        }

        /// <summary>Dự án đang được đồng bộ sản lượng tự động (số nhập tay có thể bị thay) → tên nguồn, không thì null.</summary>
        private static string? MoiDongBo(SqlConnection cn, string da)
        {
            using var cmd = new SqlCommand("IF OBJECT_ID('dbo.CL_SLLT_NGUON', 'U') IS NOT NULL EXEC sp_executesql N'SELECT TOP 1 Ten FROM dbo.CL_SLLT_NGUON WHERE DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND Bat = 1 AND ISNULL(IsDeleted, 0) = 0', N'@d VARCHAR(40)', @d", cn);
            cmd.Parameters.Add("@d", SqlDbType.VarChar, 40).Value = da;
            return cmd.ExecuteScalar() as string;
        }

        [HttpPost, Route("moi-{lenh}")]
        [RequestSizeLimit(4 * 1024 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]   // quyền: sp_CL_CHAMCONG_MOI (chức năng × dự án), ngay bên dưới
        public IActionResult SanLuongMoi(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            lenh = (lenh ?? "").Trim().ToLowerInvariant();
            try
            {
                if (!_moiLenh.Contains(lenh)) throw new Exception("Chức năng không hợp lệ.");
                if (nguoi.Length == 0) throw new Exception("Vui lòng đăng nhập.");
                var j = (r.HasValue ? JsonNode.Parse(r.Value.GetRawText()) as JsonObject : null) ?? new JsonObject();
                const string MOI = "dbo.sp_CL_CHAMCONG_MOI", CN = "dbo.sp_CL_CHAMNHANH";
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                JsonNode? kq;
                switch (lenh)
                {
                    case "duan": kq = JsonNode.Parse(MoiGoi(cn, MOI, "duan", j, nguoi)); break;
                    case "ls": kq = JsonNode.Parse(MoiGoi(cn, MOI, "ls", j, nguoi)); break;
                    case "xem":
                    {
                        var q = JsonNode.Parse(MoiGoi(cn, MOI, "quyen", j, nguoi)) as JsonObject ?? new JsonObject();
                        const string QM = "dbo.sp_CL_CHAMCONG_QUYMO";
                        var ts = new JsonObject { ["DuAnId"] = j["DuAnId"]?.ToString(), ["Ngay"] = j["Ngay"]?.ToString(), ["Co"] = 300, ["Trang"] = 1 };
                        var sl = JsonNode.Parse(MoiGoi(cn, QM, "sl-to", ts, nguoi)) as JsonObject ?? new JsonObject();
                        // dự án > 300 người: ghép các trang sau, màn luôn có đủ người
                        for (int tong = sl["TongNguoi"]?.GetValue<int>() ?? 0, t = 2; (t - 1) * 300 < tong && t <= 20; t++)
                        {
                            ts["Trang"] = t;
                            if (JsonNode.Parse(MoiGoi(cn, QM, "sl-to", ts, nguoi)) is not JsonObject them) break;
                            foreach (var k in new[] { "Viec", "Nguoi", "Gan", "O", "Truoc" })
                            {
                                if (sl[k] is not JsonArray a || them[k] is not JsonArray b) continue;
                                var co = k == "Viec" ? a.Select(x => x?["Id"]?.ToString()).ToHashSet() : null;
                                // mỗi trang tự lấy «ngày trước» của mình → khác ngày thì bỏ phần chép
                                if (k == "Truoc" && them["NgayTruoc"]?.ToString() != sl["NgayTruoc"]?.ToString()) continue;
                                foreach (var x in b) if (co == null || !co.Contains(x?["Id"]?.ToString())) a.Add(x?.DeepClone());
                            }
                        }
                        if (!(q["Tien"]?.GetValue<bool>() ?? false) && sl["O"] is JsonArray o) foreach (var x in o) (x as JsonObject)?.Remove("Tien");
                        kq = new JsonObject { ["Quyen"] = q, ["Sl"] = sl, ["Dd"] = JsonNode.Parse(MoiGoi(cn, QM, "dd-to", ts, nguoi)), ["Cxl"] = JsonNode.Parse(MoiGoi(cn, QM, "cxl", ts, nguoi)) };
                        kq["DongBo"] = MoiDongBo(cn, j["DuAnId"]?.ToString() ?? "");
                        // việc chưa khai cách quy đổi nhưng loại = sản lượng (cùng mặc định của fn_CL_QuyDoi) → màn mở đúng cột số lượng khi thêm việc
                        using (var c2 = new SqlCommand("SELECT CAST(c.Id AS VARCHAR(36)) FROM dbo.DM_CONGVIEC c WHERE c.LoaiChamCongId = 2 AND ISNULL(c.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = c.Id AND q.Cach IS NOT NULL)", cn))
                        using (var rd = c2.ExecuteReader()) { var a = new JsonArray(); while (rd.Read()) a.Add(rd.GetString(0)); kq["ViecSl"] = a; }
                        break;
                    }
                    case "tk":   // chi tiết tự khai chờ duyệt (việc + số) để người duyệt thấy mình duyệt gì; chỉ trả các cột không có tiền
                    {
                        MoiGoi(cn, MOI, "kiem-duyet", j, nguoi);
                        var ra = new JsonArray();
                        // số đang có trong bảng công mà khác số tự khai → người duyệt thấy trước: duyệt sẽ thay (hoặc giữ, nếu đã tự ghi lúc khai rồi quản lý sửa)
                        var dangCo = new Dictionary<string, JsonObject>(StringComparer.OrdinalIgnoreCase);
                        using (var c3 = new SqlCommand(@"SELECT CAST(n.Id AS VARCHAR(36)) + '|' + CAST(v.CongViecId AS VARCHAR(36)), ISNULL(SUM(v.TGian), 0), ISNULL(SUM(v.OT_TGian), 0), ISNULL(SUM(v.KLuong), 0), ISNULL(SUM(v.OT_KLuong), 0), MAX(CASE WHEN n.GhiBangCong IS NULL THEN 0 ELSE 1 END)
                            FROM dbo.CL_CHAMNHANH_NGAY n JOIN dbo.CHAMCONGNHANSUCHINHLY h ON h.DuAnId = n.DuAnId AND h.NhanSuId = n.NhanSuId AND h.NgayChamCong >= n.Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(n.Ngay AS DATETIME)) AND ISNULL(h.IsDeleted, 0) = 0
                            JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
                            WHERE n.DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND n.TrangThai IN (0, 2) GROUP BY n.Id, v.CongViecId", cn))
                        {
                            c3.Parameters.Add("@d", SqlDbType.VarChar, 40).Value = j["DuAnId"]?.ToString() ?? "";
                            using var rd = c3.ExecuteReader();
                            while (rd.Read()) dangCo[rd.GetString(0)] = new JsonObject { ["TGian"] = rd.GetDouble(1), ["OT_TGian"] = rd.GetDouble(2), ["KLuong"] = rd.GetDouble(3), ["OT_KLuong"] = rd.GetDouble(4), ["Giu"] = rd.GetInt32(5) };
                        }
                        if (JsonNode.Parse(MoiGoi(cn, CN, "tk-ds", new JsonObject { ["DuAnId"] = j["DuAnId"]?.ToString(), ["TuNgay"] = "2020-01-01" }, nguoi)) is JsonArray ds)
                            foreach (var x in ds.OfType<JsonObject>())
                            {
                                var dong = new JsonArray();
                                if (x["Dong"] is JsonArray dg)
                                    foreach (var y in dg.OfType<JsonObject>())
                                    {
                                        var m = new JsonObject();
                                        foreach (var k in new[] { "TenGoi", "DonViTinh", "TGian", "OT_TGian", "KLuong", "OT_KLuong", "NoiDung", "PhatSinh" }) if (y[k] != null) m[k] = y[k]!.DeepClone();
                                        if (dangCo.TryGetValue(x["Id"] + "|" + y["CongViecId"], out var dc)) m["DangCo"] = dc.DeepClone();
                                        dong.Add(m);
                                    }
                                ra.Add(new JsonObject { ["Id"] = x["Id"]?.ToString(), ["GioVao"] = x["GioVao"]?.ToString(), ["GioRa"] = x["GioRa"]?.ToString(), ["Dong"] = dong });
                            }
                        kq = ra;
                        break;
                    }
                    case "dd":
                        MoiGoi(cn, MOI, "kiem-dd", j, nguoi);
                        kq = JsonNode.Parse(MoiGoi(cn, CN, "dd-luu", j, nguoi));
                        break;
                    case "ghi":
                    {
                        MoiGoi(cn, MOI, "kiem-ghi", j, nguoi);
                        var lo = MoiLo(j["Lo"]); long moc = 0;
                        if (lo != null) using (var c4 = new SqlCommand("SELECT ISNULL(MAX(Id), 0) FROM dbo.CL_CHAMCONG_O_LS", cn)) moc = Convert.ToInt64(c4.ExecuteScalar());
                        kq = JsonNode.Parse(MoiGoi(cn, "dbo.sp_CL_SANLUONG_NHANH", "ghi", j, nguoi));
                        if (lo != null)
                            using (var c5 = new SqlCommand(@"UPDATE s SET LyDo = @l FROM dbo.CL_CHAMCONG_O_LS s JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.Id = s.ChamCongId JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = s.DongId
                                WHERE s.Id > @m AND s.Nguoi = @u AND s.Nguon = N'NHANH' AND s.LyDo IS NULL AND c.DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND CAST(c.NgayChamCong AS DATE) = TRY_CONVERT(DATE, @n)
                                  AND EXISTS (SELECT 1 FROM OPENJSON(@j) WITH (N UNIQUEIDENTIFIER '$.NhanSuId', V UNIQUEIDENTIFIER '$.CongViecId') x WHERE x.N = c.NhanSuId AND x.V = v.CongViecId)", cn))
                            {
                                c5.Parameters.Add("@l", SqlDbType.NVarChar, 500).Value = lo; c5.Parameters.Add("@m", SqlDbType.BigInt).Value = moc; c5.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                                c5.Parameters.Add("@d", SqlDbType.VarChar, 40).Value = j["DuAnId"]?.ToString() ?? ""; c5.Parameters.Add("@n", SqlDbType.VarChar, 10).Value = j["Ngay"]?.ToString() ?? ""; c5.Parameters.Add("@j", SqlDbType.NVarChar, -1).Value = (j["Dong"] as JsonArray)?.ToJsonString() ?? "[]";
                                c5.ExecuteNonQuery();
                            }
                        (kq as JsonObject)?.Remove("Tong");   // tiền đọc lại ở «xem» theo quyền
                        break;
                    }
                    case "khoang":   // xem trước khi nhập từ tệp: số đang có + việc đã giao + tháng khoá của các ngày trong tệp (không có tiền)
                    {
                        var ng = (j["Ngays"] as JsonArray ?? new JsonArray()).Select(x => DateTime.TryParseExact(x?.ToString(), "yyyy-MM-dd", null, System.Globalization.DateTimeStyles.None, out var d) ? d : DateTime.MinValue).Where(d => d.Year > 2000).Distinct().OrderBy(d => d).ToList();
                        if (ng.Count is 0 or > 62) throw new Exception("Mỗi lần nhập từ 1 đến 62 ngày.");
                        var da = j["DuAnId"]?.ToString() ?? ""; var khoa = new JsonObject();
                        foreach (var d in ng.GroupBy(d => new { d.Year, d.Month }).Select(g => g.First()))   // «quyen» tự chặn người không được xem dự án
                        {
                            var qk = JsonNode.Parse(MoiGoi(cn, MOI, "quyen", new JsonObject { ["DuAnId"] = da, ["Ngay"] = d.ToString("yyyy-MM-dd") }, nguoi)) as JsonObject;
                            khoa[d.ToString("yyyy-MM")] = d > DateTime.Today ? null : qk?["Khoa"]?.ToString();
                        }
                        kq = new JsonObject
                        {
                            ["Khoa"] = khoa, ["DongBo"] = MoiDongBo(cn, da),
                            ["O"] = MoiDoc(cn, @"SELECT CONVERT(VARCHAR(10), c.NgayChamCong, 23) AS D, CAST(c.NhanSuId AS VARCHAR(36)) AS N, CAST(v.CongViecId AS VARCHAR(36)) AS V, ISNULL(SUM(v.TGian), 0) AS TGian, ISNULL(SUM(v.OT_TGian), 0) AS OT_TGian, ISNULL(SUM(v.KLuong), 0) AS KLuong, ISNULL(SUM(v.OT_KLuong), 0) AS OT_KLuong
                                FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
                                WHERE c.DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) IN (SELECT TRY_CONVERT(DATE, value) FROM OPENJSON(@n))
                                GROUP BY CONVERT(VARCHAR(10), c.NgayChamCong, 23), c.NhanSuId, v.CongViecId FOR JSON PATH", ("@d", SqlDbType.VarChar, 40, da), ("@n", SqlDbType.NVarChar, -1, System.Text.Json.JsonSerializer.Serialize(ng.Select(d => d.ToString("yyyy-MM-dd"))))) ?? new JsonArray(),
                            ["Ten"] = MoiDoc(cn, @"SELECT DISTINCT q.L, CAST(q.K AS VARCHAR(36)) AS K, q.T FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
                                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = c.NhanSuId LEFT JOIN dbo.DM_CONGVIEC d ON d.Id = v.CongViecId CROSS APPLY (VALUES ('N', c.NhanSuId, t.HoTen), ('V', v.CongViecId, d.TenGoi)) q(L, K, T)
                                WHERE c.DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) IN (SELECT TRY_CONVERT(DATE, value) FROM OPENJSON(@n)) FOR JSON PATH", ("@d", SqlDbType.VarChar, 40, da), ("@n", SqlDbType.NVarChar, -1, System.Text.Json.JsonSerializer.Serialize(ng.Select(d => d.ToString("yyyy-MM-dd"))))) ?? new JsonArray(),   // tên của người đã rời dự án / việc đã bỏ, cho tệp xuất
                            ["Gan"] = MoiDoc(cn, @"SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS N, CAST(v.CongViecId AS VARCHAR(36)) AS V, CONVERT(VARCHAR(10), MIN(ISNULL(v.NgayApDung, '1900-01-01')), 23) AS Tu
                                FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0 AND v.CongViecId IS NOT NULL
                                WHERE n.DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND n.IsDeleted = 0 GROUP BY n.NhanSuId, v.CongViecId FOR JSON PATH", ("@d", SqlDbType.VarChar, 40, da)) ?? new JsonArray()
                        };
                        break;
                    }
                    case "lo":       // các lần nhập từ tệp gần đây của dự án
                    case "lo-xem":   // số trước / sau của một lần nhập, để hoàn tác qua đúng lệnh «ghi»
                    {
                        MoiGoi(cn, MOI, "quyen", j, nguoi);
                        var da = j["DuAnId"]?.ToString() ?? "";
                        if (lenh == "lo")
                            kq = MoiDoc(cn, @"SELECT TOP 20 RIGHT(x.LyDo, 12) AS Id, x.LyDo AS Ten, CONVERT(VARCHAR(19), MIN(x.ThoiGian), 126) AS Luc, MAX(COALESCE(n.HoTen, x.Nguoi)) AS Nguoi, COUNT(DISTINCT x.Ngay) AS SoNgay, COUNT(DISTINCT x.NhanSuId) AS SoNguoi, COUNT(DISTINCT x.DongId) AS SoDong, CONVERT(VARCHAR(10), MIN(x.Ngay), 23) AS Tu, CONVERT(VARCHAR(10), MAX(x.Ngay), 23) AS Den,
                                    CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMCONG_O_LS h JOIN dbo.CHAMCONGNHANSUCHINHLY hc ON hc.Id = h.ChamCongId WHERE hc.DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND h.LyDo = @h + N' #' + RIGHT(x.LyDo, 12)) THEN 1 ELSE 0 END AS DaHoan
                                FROM (SELECT s.LyDo, s.ThoiGian, s.Nguoi, s.DongId, c.NhanSuId, CAST(c.NgayChamCong AS DATE) AS Ngay FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CL_CHAMCONG_O_LS s ON s.ChamCongId = c.Id
                                      WHERE c.DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND s.LyDo LIKE @l + N' «%' AND s.ThoiGian > DATEADD(DAY, -90, SYSDATETIME())) x
                                LEFT JOIN dbo.TAIKHOAN a ON a.UserName = x.Nguoi AND ISNULL(a.IsDeleted, 0) = 0 LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId
                                GROUP BY x.LyDo ORDER BY MIN(x.ThoiGian) DESC FOR JSON PATH", ("@d", SqlDbType.VarChar, 40, da), ("@l", SqlDbType.NVarChar, 100, LO_NHAP), ("@h", SqlDbType.NVarChar, 100, LO_HOAN)) ?? new JsonArray();
                        else
                            kq = MoiDoc(cn, @"SELECT CONVERT(VARCHAR(10), c.NgayChamCong, 23) AS D, CAST(c.NhanSuId AS VARCHAR(36)) AS N, CAST(v.CongViecId AS VARCHAR(36)) AS V, t.HoTen AS Ten, cv.TenGoi AS Viec, z.Truong, z.Cu, z.Moi,
                                    ISNULL(v.TGian, 0) AS TGian, ISNULL(v.OT_TGian, 0) AS OT_TGian, ISNULL(v.KLuong, 0) AS KLuong, ISNULL(v.OT_KLuong, 0) AS OT_KLuong
                                FROM (SELECT DISTINCT s.DongId, s.Truong, FIRST_VALUE(s.Cu) OVER (PARTITION BY s.DongId, s.Truong ORDER BY s.Id) AS Cu, FIRST_VALUE(s.Moi) OVER (PARTITION BY s.DongId, s.Truong ORDER BY s.Id DESC) AS Moi
                                      FROM dbo.CHAMCONGNHANSUCHINHLY k JOIN dbo.CL_CHAMCONG_O_LS s ON s.ChamCongId = k.Id
                                      WHERE k.DuAnId = TRY_CONVERT(UNIQUEIDENTIFIER, @d) AND s.LyDo LIKE @l + N' «%' AND RIGHT(s.LyDo, 12) = @i AND s.Truong IN ('TGian', 'OT_TGian', 'KLuong', 'OT_KLuong')) z
                                JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = z.DongId AND ISNULL(v.IsDeleted, 0) = 0 JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.Id = v.ChamCongId AND ISNULL(c.IsDeleted, 0) = 0
                                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = c.NhanSuId LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId FOR JSON PATH", ("@d", SqlDbType.VarChar, 40, da), ("@l", SqlDbType.NVarChar, 100, LO_NHAP), ("@i", SqlDbType.NVarChar, 12, j["Id"]?.ToString() ?? "")) ?? new JsonArray();
                        break;
                    }
                    default:   // duyet
                    {
                        var viec = j["Lenh"]?.ToString() ?? "";
                        if (!_moiDuyet.Contains(viec)) throw new Exception("Chức năng không hợp lệ.");
                        MoiGoi(cn, MOI, "kiem-duyet", j, nguoi);
                        if (viec is "tk-duyet" or "tk-tuchoi" or "dk-duyet")   // các lệnh này ghi / hoàn số trong bảng công → ngày thuộc tháng đã khoá (chốt bảng tiền công, đã chi trả…) thì không chạy
                            foreach (var ngay in MoiNgayDuyet(cn, viec, j))
                            {
                                var qk = JsonNode.Parse(MoiGoi(cn, MOI, "quyen", new JsonObject { ["DuAnId"] = j["DuAnId"]?.ToString(), ["Ngay"] = ngay.ToString("yyyy-MM-dd") }, nguoi)) as JsonObject;
                                if (qk?["Khoa"]?.ToString() is { Length: > 0 } khoa) throw new Exception($"Ngày {ngay:dd/MM/yyyy}: {khoa}");
                            }
                        MoiGoi(cn, CN, viec, j, nguoi);
                        kq = new JsonObject { ["Ok"] = 1 };
                        break;
                    }
                }
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(kq?.ToJsonString() ?? "null")));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{nguoi} / Lỗi ChamCongNhanSuDuAn moi-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
