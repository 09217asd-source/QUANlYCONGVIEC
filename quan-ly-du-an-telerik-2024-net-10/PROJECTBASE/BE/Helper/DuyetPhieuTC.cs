using System.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;

namespace BE.Helper
{
    /// <summary>
    /// 14/12/2026 — luồng duyệt 4 bước Tạm ứng (TU) / Thanh toán tạm ứng (TT) / Đề nghị thanh toán (DN):
    /// gọi dbo.sp_TC_DuyetPhieu (DOCUMENTS/TaiChinh/tc_duyetphieu_4buoc_14-12.sql).
    /// Lệnh: trangthai {Ids:[…]} · ls {Id} · cho-toi · ds {Buoc, Tim} · dem · tuchoi {Id, LyDo}. Người = token (không nhận từ thân yêu cầu).
    /// Quyền màn do route của từng controller kiểm (Xem; từ chối = Duyệt); SP kiểm thêm «người đang giữ phiếu» / «Duyệt thay».
    /// </summary>
    /// <summary>14/12/2026 — duyệt / trả lại nhanh nhiều phiếu (bàn duyệt). Trả lại (Duyet = false) bắt buộc LyDo.</summary>
    public sealed class TcDuyetNhanhRequest
    {
        public List<Guid> Ids { get; set; } = new();
        public bool Duyet { get; set; } = true;
        public string? LyDo { get; set; }
    }

    /// <summary>16/12/2026 — đánh dấu «Đã chi» / bỏ đánh dấu (Bo = true, bắt buộc LyDo).</summary>
    public sealed class TcDanhDauChiRequest
    {
        public List<Guid> Ids { get; set; } = new();
        public bool Bo { get; set; }
        public string? LyDo { get; set; }
    }

    public static class DuyetPhieuTC
    {
        /// <summary>
        /// Duyệt / trả lại lần lượt từng phiếu qua service (DuyetNhanh → DuyetTuDong). DỪNG ở phiếu lỗi đầu tiên
        /// (một UnitOfWork cho cả yêu cầu — không để thay đổi dở của phiếu lỗi lẫn vào phiếu sau). Tối đa 100 phiếu / lần.
        /// </summary>
        public static IActionResult DuyetNhanh(ControllerBase c, TcDuyetNhanhRequest? r, Func<Guid, bool, string?, MODELS.BaseResponse<string>> duyet)
        {
            var ds = (r?.Ids ?? new()).Where(x => x != Guid.Empty).Distinct().ToList();
            if (ds.Count == 0) return c.Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chưa chọn phiếu nào."));
            if (ds.Count > 100) return c.Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Mỗi lần tối đa 100 phiếu."));
            if (r!.Duyet == false && string.IsNullOrWhiteSpace(r.LyDo))
                return c.Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng nhập lý do trả lại."));
            var xong = new List<Guid>();
            foreach (var id in ds)
            {
                var kq = duyet(id, r.Duyet, r.LyDo?.Trim());
                if (kq.Error) return c.Ok(new ApiOkResponse(new { Xong = xong, LoiId = id, Loi = kq.Message, ConLai = ds.Count - xong.Count - 1 }));
                xong.Add(id);
            }
            return c.Ok(new ApiOkResponse(new { Xong = xong, LoiId = (Guid?)null, Loi = (string?)null, ConLai = 0 }));
        }

