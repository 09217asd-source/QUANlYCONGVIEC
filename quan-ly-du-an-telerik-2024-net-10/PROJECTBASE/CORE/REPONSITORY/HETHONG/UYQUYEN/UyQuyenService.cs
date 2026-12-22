using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.Caching;

namespace REPONSITORY.HETHONG.UYQUYEN
{
    // ===== UỶ QUYỀN TÀI KHOẢN (06/12/2026) =====
    // SQL: DOCUMENTS/HeThong/uyquyen_taikhoan_06-12.sql (HT_UYQUYEN*, sp_HT_UYQUYEN_*). Thiết kế: DOCUMENTS/HeThong/UyQuyen_TaiKhoan_06-12.md
    // - Quyền hiệu lực (mình ∪ được uỷ quyền còn hạn) do TAIKHOANService.GetPhanQuyen / GetListMenu đọc sp_HT_UYQUYEN_QuyenHieuLuc / _Menu.
    // - «Làm thay»: BE/Helper/UyQuyenLamThay.cs kiểm (KiemLamThay) + ghi nhật ký (GhiNhatKy); AttributePermission dùng QuyenLamThay.
    // Mọi hàm nhận userId = người đăng nhập THẬT do controller lấy từ token — không nhận từ trình duyệt.
    public interface IUyQuyenService
    {
        UyQuyenLamThay? KiemLamThay(Guid nguoiNhanId, Guid nguoiUyQuyenId);
        List<MODELPhanQuyen> QuyenLamThay(Guid nguoiNhanId, Guid nguoiUyQuyenId);
        void GhiNhatKy(Guid? uyQuyenId, Guid thucHienId, string? thucHien, Guid lamThayChoId, string? lamThayCho, string hanhDong, string? duongDan, string? phanHe, string? ip);
        List<Dictionary<string, object?>> DanhSach(Guid userId, string loai);
        Dictionary<string, object?> ChiTiet(Guid userId, Guid id);
        Dictionary<string, object?> Luu(Guid userId, UyQuyenLuuRequest r);
        Dictionary<string, object?> ThuHoi(Guid userId, Guid id, string? lyDo);
        List<Dictionary<string, object?>> QuyenCuaToi(Guid userId);
        List<Dictionary<string, object?>> TaiKhoan(Guid userId, string? tuKhoa);
        List<Dictionary<string, object?>> NhatKy(Guid userId, Guid? uyQuyenId);
    }

    public class UyQuyenLamThay
    {
        public Guid UyQuyenId { get; set; }
        public Guid ThucHienId { get; set; }
        public string? ThucHienUser { get; set; }
        public Guid LamThayChoId { get; set; }
        public string LamThayChoUser { get; set; } = "";
        public string? LamThayChoTen { get; set; }
        public DateTime? DenNgay { get; set; }
    }

    public class UyQuyenLuuRequest
    {
        public Guid? Id { get; set; }
        public Guid NguoiNhanId { get; set; }
        public bool ToanBo { get; set; }
        public bool ChoLamThay { get; set; }
        public DateTime TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public string? LyDo { get; set; }
        public List<UyQuyenPhamVi>? PhamVi { get; set; }
    }

    public class UyQuyenPhamVi
    {
        public string c { get; set; } = "";
        public int x { get; set; }
        public int t { get; set; }
        public int u { get; set; }
        public int d { get; set; }
        public int a { get; set; }
        public int k { get; set; }
    }

    /// <summary>Lỗi nghiệp vụ trả từ SP (THROW 514xx) — thông điệp hiện cho người dùng</summary>
    public class UyQuyenException : Exception { public UyQuyenException(string m) : base(m) { } }

    [RegisterClassAsTransient]
    public class UyQuyenService : IUyQuyenService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public UyQuyenService(IEncryptDecrypt enc, IConfiguration config) { _enc = enc; _config = config; }

        private const int GIAY_NHO = 30;
        private static string KhoaLamThay(Guid nhan, Guid uq) => "uqlt:" + nhan + ":" + uq;
        private static string KhoaQuyenLamThay(Guid nhan, Guid uq) => "quyen:" + nhan + ":lt:" + uq;

