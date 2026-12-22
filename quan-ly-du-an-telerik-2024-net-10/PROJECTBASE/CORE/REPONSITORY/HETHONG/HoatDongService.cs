using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.HETHONG
{
    // ===== HOẠT ĐỘNG & GHI CHÚ DÙNG CHUNG (01/12/2026) — tương đương Activities + Chatter của Odoo =====
    // Bảng HT_HOATDONG (DOCUMENTS/HeThong/phase25_hoatdong_baotri.sql). Gắn vào bản ghi bất kỳ theo RefType/RefId.
    // Loại: GHICHU (ghi chú, không cần xử lý) · GOIDIEN · HOP · EMAIL · VIEC (có hạn + người được giao → TrangThai 1 chờ).
    public class HoatDongRequest
    {
        public Guid? Id { get; set; }
        public string? RefType { get; set; }
        public Guid? RefId { get; set; }
        public string? RefTen { get; set; }
        public string? RefUrl { get; set; }
        public string? Loai { get; set; }
        public string? TieuDe { get; set; }
        public string? NoiDung { get; set; }
        public DateTime? HanXuLy { get; set; }
        public Guid? NguoiDuocGiaoId { get; set; }
        public string? KetQua { get; set; }
        public string? Loc { get; set; }      // cua-toi: qua-han | hom-nay | sap-toi | cho (mặc định) | xong
        public string? TuKhoa { get; set; }
    }

    public interface IHoatDongService
    {
        BaseResponse<object> DanhSach(HoatDongRequest r);
        BaseResponse<object> CuaToi(HoatDongRequest r);
        BaseResponse<object> Luu(HoatDongRequest r);
        BaseResponse<object> Xong(HoatDongRequest r);
        BaseResponse<object> Huy(HoatDongRequest r);
        BaseResponse<object> Xoa(HoatDongRequest r);
        BaseResponse<object> NguoiDung(HoatDongRequest r);
    }

    [RegisterClassAsTransient]
    public class HoatDongService : IHoatDongService
    {
        private static readonly HashSet<string> LOAI = new(StringComparer.OrdinalIgnoreCase) { "GHICHU", "GOIDIEN", "HOP", "EMAIL", "VIEC" };
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public HoatDongService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }

        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();
        private bool LaQuanTri => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(_ctx.HttpContext);   // 12/12/2026: trước Nguoi is "admin" or "ceo" — nay + người có «Toàn quyền như admin»
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var l = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); l.Add(d); }
            return l;
        }
        private int Ghi(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            return cmd.ExecuteNonQuery();
        }
        private Guid? TaiKhoanToi() => Doc("SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted,0) = 0", ("@u", Nguoi)).FirstOrDefault()?["Id"] as Guid?;
        private static string? Cat(string? s, int n) { s = s?.Trim(); return string.IsNullOrEmpty(s) ? null : (s.Length > n ? s[..n] : s); }

        private const string COT = @"h.Id, h.RefType, h.RefId, h.RefTen, h.RefUrl, h.Loai, h.TieuDe, h.NoiDung, h.HanXuLy, h.NguoiDuocGiaoId,
            LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) AS NguoiDuocGiao, t.UserName AS NguoiDuocGiaoTk, h.TrangThai, h.KetQua, h.NgayXong, h.NguoiXong,
            h.NgayTao, h.NguoiTao, LTRIM(ISNULL(tt.HoLot,'') + ' ' + ISNULL(tt.Ten,'')) AS TenNguoiTao,
            CASE WHEN h.TrangThai = 1 AND h.HanXuLy IS NOT NULL AND CAST(h.HanXuLy AS date) < CAST(GETDATE() AS date) THEN 1 ELSE 0 END AS QuaHan";
        private const string NOI = @"FROM dbo.HT_HOATDONG h LEFT JOIN dbo.TAIKHOAN t ON t.Id = h.NguoiDuocGiaoId LEFT JOIN dbo.TAIKHOAN tt ON tt.UserName = h.NguoiTao AND ISNULL(tt.IsDeleted,0) = 0";

        // 07/12/2026 — «Ghi chú» dán trên Bàn làm việc (hình Drive Smartbee): RefType GHICHUDAN là ghi chú RIÊNG của từng người —
        // RefId luôn là tài khoản đang đăng nhập (bỏ qua RefId gửi lên) → không đọc / tạo được ghi chú dán của người khác. RefTen = màu thẻ.
        private void GhiChuDan(HoatDongRequest r)
        {
            if (!string.Equals(r.RefType?.Trim(), "GHICHUDAN", StringComparison.OrdinalIgnoreCase)) return;
            r.RefId = TaiKhoanToi() ?? Guid.Empty;
            if (r.RefId == Guid.Empty) throw new Exception("Không xác định được tài khoản.");
        }

        public BaseResponse<object> DanhSach(HoatDongRequest r)
        {
            try
            {
                GhiChuDan(r);
                if (string.IsNullOrWhiteSpace(r.RefType) || r.RefId == null) return Loi("Thiếu bản ghi.");
                var rows = Doc($"SELECT {COT} {NOI} WHERE h.IsDeleted = 0 AND h.RefType = @t AND h.RefId = @id ORDER BY CASE WHEN h.TrangThai = 1 THEN 0 ELSE 1 END, ISNULL(h.HanXuLy, h.NgayTao) DESC",
                    ("@t", r.RefType!.Trim().ToUpperInvariant()), ("@id", r.RefId));
                return Ok(rows);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // «Hoạt động của tôi»: việc được giao cho mình (hoặc mình tạo mà chưa giao ai)
        public BaseResponse<object> CuaToi(HoatDongRequest r)
        {
            try
            {
                var toi = TaiKhoanToi();
                var loc = (r.Loc ?? "cho").Trim().ToLowerInvariant();
                var dk = loc switch
                {
                    "qua-han" => "h.TrangThai = 1 AND CAST(h.HanXuLy AS date) < CAST(GETDATE() AS date)",
                    "hom-nay" => "h.TrangThai = 1 AND CAST(h.HanXuLy AS date) = CAST(GETDATE() AS date)",
                    "sap-toi" => "h.TrangThai = 1 AND (h.HanXuLy IS NULL OR CAST(h.HanXuLy AS date) > CAST(GETDATE() AS date))",
                    "xong" => "h.TrangThai IN (2,3)",
                    _ => "h.TrangThai = 1"
                };
                var ai = "(h.NguoiDuocGiaoId = @toi OR (h.NguoiDuocGiaoId IS NULL AND h.NguoiTao = @u))";
                var tim = string.IsNullOrWhiteSpace(r.TuKhoa) ? "" : " AND (h.TieuDe LIKE @k OR h.NoiDung LIKE @k OR h.RefTen LIKE @k)";
                var rows = Doc($"SELECT TOP 500 {COT} {NOI} WHERE h.IsDeleted = 0 AND {ai} AND {dk}{tim} ORDER BY CASE WHEN h.HanXuLy IS NULL THEN 1 ELSE 0 END, h.HanXuLy, h.NgayTao DESC",
                    ("@toi", toi), ("@u", Nguoi), ("@k", "%" + (r.TuKhoa ?? "").Trim() + "%"));
                var dem = Doc($@"SELECT
                        SUM(CASE WHEN h.TrangThai = 1 AND CAST(h.HanXuLy AS date) < CAST(GETDATE() AS date) THEN 1 ELSE 0 END) QuaHan,
                        SUM(CASE WHEN h.TrangThai = 1 AND CAST(h.HanXuLy AS date) = CAST(GETDATE() AS date) THEN 1 ELSE 0 END) HomNay,
                        SUM(CASE WHEN h.TrangThai = 1 AND (h.HanXuLy IS NULL OR CAST(h.HanXuLy AS date) > CAST(GETDATE() AS date)) THEN 1 ELSE 0 END) SapToi,
                        SUM(CASE WHEN h.TrangThai = 1 THEN 1 ELSE 0 END) Cho
                    FROM dbo.HT_HOATDONG h WHERE h.IsDeleted = 0 AND {ai}", ("@toi", toi), ("@u", Nguoi)).FirstOrDefault();
                return Ok(new { Rows = rows, Dem = dem });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 06/12/2026 — «Mô tả tiến độ (Leader)» của dự án (RefType DUAN_TIENDO): CHỈ người chủ trì dự án (DUAN_QUANLYDUAN.NguoiChuTriId = TAIKHOAN.Id)
        // và ceo được thêm / sửa (chủ dự án yêu cầu; ceo theo dbo.fn_HT_LaCeo — admin chỉ khi cờ ADMIN_LA_CEO bật). Trả null = được phép; RefType khác không đổi gì.
        private string? KiemChuTri(string? refType, Guid? refId)
        {
            if (!string.Equals(refType?.Trim(), "DUAN_TIENDO", StringComparison.OrdinalIgnoreCase)) return null;
            if (Convert.ToBoolean(Doc("SELECT dbo.fn_HT_LaCeo(@u) AS LaCeo", ("@u", Nguoi)).FirstOrDefault()?["LaCeo"] ?? false)) return null;
            var da = Doc("SELECT TOP 1 NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @id", ("@id", refId)).FirstOrDefault();
            if (da == null) return "Không tìm thấy dự án.";
            var ct = da["NguoiChuTriId"] as Guid?;
            if (ct == null) return "Dự án chưa có người chủ trì — chọn người chủ trì trước khi cập nhật tiến độ (hoặc ceo cập nhật).";
            return ct == TaiKhoanToi() ? null : "Chỉ người chủ trì dự án (hoặc ceo) được cập nhật mô tả tiến độ.";
        }
        public BaseResponse<object> Luu(HoatDongRequest r)
        {
            try
            {
                var loai = (r.Loai ?? "GHICHU").Trim().ToUpperInvariant();
                if (!LOAI.Contains(loai)) return Loi("Loại hoạt động không hợp lệ.");
                if (string.IsNullOrWhiteSpace(r.TieuDe) && string.IsNullOrWhiteSpace(r.NoiDung)) return Loi("Nhập tiêu đề hoặc nội dung.");
                // Ghi chú không có hạn/người giao = chỉ lưu (0); còn lại là việc chờ xử lý (1)
                var trangThai = loai == "GHICHU" && r.HanXuLy == null && r.NguoiDuocGiaoId == null ? 0 : 1;
                if (r.Id == null || r.Id == Guid.Empty)
                {
                    GhiChuDan(r);
                    if (string.IsNullOrWhiteSpace(r.RefType) || r.RefId == null || r.RefId == Guid.Empty) return Loi("Thiếu bản ghi gắn hoạt động.");
                    var loiCt = KiemChuTri(r.RefType, r.RefId); if (loiCt != null) return Loi(loiCt);
                    var id = Guid.NewGuid();
                    Ghi(@"INSERT dbo.HT_HOATDONG (Id, RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao, IsDeleted)
                          VALUES (@id, @t, @ref, @rt, @ru, @l, @td, @nd, @han, @giao, @tt, GETDATE(), @u, 0)",
                        ("@id", id), ("@t", Cat(r.RefType!.ToUpperInvariant(), 30)), ("@ref", r.RefId), ("@rt", Cat(r.RefTen, 500)), ("@ru", Cat(r.RefUrl, 500)),
                        ("@l", loai), ("@td", Cat(r.TieuDe, 300)), ("@nd", r.NoiDung?.Trim()), ("@han", r.HanXuLy), ("@giao", r.NguoiDuocGiaoId), ("@tt", trangThai), ("@u", Nguoi));
                    return Ok(new { Id = id });
                }
                var cu = Doc("SELECT NguoiTao, TrangThai, RefType, RefId FROM dbo.HT_HOATDONG WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (cu == null) return Loi("Không tìm thấy hoạt động.");
                var loiCtSua = KiemChuTri(cu["RefType"]?.ToString(), cu["RefId"] as Guid?); if (loiCtSua != null) return Loi(loiCtSua);
                if (!LaQuanTri && !string.Equals(cu["NguoiTao"]?.ToString(), Nguoi, StringComparison.OrdinalIgnoreCase)) return Loi("Chỉ người tạo được sửa hoạt động này.");
                var ttCu = Convert.ToInt32(cu["TrangThai"]);
                Ghi(@"UPDATE dbo.HT_HOATDONG SET Loai = @l, TieuDe = @td, NoiDung = @nd, HanXuLy = @han, NguoiDuocGiaoId = @giao,
                         RefTen = CASE WHEN RefType = 'GHICHUDAN' AND @rt IS NOT NULL THEN @rt ELSE RefTen END,   -- 07/12: màu ghi chú dán
                         TrangThai = CASE WHEN TrangThai IN (2,3) THEN TrangThai ELSE @tt END, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id",
                    ("@id", r.Id), ("@l", loai), ("@td", Cat(r.TieuDe, 300)), ("@nd", r.NoiDung?.Trim()), ("@han", r.HanXuLy), ("@giao", r.NguoiDuocGiaoId), ("@tt", trangThai), ("@u", Nguoi), ("@rt", Cat(r.RefTen, 500)));
                return Ok(new { Id = r.Id, TrangThaiCu = ttCu });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        private BaseResponse<object> DoiTrangThai(HoatDongRequest r, int tt)
        {
            if (r.Id == null) return Loi("Thiếu hoạt động.");
            var cu = Doc("SELECT h.NguoiTao, h.NguoiDuocGiaoId, h.TrangThai FROM dbo.HT_HOATDONG h WHERE h.Id = @id AND h.IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
            if (cu == null) return Loi("Không tìm thấy hoạt động.");
            var toi = TaiKhoanToi();
            var duoc = LaQuanTri || string.Equals(cu["NguoiTao"]?.ToString(), Nguoi, StringComparison.OrdinalIgnoreCase) || (toi != null && cu["NguoiDuocGiaoId"] as Guid? == toi);
            if (!duoc) return Loi("Chỉ người tạo hoặc người được giao được cập nhật hoạt động này.");
            Ghi("UPDATE dbo.HT_HOATDONG SET TrangThai = @tt, KetQua = COALESCE(@kq, KetQua), NgayXong = GETDATE(), NguoiXong = @u, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id",
                ("@id", r.Id), ("@tt", tt), ("@kq", Cat(r.KetQua, 2000)), ("@u", Nguoi));
            return Ok(new { r.Id, TrangThai = tt });
        }
        public BaseResponse<object> Xong(HoatDongRequest r) { try { return DoiTrangThai(r, 2); } catch (Exception ex) { return Loi(ex); } }
        public BaseResponse<object> Huy(HoatDongRequest r) { try { return DoiTrangThai(r, 3); } catch (Exception ex) { return Loi(ex); } }

        public BaseResponse<object> Xoa(HoatDongRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu hoạt động.");
                var n = Ghi("UPDATE dbo.HT_HOATDONG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND IsDeleted = 0 AND (@qt = 1 OR NguoiTao = @u)",
                    ("@id", r.Id), ("@u", Nguoi), ("@qt", LaQuanTri ? 1 : 0));
                return n == 0 ? Loi("Không xóa được: không tìm thấy hoặc bạn không phải người tạo.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Danh sách tài khoản để chọn người được giao
        public BaseResponse<object> NguoiDung(HoatDongRequest r)
        {
            try
            {
                return Ok(Doc(@"SELECT Id, UserName, LTRIM(ISNULL(HoLot,'') + ' ' + ISNULL(Ten,'')) AS HoTen FROM dbo.TAIKHOAN
                                WHERE ISNULL(IsDeleted,0) = 0 AND ISNULL(IsActived,1) = 1 ORDER BY Ten, HoLot"));
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