        /// <summary>16/12/2026 — kế toán / ceo đánh dấu «Đã chi» (hoàn ứng: «Đã quyết toán») hoặc bỏ đánh dấu cho phiếu đã duyệt đủ:
        /// dbo.sp_TC_DanhDauChi (tc_denghichi_dachi_16-12.sql) tự kiểm người, bước phiếu, ghi lịch sử. Không qua KhoaPhieuTaiChinh vì không sửa nội dung phiếu.
        /// Thân: { Ids:[…], Bo:false, LyDo }.</summary>
        public static IActionResult DanhDauChi(ControllerBase c, string loai, TcDanhDauChiRequest? r)
        {
            try
            {
                var nguoi = (c.HttpContext.User?.Identity?.Name ?? "").Trim();
                if (nguoi.Length == 0) throw new Exception("Vui lòng đăng nhập.");
                var enc = c.HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = c.HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_TC_DanhDauChi", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                cmd.Parameters.Add("@iUser", SqlDbType.VarChar, 256).Value = nguoi;
                cmd.Parameters.Add("@iLoai", SqlDbType.Char, 2).Value = loai;
                cmd.Parameters.Add("@iIds", SqlDbType.NVarChar, -1).Value = System.Text.Json.JsonSerializer.Serialize(r?.Ids ?? new());
                cmd.Parameters.Add("@iBo", SqlDbType.Bit).Value = r?.Bo == true;
                cmd.Parameters.Add("@iLyDo", SqlDbType.NVarChar, 1000).Value = (object?)r?.LyDo ?? DBNull.Value;
                return c.Ok(new ApiOkResponse((object?)DocBang(cmd).LastOrDefault()?.FirstOrDefault() ?? new { }));
            }
            catch (SqlException ex) { return c.Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex) { return c.Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        private static readonly HashSet<string> _lenh = new(StringComparer.OrdinalIgnoreCase) { "trangthai", "ls", "cho-toi", "ds", "dem", "tuchoi" };
        /// <summary>14/12/2026 trưa — lệnh nâng cấp (dbo.sp_TC_DuyetPhieu_Them, tc_duyetphieu_nangcap_14-12.sql): ngân sách dự án của phiếu ·
        /// điểm nghẽn · hạn mức CEO duyệt chi (đọc / lưu — SP kiểm quyền: ceo / admin / Cập nhật «Quy trình xử lý phiếu tài chính»).
        /// «hanmuc-ghi» chỉ service gọi nội bộ, không mở qua API.</summary>
        private static readonly HashSet<string> _lenhThem = new(StringComparer.OrdinalIgnoreCase) { "ngansach", "nghen", "hanmuc-doc", "hanmuc-luu" };

        private static List<List<Dictionary<string, object?>>> DocBang(SqlCommand cmd)
        {
            var bang = new List<List<Dictionary<string, object?>>>();
            using var rd = cmd.ExecuteReader();
            do
            {
                var ds = new List<Dictionary<string, object?>>();
                while (rd.Read())
                {
                    var d = new Dictionary<string, object?>(rd.FieldCount);
                    for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                    ds.Add(d);
                }
                bang.Add(ds);
            } while (rd.NextResult());
            return bang;
        }

        public static IActionResult Goi(ControllerBase c, string loai, string lenh, System.Text.Json.JsonElement? r)
        {
            try
            {
                lenh = (lenh ?? "").Trim().ToLowerInvariant();
                var them = _lenhThem.Contains(lenh);
                if (!_lenh.Contains(lenh) && !them) throw new Exception("Chức năng không hợp lệ.");
                var nguoi = (c.HttpContext.User?.Identity?.Name ?? "").Trim();
                if (nguoi.Length == 0) throw new Exception("Vui lòng đăng nhập.");

                string? Doc(string ten) =>
                    r.HasValue && r.Value.ValueKind == System.Text.Json.JsonValueKind.Object
                    && r.Value.TryGetProperty(ten, out var v) && v.ValueKind != System.Text.Json.JsonValueKind.Null
                        ? (v.ValueKind == System.Text.Json.JsonValueKind.String ? v.GetString() : v.GetRawText()) : null;

                var enc = c.HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = c.HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                if (them)
                {
                    using var c2 = new SqlCommand("dbo.sp_TC_DuyetPhieu_Them", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                    c2.Parameters.AddWithValue("@iLenh", lenh);
                    c2.Parameters.Add("@iUser", SqlDbType.VarChar, 256).Value = nguoi;
                    c2.Parameters.Add("@iLoai", SqlDbType.Char, 2).Value = string.IsNullOrWhiteSpace(loai) || lenh == "hanmuc-doc" || (lenh == "nghen" && Doc("TatCa") == "true") ? DBNull.Value : loai;   // hạn mức: một hộp quản lý cả 3 loại phiếu
                    c2.Parameters.Add("@iId", SqlDbType.UniqueIdentifier).Value = Guid.TryParse(Doc("Id"), out var g2) ? g2 : DBNull.Value;
                    var stHm = Doc("TuSoTien");
                    c2.Parameters.Add("@iSoTien", SqlDbType.Decimal).Value = decimal.TryParse(stHm, System.Globalization.NumberStyles.Number, System.Globalization.CultureInfo.InvariantCulture, out var st) ? st : DBNull.Value;
                    if (lenh == "hanmuc-luu")
                    {
                        // lưu hạn mức cho loại phiếu được chọn (một màn quản lý cả 3 loại)
                        var lh = (Doc("Loai") ?? loai).Trim().ToUpperInvariant();
                        c2.Parameters["@iLoai"].Value = lh;
                    }
                    var b2 = DocBang(c2);
                    object kq2 = lenh == "ngansach" ? (object?)b2.ElementAtOrDefault(0)?.FirstOrDefault() ?? new { }
                        : lenh == "nghen" ? new { DangCho = b2.ElementAtOrDefault(0) ?? new(), XuLy = b2.ElementAtOrDefault(1) ?? new() }
                        : b2.ElementAtOrDefault(0) ?? new();
                    return c.Ok(new ApiOkResponse(kq2));
                }
                using var cmd = new SqlCommand("dbo.sp_TC_DuyetPhieu", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                cmd.Parameters.AddWithValue("@iLenh", lenh);
                cmd.Parameters.Add("@iUser", SqlDbType.VarChar, 256).Value = nguoi;
                cmd.Parameters.Add("@iLoai", SqlDbType.Char, 2).Value = lenh == "cho-toi" && string.IsNullOrWhiteSpace(loai) ? DBNull.Value : loai;
                var id = Doc("Id");
                cmd.Parameters.Add("@iId", SqlDbType.UniqueIdentifier).Value = Guid.TryParse(id, out var g) ? g : DBNull.Value;
                cmd.Parameters.Add("@iIds", SqlDbType.NVarChar, -1).Value = (object?)Doc("Ids") ?? DBNull.Value;
                cmd.Parameters.Add("@iLyDo", SqlDbType.NVarChar, 1000).Value = (object?)Doc("LyDo") ?? DBNull.Value;
                cmd.Parameters.Add("@iBuoc", SqlDbType.VarChar, 20).Value = (object?)Doc("Buoc") ?? DBNull.Value;
                cmd.Parameters.Add("@iTim", SqlDbType.NVarChar, 200).Value = (object?)Doc("Tim") ?? DBNull.Value;

                var bang = new List<List<Dictionary<string, object?>>>();
                using (var rd = cmd.ExecuteReader())
                {
                    do
                    {
                        var ds = new List<Dictionary<string, object?>>();
                        while (rd.Read())
                        {
                            var d = new Dictionary<string, object?>(rd.FieldCount);
                            for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                            ds.Add(d);
                        }
                        bang.Add(ds);
                    } while (rd.NextResult());
                }
                object kq = lenh == "ls"
                    ? new { Phieu = bang.ElementAtOrDefault(0)?.FirstOrDefault(), LichSu = bang.ElementAtOrDefault(1) ?? new() }
                    : lenh == "tuchoi" ? (object?)bang.ElementAtOrDefault(0)?.FirstOrDefault() ?? new { }
                    : bang.ElementAtOrDefault(0) ?? new();
                return c.Ok(new ApiOkResponse(kq));
            }
            catch (SqlException ex)
            {
                return c.Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message));
            }
            catch (Exception ex)
            {
                return c.Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