        /// <summary>Xoá bộ nhớ quyền / làm thay của người nhận (gọi sau khi lưu / thu hồi) để có hiệu lực ngay ở BE</summary>
        public static void XoaNho(Guid nguoiNhanId)
        {
            var dau = new[] { "quyen:" + nguoiNhanId, "uqlt:" + nguoiNhanId };
            foreach (var k in MemoryCache.Default.Select(x => x.Key).Where(k => dau.Any(d => k.StartsWith(d, StringComparison.OrdinalIgnoreCase))).ToList())
                MemoryCache.Default.Remove(k);
        }

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }

        /// <summary>Chạy SP, trả mọi bảng kết quả. Lỗi THROW ≥ 50000 → UyQuyenException (thông điệp nghiệp vụ).</summary>
        private List<List<Dictionary<string, object?>>> Sp(string ten, params (string, object?)[] p)
        {
            try
            {
                using var cn = Mo();
                using var cmd = new SqlCommand(ten, cn) { CommandType = System.Data.CommandType.StoredProcedure, CommandTimeout = 60 };
                foreach (var (k, v) in p) cmd.Parameters.AddWithValue(k, v ?? DBNull.Value);
                using var rd = cmd.ExecuteReader();
                var kq = new List<List<Dictionary<string, object?>>>();
                do
                {
                    var bang = new List<Dictionary<string, object?>>();
                    while (rd.Read())
                    {
                        var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
                        for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                        bang.Add(d);
                    }
                    kq.Add(bang);
                } while (rd.NextResult());
                return kq;
            }
            catch (SqlException ex) when (ex.Number >= 50000)
            {
                throw new UyQuyenException(ex.Message);
            }
        }
        private List<Dictionary<string, object?>> Bang(string ten, params (string, object?)[] p) => Sp(ten, p).FirstOrDefault() ?? new();

        private static Guid? G(object? v) => v switch { Guid g => g, string s when Guid.TryParse(s, out var g) => g, _ => null };

        public UyQuyenLamThay? KiemLamThay(Guid nguoiNhanId, Guid nguoiUyQuyenId)
        {
            var khoa = KhoaLamThay(nguoiNhanId, nguoiUyQuyenId);
            if (MemoryCache.Default.Get(khoa) is Tuple<UyQuyenLamThay?> nho) return nho.Item1;
            UyQuyenLamThay? kq = null;
            try
            {
                var r = Bang("dbo.sp_HT_UYQUYEN_KiemLamThay", ("@NguoiNhanId", nguoiNhanId), ("@NguoiUyQuyenId", nguoiUyQuyenId)).FirstOrDefault();
                if (r != null && G(r["UyQuyenId"]) is Guid id)
                    kq = new UyQuyenLamThay
                    {
                        UyQuyenId = id, ThucHienId = nguoiNhanId, ThucHienUser = r["NguoiNhanUserName"]?.ToString(),
                        LamThayChoId = nguoiUyQuyenId, LamThayChoUser = r["UserName"]?.ToString() ?? "", LamThayChoTen = r["HoTen"]?.ToString(),
                        DenNgay = r["DenNgay"] as DateTime?
                    };
            }
            catch (Exception) { kq = null; }   // thiếu SP / lỗi DB → coi như không có uỷ quyền làm thay (từ chối)
            MemoryCache.Default.Set(khoa, Tuple.Create(kq), DateTimeOffset.Now.AddSeconds(GIAY_NHO));
            return kq;
        }

        public List<MODELPhanQuyen> QuyenLamThay(Guid nguoiNhanId, Guid nguoiUyQuyenId)
        {
            var khoa = KhoaQuyenLamThay(nguoiNhanId, nguoiUyQuyenId);
            if (MemoryCache.Default.Get(khoa) is List<MODELPhanQuyen> nho) return nho.ToList();
            var ds = Bang("dbo.sp_HT_UYQUYEN_QuyenHieuLuc", ("@UserId", nguoiNhanId), ("@LamThayChoId", nguoiUyQuyenId))
                .Select(r => new MODELPhanQuyen
                {
                    ControllerName = r["ControllerName"]?.ToString() ?? "",
                    IsXem = r["IsXem"] is true, IsThem = r["IsThem"] is true, IsCapNhat = r["IsCapNhat"] is true,
                    IsXoa = r["IsXoa"] is true, IsDuyet = r["IsDuyet"] is true, IsThongKe = r["IsThongKe"] is true
                }).ToList();
            MemoryCache.Default.Set(khoa, ds.ToList(), DateTimeOffset.Now.AddSeconds(GIAY_NHO));
            return ds;
        }

        public void GhiNhatKy(Guid? uyQuyenId, Guid thucHienId, string? thucHien, Guid lamThayChoId, string? lamThayCho, string hanhDong, string? duongDan, string? phanHe, string? ip)
        {
            try
            {
                Sp("dbo.sp_HT_UYQUYEN_NhatKy_Ghi", ("@UyQuyenId", uyQuyenId), ("@NguoiThucHienId", thucHienId), ("@NguoiThucHien", thucHien),
                   ("@LamThayChoId", lamThayChoId), ("@LamThayCho", lamThayCho), ("@HanhDong", hanhDong), ("@DuongDan", duongDan), ("@PhanHe", phanHe), ("@IP", ip));
            }
            catch (Exception) { /* ghi nhật ký lỗi không chặn thao tác; thao tác vẫn có nhật ký chung của hệ thống */ }
        }

        public List<Dictionary<string, object?>> DanhSach(Guid userId, string loai)
        {
            loai = (loai ?? "").ToUpperInvariant();
            if (loai is not ("CAP" or "NHAN" or "TATCA")) loai = "CAP";
            return Bang("dbo.sp_HT_UYQUYEN_DanhSach", ("@UserId", userId), ("@Loai", loai));
        }

        public Dictionary<string, object?> ChiTiet(Guid userId, Guid id)
        {
            var kq = Sp("dbo.sp_HT_UYQUYEN_ChiTiet", ("@UserId", userId), ("@Id", id));
            return new Dictionary<string, object?> { ["PhamVi"] = kq.ElementAtOrDefault(0) ?? new(), ["LichSu"] = kq.ElementAtOrDefault(1) ?? new() };
        }

        public Dictionary<string, object?> Luu(Guid userId, UyQuyenLuuRequest r)
        {
            var pv = r.ToanBo ? null : Newtonsoft.Json.JsonConvert.SerializeObject(r.PhamVi ?? new());
            var kq = Bang("dbo.sp_HT_UYQUYEN_Luu", ("@UserId", userId), ("@Id", r.Id), ("@NguoiNhanId", r.NguoiNhanId), ("@ToanBo", r.ToanBo),
                          ("@ChoLamThay", r.ChoLamThay), ("@TuNgay", r.TuNgay.Date), ("@DenNgay", r.DenNgay?.Date), ("@LyDo", r.LyDo), ("@PhamVi", pv)).FirstOrDefault()
                     ?? throw new UyQuyenException("Không lưu được uỷ quyền.");
            XoaNho(r.NguoiNhanId);
            return kq;
        }

        public Dictionary<string, object?> ThuHoi(Guid userId, Guid id, string? lyDo)
        {
            var kq = Bang("dbo.sp_HT_UYQUYEN_ThuHoi", ("@UserId", userId), ("@Id", id), ("@LyDo", lyDo)).FirstOrDefault()
                     ?? throw new UyQuyenException("Không thu hồi được uỷ quyền.");
            // Người nhận mất quyền ngay ở BE (không chờ hết bộ nhớ 30–60 giây)
            if (G(kq.GetValueOrDefault("NguoiNhanId")) is Guid nid) XoaNho(nid);
            return kq;
        }

        public List<Dictionary<string, object?>> QuyenCuaToi(Guid userId) => Bang("dbo.sp_HT_UYQUYEN_QuyenCuaToi", ("@UserId", userId));
        public List<Dictionary<string, object?>> TaiKhoan(Guid userId, string? tuKhoa) => Bang("dbo.sp_HT_UYQUYEN_TaiKhoan", ("@UserId", userId), ("@TuKhoa", tuKhoa));
        public List<Dictionary<string, object?>> NhatKy(Guid userId, Guid? uyQuyenId) => Bang("dbo.sp_HT_UYQUYEN_NhatKy_DanhSach", ("@UserId", userId), ("@UyQuyenId", uyQuyenId), ("@Top", 500));
    }
}
