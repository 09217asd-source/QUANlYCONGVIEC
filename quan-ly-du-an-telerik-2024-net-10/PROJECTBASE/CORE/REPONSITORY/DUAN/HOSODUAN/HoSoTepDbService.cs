using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS.DUAN.HOSODUAN.Dtos;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;

namespace REPONSITORY.DUAN.HOSODUAN
{
    // 05/12/2026 — Hồ sơ chung › «Tất cả tệp»: các nguồn tệp KHÔNG nằm trên đĩa máy chủ (lưu varbinary trong DB hoặc liên kết Google Drive).
    //   KHO     HT_TAILIEU (Kho tài liệu)       — phạm vi thư mục gốc: CONGTY · PHONGBAN (cùng phòng ban) · RIENG (người tạo); admin/ceo xem tất cả (như KhoTaiLieuService)
    //   KTDK    KT_DINHKEM (đính kèm dùng chung) — quyền theo RefType (kế toán, lương, dự án, tiến độ, kế hoạch, hồ sơ quyết toán)
    //   QDNS    HR_QUYETDINH_NHANSU_DINHKEM      — quyền «Thông tin nhân sự»
    //   CHITRA  HR_LUONG_TEPCHITRA (chứng từ lương đã chi trả, liên kết Drive) — quyền lương
    // Liệt kê KHÔNG nạp nội dung tệp. Tải (Tai) kiểm lại đúng quyền như khi liệt kê. Chỉ đọc — không ghi DB.
    public interface IHoSoTepDbService
    {
        List<MODELTepMuc> DanhSach(Func<string, bool> xem, Guid? duAnId, bool toanBo);
        /// <summary>06/12/2026: số tệp KT_DINHKEM theo RefId (một RefType) — cộng vào số 📎 trên lưới (vd Đề xuất mua hàng lưu tệp RefType DXMH)</summary>
        Dictionary<string, int> DemKt(string refType, List<Guid> ids, Func<string, bool> xem);
        (string TenFile, string LoaiFile, byte[] NoiDung)? Tai(string nguon, Guid id, Func<string, bool> xem);
        // 05/12/2026 — gắn một tệp vào nhiều đối tượng (bảng HT_HOSO_LIENKET + view vw_HT_HOSO_TEP + sp_HT_HoSoChung_* — phase33, DEV; PROD chờ duyệt)
        bool CoLienKet();
        List<MODELTepMuc> LienKetCua(Func<string, bool> xem, Guid? duAnId, Guid? congViecId);
        Dictionary<Guid, string> GanVaoTheoTep();
        List<Dictionary<string, object?>> TimDoiTuong(string loai, string? tuKhoa);
        object Gan(TepGanRequest r, Func<string, bool> xem);
        object BoGan(Guid id);
        List<Dictionary<string, object?>> LienKetTep(Guid tepId);
        /// <summary>06/12: lịch sử chia sẻ đã thu hồi của một tệp (ai chia sẻ cho ai, ai thu hồi, khi nào)</summary>
        List<Dictionary<string, object?>> LichSuChiaSe(Guid tepId);
        /// <summary>06/12: danh sách mọi lượt chia sẻ còn hiệu lực (xuất Excel kiểm soát)</summary>
        List<Dictionary<string, object?>> DsChiaSe();
        /// <summary>06/12: ghi lượt người được chia sẻ XEM / TẢI tệp (DUAN_THONGBAO_NHACVIEC LoaiNhac XEMTEP, không hiện chuông) — người chia sẻ biết ai đã xem</summary>
        int GhiXem(Guid tepId, string kieu);
        /// <summary>06/12: nhắc người nhận (người dùng / thành viên phòng ban) CHƯA xem tệp của một lượt chia sẻ — mỗi người tối đa một lần / ngày</summary>
        object NhacXem(Guid lienKetId);
        // 05/12/2026 — hồ sơ mẫu (liên kết MAU_DUAN / MAU_LOAIDA / MAU_GIAIDOAN): duAnId = mẫu áp cho dự án đó; null = mọi mẫu (Hồ sơ chung)
        List<MODELTepMuc> HoSoMau(Guid? duAnId, Guid? congViecId = null);
        // 05/12/2026 — quyền hồ sơ dùng chung: ceo + người ceo uỷ quyền (HT_CAUHINH_CHUNG «HOSO_UYQUYEN») xem / xoá toàn bộ; người khác: tệp của mình + được chia sẻ
        bool DacQuyen();
        /// <summary>06/12/2026 — Chỉnh sửa tệp (nắn ảnh / PDF): quản trị, CEO / người được uỷ quyền hồ sơ, hoặc người tạo bản ghi chứa tệp (vw_HT_HOSO_TEP.NguoiTao) theo đường dẫn tệp trên máy chủ BE.</summary>
        bool SuaDuocTepDuongDan(string duong);
        /// <summary>05/12/2026: quyền CHIA SẺ tệp cho người dùng / phòng ban là của CEO — người dùng chỉ chia sẻ (tệp của mình) khi CEO cho phép (HOSO_UYQUYEN.ChiaSe); người được uỷ quyền toàn bộ (NguoiDung) chia sẻ mọi tệp</summary>
        bool DuocChiaSe();
        HashSet<Guid> TepDuocChiaSe();
        HashSet<Guid> TepChiXem();
        Dictionary<Guid, string> NguoiChiaSeChoToi();
        /// <summary>06/12: lúc tệp được chia sẻ cho tôi gần nhất (điền khi gọi NguoiChiaSeChoToi) — FE đánh dấu «Mới»</summary>
        Dictionary<Guid, DateTime> LucChiaSeChoToi { get; }
        /// <summary>06/12: lúc tôi mở xem / tải tệp được chia sẻ gần nhất (điền cùng NguoiChiaSeChoToi) — FE: «Mới» = chưa mở xem</summary>
        Dictionary<Guid, DateTime> LucToiDaXem { get; }
        bool ChiDuocXem(Guid tepId);
        // 05/12/2026 — phase33e: dự án nhiều loại (loại chính DUAN_QUANLYDUAN.LoaiDuAnId + loại bổ sung DUAN_QUANLYDUAN_LOAIDUAN)
        List<Dictionary<string, object?>> LoaiDuAn(Guid duAnId);
        List<Dictionary<string, object?>> LuuLoaiDuAn(Guid duAnId, List<Guid>? loai);
        HashSet<Guid> TepDaXoa();
        List<MODELTepMuc> ThungRac(Func<string, bool> xem, Guid? duAnId);
        object Xoa(TepGanRequest r, Func<string, bool> xem);
        object PhucHoi(Guid lienKetId);
        /// <summary>06/12/2026: CHỈ tài khoản «ceo» — huỷ tệp VĨNH VIỄN (xoá dòng gốc + tệp vật lý + liên kết/chia sẻ/lượt xem/nhật ký xoá), không lưu lịch sử, không phục hồi được.
        /// Trả { Dat, Loi, TepFE } — TepFE: đường tệp nằm ở wwwroot của FE (uploads/…) để FE tự xoá.</summary>
        object XoaVinhVien(TepGanRequest r);
        // 06/12/2026 — phục hồi ngay ở MÀN GỐC (khối đính kèm chung UploadFileBase): tệp đã xoá của 1 chứng từ + phục hồi (CEO/uỷ quyền hoặc chính người xoá)
        List<Dictionary<string, object?>> TepDaXoaTheo(Guid chungTuId);
        object PhucHoiTaiManGoc(Guid id);
        // 05/12/2026 — phiên bản biểu mẫu nghiệp vụ (bảng NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN — phase33c; chưa có bảng → không lưu phiên bản)
        bool CoPhienBan();
        int BmPhienBanTiep(Guid bieuMauId);
        void BmGhiPhienBan(Guid bieuMauId, int phienBan, string? tenFile, string? moRong, double? doLon, string url, string? tenBieuMau, string? lyDo);
        Dictionary<Guid, int> BmSoBanCu();
        List<Dictionary<string, object?>> BmPhienBan(Guid bieuMauId);
    }

    [RegisterClassAsTransient]
    public class HoSoTepDbService : IHoSoTepDbService
    {
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public HoSoTepDbService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();
        private bool LaQuanTri => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(_ctx.HttpContext);   // 12/12/2026: trước Nguoi is "admin" or "ceo" — nay + người có «Toàn quyền như admin»
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var l = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); l.Add(d); }
            return l;
        }
        // ===== Phiên bản biểu mẫu (phase33c) =====
        public bool CoPhienBan() { try { return Doc("SELECT CASE WHEN OBJECT_ID('dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN','U') IS NOT NULL THEN 1 ELSE 0 END Co").First()["Co"] is int c && c == 1; } catch (Exception) { return false; } }
        public int BmPhienBanTiep(Guid bieuMauId) => Convert.ToInt32(Doc("SELECT ISNULL(MAX(PhienBan), 0) + 1 N FROM dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN WHERE BieuMauId = @b", ("@b", bieuMauId)).First()["N"]);
        public void BmGhiPhienBan(Guid bieuMauId, int phienBan, string? tenFile, string? moRong, double? doLon, string url, string? tenBieuMau, string? lyDo)
            => Doc(@"INSERT dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN (BieuMauId, PhienBan, TenFile, TenMoRong, DoLon, Url, TenBieuMau, LyDo, NguoiTao)
                     VALUES (@b, @p, @t, @m, @d, @u, @tb, @l, @n); SELECT 1 X",
                   ("@b", bieuMauId), ("@p", phienBan), ("@t", tenFile), ("@m", moRong), ("@d", doLon), ("@u", url), ("@tb", tenBieuMau), ("@l", lyDo), ("@n", Nguoi));
        public Dictionary<Guid, int> BmSoBanCu()
        {
            try { return Doc("SELECT BieuMauId, COUNT(*) N FROM dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN GROUP BY BieuMauId").ToDictionary(r => G(r, "BieuMauId")!.Value, r => Convert.ToInt32(r["N"])); }
            catch (Exception ex) when (ChuaCoBang(ex)) { return new(); }
        }
        public List<Dictionary<string, object?>> BmPhienBan(Guid bieuMauId)
        {
            try { return Doc(@"SELECT Id, PhienBan, TenFile, TenMoRong, DoLon, Url, TenBieuMau, LyDo, NgayTao, NguoiTao FROM dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN
                               WHERE BieuMauId = @b ORDER BY PhienBan DESC", ("@b", bieuMauId)); }
            catch (Exception ex) when (ChuaCoBang(ex)) { return new(); }
        }
        private static string? S(Dictionary<string, object?> r, string k) => r.TryGetValue(k, out var v) ? v?.ToString() : null;
        private static Guid? G(Dictionary<string, object?> r, string k) => r.TryGetValue(k, out var v) && v is Guid g ? g : null;
        private static DateTime? D(Dictionary<string, object?> r, string k) => r.TryGetValue(k, out var v) && v is DateTime d ? d : null;
        private static double L(Dictionary<string, object?> r, string k) => r.TryGetValue(k, out var v) && v != null ? Convert.ToDouble(v) : 0;

        // Kho tài liệu: điều kiện xem thư mục (alias t) — giống KhoTaiLieuService.DK_XEM
        private const string DK_KHO = "(@qt = 1 OR t.PhamVi = 'CONGTY' OR (t.PhamVi = 'PHONGBAN' AND t.PhongBanId = @pb) OR (t.PhamVi = 'RIENG' AND t.NguoiTao = @u))";
        private (string, object?)[] PKho()
        {
            var pb = Doc("SELECT TOP 1 PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted,0) = 0", ("@u", Nguoi)).FirstOrDefault()?["PhongBanId"] as Guid?;
            return new (string, object?)[] { ("@qt", LaQuanTri ? 1 : 0), ("@pb", pb), ("@u", Nguoi) };
        }

        // Quyền xem đính kèm dùng chung theo loại chứng từ + màn gốc để mở
        private static readonly string[] Q_LUONG = { "payrollcontroller", "bangluongchinhlycontroller", "nguoiduyetluongcontroller" };
        private static (string[] Quyen, string Ten, string Mo) LoaiKt(string? t) => (t ?? "").ToUpperInvariant() switch
        {
            "QTBL" or "MAULUONG" => (Q_LUONG, t == "QTBL" ? "Quá trình bậc lương" : "Mẫu lương", "/Luong/SoLuong"),
            "HDDA" => (new[] { "quanlyduancontroller" }, "Hợp đồng dự án", "/QuanLyDuAn/Index"),
            "KHNL" => (new[] { "quanlyduancontroller" }, "Báo giá / hợp đồng thuê (kế hoạch thực hiện)", "/QuanLyDuAn/Index"),   // 16/12/2026
            "HDLD" => (new[] { "thongtinnhansucontroller" }, "Hợp đồng lao động", "/ThongTinNhanSu/Index"),   // 06/12/2026
            "PLHD" => (new[] { "thongtinnhansucontroller" }, "Phụ lục hợp đồng", "/ThongTinNhanSu/PhuLucHopDong"),   // 06/12/2026
            "KTKL" => (new[] { "khenthuongkyluatcontroller" }, "Quyết định khen thưởng / kỷ luật", "/KhenThuongKyLuat/Index"),   // 06/12/2026
            "QDDT" => (new[] { "quyetdinhdaotaoboiduongcontroller" }, "Quyết định đào tạo bồi dưỡng", "/QuyetDinhDaoTaoBoiDuong/Index"),   // 06/12/2026
            "HSQT" => (new[] { "hosoduancontroller" }, "Hồ sơ quyết toán", "/HoSoDuAn/QuyetToan"),
            "BCTD" => (new[] { "tiendoduancontroller" }, "Báo cáo tiến độ", "/TienDoDuAn/Index"),
            "KBT" => (new[] { "kehoachcontroller" }, "Kịch bản test", "/KeHoach/Index"),
            "BMKEM" => (new[] { "hosomaucontroller", "hosoduancontroller", "cayhosoduancontroller" }, "Tệp kèm biểu mẫu", "/TheoDoiDuAn/Index#ho-so-mau"),   // 05/12: tệp bổ sung của giấy tờ trong hồ sơ mẫu
            _ => (new[] { "ketoancontroller" }, "Chứng từ kế toán", "/KeToan/Index")
        };
        private static readonly Dictionary<string, string> TEN_CHITRA = new(StringComparer.OrdinalIgnoreCase)
        { ["LUONG_NV"] = "Lương nhân viên", ["THOIVU"] = "Thời vụ", ["CK_CTV"] = "Chuyển khoản CTV", ["BHXH"] = "BHXH", ["SAOKE"] = "Sao kê", ["CHIPHI"] = "Chi phí", ["CHAMCONG"] = "Chấm công", ["HOSO_NS"] = "Hồ sơ nhân sự" };

        private static string MoRong(string? ten) { var e = System.IO.Path.GetExtension(ten ?? "").ToLowerInvariant(); return e; }
        private static string TenKhongDuoi(string? ten) { var t = (ten ?? "").Trim(); var e = MoRong(t); return e.Length > 0 && t.EndsWith(e, StringComparison.OrdinalIgnoreCase) ? t[..^e.Length] : t; }
        private static MODELTepMuc Tep(string nguon, Guid id, string? tenFile, double doLon, string? thuoc, DateTime? ngay, string? nguoi, Guid? doiTuong, Guid? duAn, string moUrl) => new()
        {
            Id = id, Ten = TenKhongDuoi(tenFile), MoRong = MoRong(tenFile), DoLon = doLon, Url = "db/" + nguon + "/" + id, Nguon = nguon, Thuoc = thuoc,
            Ngay = ngay, Nguoi = nguoi, ChuSoHuu = nguoi, DoiTuongId = doiTuong, DuAnId = duAn, Goc = "DB", MoUrl = moUrl
        };

        public Dictionary<string, int> DemKt(string refType, List<Guid> ids, Func<string, bool> xem)
        {
            var kq = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
            ids = (ids ?? new()).Where(x => x != Guid.Empty).Distinct().Take(500).ToList();
            if (ids.Count == 0 || !LoaiKt(refType).Quyen.Any(xem)) return kq;
            try
            {
                var ts = ids.Select((g, i) => ("@i" + i, (object?)g)).ToList(); ts.Add(("@t", refType));
                foreach (var r in Doc("SELECT RefId, COUNT(*) N FROM dbo.KT_DINHKEM WHERE IsDeleted = 0 AND RefType = @t AND RefId IN (" + string.Join(",", ts.Take(ids.Count).Select(x => x.Item1)) + ") GROUP BY RefId", ts.ToArray()))
                    if (r["RefId"] is Guid g) kq[g.ToString()] = Convert.ToInt32(r["N"]);
            }
            catch { }
            return kq;
        }

        public List<MODELTepMuc> DanhSach(Func<string, bool> xem, Guid? duAnId, bool toanBo)
        {
            var ds = new List<MODELTepMuc>();
            void Thu(Action a) { try { a(); } catch (Exception) { /* một nguồn lỗi không làm mất nguồn khác */ } }
            // Chứng từ lương đã chi trả (liên kết Drive) — có DuAnId nên hiện cả khi xem theo dự án
            if (Q_LUONG.Any(xem)) Thu(() =>
            {
                foreach (var r in Doc(@"SELECT c.Id, c.Loai, c.Nam, c.Thang, c.ThangDen, c.DuAnId, c.TenFile, c.KieuTep, c.DriveId, c.KichThuoc, c.NgayTao, c.NguoiTao,
                                               CASE WHEN ISNULL(d.MaDuAn, '') = '' THEN d.TenDuAn ELSE d.MaDuAn + N' — ' + d.TenDuAn END TenDuAn
                                        FROM dbo.HR_LUONG_TEPCHITRA c LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                                        WHERE c.IsDeleted = 0 AND (@tb = 1 OR c.DuAnId = @da)", ("@tb", toanBo && duAnId == null ? 1 : 0), ("@da", duAnId)))
                {
                    var drive = S(r, "DriveId"); var kieu = (S(r, "KieuTep") ?? "").ToLowerInvariant(); var co = !string.IsNullOrWhiteSpace(drive);
                    var t = Tep("CHITRA", G(r, "Id")!.Value, S(r, "TenFile"), L(r, "KichThuoc"),
                        string.Join(", ", new[] { TEN_CHITRA.TryGetValue(S(r, "Loai") ?? "", out var tl) ? tl : S(r, "Loai"), S(r, "Thang") == null ? null : "T" + S(r, "Thang") + (S(r, "ThangDen") != null ? "–T" + S(r, "ThangDen") : "") + "/" + S(r, "Nam") }.Where(x => !string.IsNullOrWhiteSpace(x))),
                        D(r, "NgayTao"), S(r, "NguoiTao"), null, G(r, "DuAnId"), "/Luong/SoLuong");
                    t.TenDuAn = S(r, "TenDuAn");
                    if (co)
                    {   // tệp trên Drive: mở bằng liên kết Drive (giống sb-soluong.js urlTep)
                        t.Goc = "LINK";
                        t.Url = kieu == "thumuc" ? "https://drive.google.com/drive/folders/" + drive : kieu == "gsheet" ? "https://docs.google.com/spreadsheets/d/" + drive + "/edit" : "https://drive.google.com/file/d/" + drive + "/view";
                        if (t.MoRong == "" && kieu is "xlsx" or "pdf" or "docx") t.MoRong = "." + kieu;
                    }
                    ds.Add(t);
                }
            });
            if (!(toanBo && duAnId == null)) return ds;   // các nguồn dưới không gắn dự án → chỉ ở chế độ toàn hệ thống

            Thu(() =>
            {
                // thư mục con lưu sẵn PhamVi/PhongBanId kế thừa từ thư mục gốc (KhoTaiLieuService.ThuMucLuu) → xét trực tiếp thư mục chứa tệp
                foreach (var r in Doc($@"SELECT f.Id, f.TenFile, f.KichThuoc, f.MoTa, f.NgayTao, f.NguoiTao, t.Ten TenThuMuc
                                         FROM dbo.HT_TAILIEU f JOIN dbo.HT_TAILIEU_THUMUC t ON t.Id = f.ThuMucId
                                         WHERE f.IsDeleted = 0 AND f.LaBanMoi = 1 AND t.IsDeleted = 0 AND {DK_KHO}", PKho()))
                    ds.Add(Tep("KHO", G(r, "Id")!.Value, S(r, "TenFile"), L(r, "KichThuoc"), string.Join(", ", new[] { S(r, "TenThuMuc"), S(r, "MoTa") }.Where(x => !string.IsNullOrWhiteSpace(x))), D(r, "NgayTao"), S(r, "NguoiTao"), null, null, "/Home/TaiLieu"));
            });
            Thu(() =>
            {
                foreach (var r in Doc("SELECT Id, RefType, RefId, TenFile, KichThuoc, GhiChu, NgayTao, NguoiTao FROM dbo.KT_DINHKEM WHERE IsDeleted = 0"))
                {
                    var lk = LoaiKt(S(r, "RefType")); if (!lk.Quyen.Any(xem)) continue;
                    ds.Add(Tep("KTDK", G(r, "Id")!.Value, S(r, "TenFile"), L(r, "KichThuoc"), string.Join(", ", new[] { lk.Ten, S(r, "GhiChu") }.Where(x => !string.IsNullOrWhiteSpace(x))), D(r, "NgayTao"), S(r, "NguoiTao"), G(r, "RefId"), null, lk.Mo));
                }
            });
            if (xem("thongtinnhansucontroller")) Thu(() =>
            {
                foreach (var r in Doc(@"SELECT f.Id, f.TenFile, f.KichThuoc, f.NgayTao, f.NguoiTao, q.SoQuyetDinh, q.NhanSuId, n.HoTen
                                        FROM dbo.HR_QUYETDINH_NHANSU_DINHKEM f JOIN dbo.HR_QUYETDINH_NHANSU q ON q.Id = f.QuyetDinhId AND q.IsDeleted = 0
                                        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = q.NhanSuId WHERE f.IsDeleted = 0"))
                    ds.Add(Tep("QDNS", G(r, "Id")!.Value, S(r, "TenFile"), L(r, "KichThuoc"), string.Join(", ", new[] { S(r, "SoQuyetDinh"), S(r, "HoTen") }.Where(x => !string.IsNullOrWhiteSpace(x))), D(r, "NgayTao"), S(r, "NguoiTao"), G(r, "NhanSuId"), null, "/ThongTinNhanSu/Index"));
            });
            return ds;
        }

        // ===== Gắn tệp vào nhiều đối tượng (phase33) =====
        // mã nguồn trong view vw_HT_HOSO_TEP → (mã nguồn của sbTep, quyền xem màn gốc)
        private static readonly string[] Q_VIEC = { "quanlycongvieccontroller", "trangthaicongvieccontroller" };
        private static (string Ma, string[] Quyen) Nguon(string? n) => (n ?? "").ToUpperInvariant() switch
        {
            "VIEC" or "VIECCT" => ("VIEC", Q_VIEC),
            "LOI" => ("LOI", Q_VIEC),
            "YEUCAU" => ("YEUCAU", new[] { "quanlycongvieccontroller", "noidungyeucaucontroller" }),
            "HOSO" => ("HOSO", new[] { "hosoduancontroller", "theodoiduancontroller" }),
            "VANBAN" => ("VANBAN", new[] { "quanlyvanbandencontroller", "quanlyvanbandicontroller", "quanlyvanbancontroller" }),
            "CPCAY" or "CPTUCHI" => ("CHIPHI", new[] { "cayduancontroller", "chiphiduancontroller" }),
            "CPTHUCTE" => ("CHIPHI", new[] { "ghinhanchiphithucteduancontroller" }),
            "CHI" => ("PHIEUCHI", new[] { "quanlychicontroller" }),
            "THU" => ("PHIEUTHU", new[] { "quanlythucontroller" }),
            "TAMUNG" => ("TAMUNG", new[] { "quanlytamungcontroller" }),
            "TTTU" or "TTTUCT" => ("TTTAMUNG", new[] { "quanlythanhtoantamungcontroller" }),
            "DNTT" or "DNTTCT" => ("DENGHI", new[] { "quanlydenghithanhtoancontroller" }),
            "CHUNGTU" => ("CHUNGTU", new[] { "quanlychungtucontroller" }),
            "TAISAN" or "TAISANCG" or "TAISANXL" => ("TAISAN", new[] { "thongtintaisancontroller", "taisandangquanlycontroller", "taisancanxulycontroller" }),
            "CHAMCONG" => ("CHAMCONG", new[] { "quanlychamcongcontroller", "chamcongtaihientruongcontroller" }),
            "BAOCAOCT" => ("BAOCAO", new[] { "baocaocongtaccontroller", "dangkylichcongtaccontroller" }),
            "DEXUAT" => ("DEXUAT", new[] { "dexuatmuahangcontroller", "quanlychicontroller" }),
            "THONGBAO" => ("THONGBAO", new[] { "thongbaocontroller" }),
            "KTHD" => ("KTDK", new[] { "quanlyduancontroller" }),
            "KTLUONG" => ("KTDK", Q_LUONG),
            "KT" => ("KTDK", new[] { "ketoancontroller" }),
            "KHO" => ("KHO", Array.Empty<string>()),   // kho tài liệu: phạm vi thư mục (view có PhamVi) — xét riêng
            "QDNS" or "CCCD" => (n!.ToUpperInvariant(), new[] { "thongtinnhansucontroller" }),
            "LUONGCT" => ("CHITRA", Q_LUONG),
            "DAUTHAU" => ("DAUTHAU", new[] { "quanlyduancontroller" }),
            "BIEUMAU" => ("BIEUMAU", new[] { "hosomaucontroller", "hosoduancontroller" }),   // phase33b: biểu mẫu nghiệp vụ (luôn là hồ sơ mẫu)
            _ => (n ?? "", new[] { "hosoduancontroller" })
        };
        // mã nguồn của sbTep → các mã nguồn có thể có trong view (để gắn đúng dòng)
        private static readonly Dictionary<string, string[]> NGUON_VIEW = new(StringComparer.OrdinalIgnoreCase)
        {
            ["VIEC"] = new[] { "VIEC", "VIECCT" }, ["LOI"] = new[] { "LOI" }, ["YEUCAU"] = new[] { "YEUCAU" }, ["HOSO"] = new[] { "HOSO" }, ["VANBAN"] = new[] { "VANBAN" },
            ["CHIPHI"] = new[] { "CPCAY", "CPTUCHI", "CPTHUCTE" }, ["PHIEUCHI"] = new[] { "CHI" }, ["PHIEUTHU"] = new[] { "THU" }, ["TAMUNG"] = new[] { "TAMUNG" },
            ["TTTAMUNG"] = new[] { "TTTU", "TTTUCT" }, ["DENGHI"] = new[] { "DNTT", "DNTTCT" }, ["CHUNGTU"] = new[] { "CHUNGTU" }, ["TAISAN"] = new[] { "TAISAN", "TAISANCG", "TAISANXL" },
            ["CHAMCONG"] = new[] { "CHAMCONG" }, ["BAOCAO"] = new[] { "BAOCAOCT" }, ["DEXUAT"] = new[] { "DEXUAT" }, ["THONGBAO"] = new[] { "THONGBAO" },
            ["KTDK"] = new[] { "KT", "KTHD", "KTLUONG" }, ["KHO"] = new[] { "KHO" }, ["QDNS"] = new[] { "QDNS" }, ["CCCD"] = new[] { "CCCD" }, ["CHITRA"] = new[] { "LUONGCT" }, ["BIEUMAU"] = new[] { "BIEUMAU" }
        };
        private static bool ChuaCoBang(Exception ex) => ex is SqlException s && (s.Number == 208 || s.Number == 2812);   // PROD chưa chạy phase33
        // 05/12/2026 — thời hạn chia sẻ (phase33d: cột HetHan, NULL = vĩnh viễn). Chưa có cột → mọi chia sẻ vĩnh viễn như cũ.
        private bool? _coHetHan;
        private bool CoHetHan() { if (_coHetHan == null) { try { _coHetHan = Doc("SELECT CASE WHEN COL_LENGTH('dbo.HT_HOSO_LIENKET','HetHan') IS NULL THEN 0 ELSE 1 END Co").First()["Co"] is int c && c == 1; } catch (Exception) { _coHetHan = false; } } return _coHetHan.Value; }
        private bool? _coChep;
        // phase33e — đã có fn_DUAN_CacLoaiDuAn (PROD chưa chạy → giữ cách cũ: chỉ loại chính)
        private bool? _coNhieuLoai;
        private bool CoNhieuLoai() { if (_coNhieuLoai == null) { try { _coNhieuLoai = Doc("SELECT CASE WHEN OBJECT_ID('dbo.fn_DUAN_CacLoaiDuAn') IS NULL THEN 0 ELSE 1 END Co").First()["Co"] is int c && c == 1; } catch (Exception) { _coNhieuLoai = false; } } return _coNhieuLoai.Value; }
        /// <summary>điều kiện «tên loại hồ sơ của biểu mẫu khớp loại của dự án @da» — mọi loại (phase33e) hoặc chỉ loại chính</summary>
        private string KhopLoaiBieuMau(string cot) => CoNhieuLoai()
            ? "EXISTS (SELECT 1 FROM dbo.fn_DUAN_CacLoaiDuAn(@da) f WHERE " + cot + " COLLATE Vietnamese_CI_AI LIKE N'%' + f.TenGoi + N'%' COLLATE Vietnamese_CI_AI)"
            : cot + " COLLATE Vietnamese_CI_AI LIKE N'%' + (SELECT TOP 1 ld.TenGoi FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId WHERE d.Id = @da) + N'%' COLLATE Vietnamese_CI_AI";
        public List<Dictionary<string, object?>> LoaiDuAn(Guid duAnId)
        {
            if (!CoNhieuLoai()) return Doc(@"SELECT ld.Id, ld.Ma, ld.TenGoi, CASE WHEN d.LoaiDuAnId = ld.Id THEN 1 ELSE 0 END LaChinh, 0 LaBoSung, 0 CoNhieuLoai FROM dbo.DM_LOAIDUAN ld
                                             OUTER APPLY (SELECT TOP 1 LoaiDuAnId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da) d WHERE ISNULL(ld.IsDeleted, 0) = 0 ORDER BY ld.TenGoi", ("@da", duAnId));
            var ds = Doc("EXEC dbo.sp_DUAN_LoaiDuAn_Doc @DuAnId = @da", ("@da", duAnId)); foreach (var r in ds) r["CoNhieuLoai"] = 1; return ds;
        }
        public List<Dictionary<string, object?>> LuuLoaiDuAn(Guid duAnId, List<Guid>? loai)
        {
            if (!CoNhieuLoai()) throw new Exception("Máy chủ chưa bật «nhiều loại dự án» (chờ chạy phase33e).");
            return Doc("EXEC dbo.sp_DUAN_LoaiDuAn_Luu @DuAnId = @da, @Ds = @ds, @NguoiTao = @n", ("@da", duAnId), ("@ds", string.Join(",", (loai ?? new List<Guid>()).Distinct())), ("@n", Nguoi));
        }
        private bool CoSaoChep() { if (_coChep == null) { try { _coChep = Doc("SELECT CASE WHEN COL_LENGTH('dbo.HT_HOSO_LIENKET','ChoSaoChep') IS NULL THEN 0 ELSE 1 END Co").First()["Co"] is int c && c == 1; } catch (Exception) { _coChep = false; } } return _coChep.Value; }
        private string ConHan(string a) => CoHetHan() ? $" AND ({a}.HetHan IS NULL OR {a}.HetHan >= CAST(GETDATE() AS date))" : "";
        public bool CoLienKet() { try { return Doc("SELECT CASE WHEN OBJECT_ID('dbo.HT_HOSO_LIENKET','U') IS NOT NULL AND OBJECT_ID('dbo.sp_HT_HoSoChung_GanLienKet','P') IS NOT NULL THEN 1 ELSE 0 END Co").First()["Co"] is int c && c == 1; } catch (Exception) { return false; } }

        public List<MODELTepMuc> LienKetCua(Func<string, bool> xem, Guid? duAnId, Guid? congViecId)
        {
            var ds = new List<MODELTepMuc>();
            if (duAnId == null && congViecId == null) return ds;
            List<Dictionary<string, object?>> rows;
            try
            {
                rows = Doc(@"SELECT l.Id LienKetId, l.Nguon, l.TepId, l.DoiTuongLoai TLoai, l.DoiTuongTen TTen, l.GhiChu, l.NgayTao, l.NguoiTao,
                                    v.TenFile, v.MoRong, v.DoLon, v.Url, v.KieuLuu, v.DoiTuongLoai GLoai, v.DoiTuongId GId, v.DoiTuongTen GTen, v.DuAnId GDuAn, v.PhamVi, v.PhamViPhongBanId, v.NguoiTao GNguoiTao,
                                    CASE WHEN l.Nguon = 'BIEUMAU' OR v.DoiTuongLoai = 'KT_BMKEM' OR EXISTS (SELECT 1 FROM dbo.HT_HOSO_LIENKET m WHERE m.IsDeleted = 0 AND m.Nguon = l.Nguon AND m.TepId = l.TepId AND m.DoiTuongLoai LIKE 'MAU[_]%') THEN 1 ELSE 0 END LaMau
                             FROM dbo.HT_HOSO_LIENKET l CROSS APPLY (SELECT TOP 1 * FROM dbo.vw_HT_HOSO_TEP v WHERE v.Nguon = l.Nguon AND v.TepId = l.TepId) v
                             WHERE l.IsDeleted = 0 AND ((@cv IS NOT NULL AND l.DoiTuongLoai = 'CONGVIEC' AND l.DoiTuongId = @cv)
                                                     OR (@cv IS NULL AND @da IS NOT NULL AND (l.DuAnId = @da OR (l.DoiTuongLoai = 'DUAN' AND l.DoiTuongId = @da))))", ("@cv", congViecId), ("@da", duAnId));
            }
            catch (Exception ex) when (ChuaCoBang(ex)) { return ds; }
            var kho = rows.Any(r => S(r, "Nguon") == "KHO") ? PKho() : null;
            foreach (var r in rows)
            {
                var (ma, quyen) = Nguon(S(r, "Nguon"));
                if (ma == "KHO") { var pv = S(r, "PhamVi"); if (!(LaQuanTri || pv == "CONGTY" || (pv == "PHONGBAN" && Equals(r["PhamViPhongBanId"], kho![1].Item2)) || (pv == "RIENG" && S(r, "GNguoiTao") == Nguoi))) continue; }
                else if (!quyen.Any(xem) && Convert.ToInt32(r["LaMau"]) != 1) continue;   // tệp mẫu đã gắn (Dùng mẫu) ai xem dự án/việc cũng thấy
                var kieu = S(r, "KieuLuu"); var url = (S(r, "Url") ?? "").Trim().Replace('\\', '/').TrimStart('~');
                var goc = kieu == "DB" ? "DB" : kieu == "NGOAI" ? "LINK" : url.StartsWith("/uploads", StringComparison.OrdinalIgnoreCase) ? "FE" : null;
                if (goc == null || goc == "FE") url = url.TrimStart('/');
                var tepId = G(r, "TepId")!.Value; var gLoai = S(r, "GLoai"); var gId = G(r, "GId");
                var mr = (S(r, "MoRong") ?? MoRong(S(r, "TenFile"))).Trim().ToLowerInvariant(); if (mr.Length > 0 && mr[0] != '.') mr = "." + mr;
                var ten = S(r, "TenFile") ?? "tep"; if (mr.Length > 0 && ten.EndsWith(mr, StringComparison.OrdinalIgnoreCase)) ten = ten[..^mr.Length];
                ds.Add(new MODELTepMuc
                {
                    Id = tepId, Ten = ten, MoRong = mr, DoLon = L(r, "DoLon"), Url = goc == "DB" ? "db/" + ma + "/" + tepId : url, Nguon = ma, Goc = goc,
                    Thuoc = "Gắn từ: " + (S(r, "GTen") ?? gLoai) + (string.IsNullOrWhiteSpace(S(r, "GhiChu")) ? "" : " · " + S(r, "GhiChu")),
                    ViecId = gLoai == "CONGVIEC" ? gId : null, DoiTuongId = gLoai == "DUAN" ? null : gId, DuAnId = G(r, "GDuAn"),
                    Ngay = D(r, "NgayTao"), Nguoi = S(r, "NguoiTao"), LienKetId = G(r, "LienKetId"), GanVao = S(r, "TTen")
                });
            }
            return ds;
        }

        // 05/12/2026 — HỒ SƠ MẪU: tệp trong hồ sơ dùng chung được chọn làm mẫu cho một dự án / loại dự án / bước dự án, để nhân viên vào khai thác.
        // Đã đặt làm mẫu = công bố: ai xem được dự án đều xem / tải được mẫu (không cần quyền màn gốc). Tệp đã xoá mềm không hiện.
        public List<MODELTepMuc> HoSoMau(Guid? duAnId, Guid? congViecId = null)
        {
            var ds = new List<MODELTepMuc>();
            // công việc: mẫu của dự án chứa việc, «bước hiện tại» = bước (giai đoạn) của chính công việc; việc không thuộc dự án → chỉ mẫu theo bước
            Guid? buoc = null; var chiBuoc = false;
            // «Đã dùng»: tệp mẫu đã gắn vào chính công việc / dự án đang xem (Dùng mẫu)
            var dungLoai = congViecId != null ? "CONGVIEC" : duAnId != null ? "DUAN" : null; var dungId = congViecId ?? duAnId;
            if (congViecId != null)
            {
                var cv = Doc("SELECT TOP 1 DuAnId, GiaiDoanId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @cv", ("@cv", congViecId)).FirstOrDefault();
                duAnId = cv == null ? null : G(cv, "DuAnId"); buoc = cv == null ? null : G(cv, "GiaiDoanId"); chiBuoc = duAnId == null;
            }
            List<Dictionary<string, object?>> rows;
            try
            {
                rows = Doc(@"SELECT l.Id LienKetId, l.Nguon, l.TepId, l.DoiTuongLoai TLoai, l.DoiTuongTen TTen, l.GhiChu, l.NgayTao, l.NguoiTao,
                                    v.TenFile, v.MoRong, v.DoLon, v.Url, v.KieuLuu, v.DoiTuongLoai GLoai, v.DoiTuongId GId, v.DuAnId GDuAn, v.NguoiTao GNguoiTao,
                                    ld.TenGoi LoaiTen, gd.TenGoi BuocTen, gd.Sort BuocSort,
                                    CASE WHEN l.DoiTuongLoai = 'MAU_GIAIDOAN' AND l.DoiTuongId = COALESCE(@buoc, p.GiaiDoanId) THEN 1 ELSE 0 END HienTai,
                                    CASE WHEN @dungId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HT_HOSO_LIENKET u WHERE u.IsDeleted = 0 AND u.Nguon = l.Nguon AND u.TepId = l.TepId AND u.DoiTuongLoai = @dungLoai AND u.DoiTuongId = @dungId) THEN 1 ELSE 0 END DaDung
                             FROM dbo.HT_HOSO_LIENKET l
                             CROSS APPLY (SELECT TOP 1 * FROM dbo.vw_HT_HOSO_TEP v WHERE v.Nguon = l.Nguon AND v.TepId = l.TepId) v
                             LEFT JOIN dbo.DM_LOAIDUAN ld ON l.DoiTuongLoai = 'MAU_LOAIDA' AND ld.Id = l.DoiTuongId
                             LEFT JOIN dbo.DM_GIAIDOANDUAN gd ON l.DoiTuongLoai = 'MAU_GIAIDOAN' AND gd.Id = l.DoiTuongId
                             OUTER APPLY (SELECT TOP 1 d.LoaiDuAnId, d.GiaiDoanId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da) p
                             WHERE l.IsDeleted = 0 AND l.DoiTuongLoai LIKE 'MAU[_]%'
                               AND NOT EXISTS (SELECT 1 FROM dbo.HT_HOSO_LIENKET x WHERE x.IsDeleted = 0 AND x.DoiTuongLoai = 'XOA' AND x.Nguon = l.Nguon AND x.TepId = l.TepId)
                               AND (@chiBuoc = 1 AND l.DoiTuongLoai = 'MAU_GIAIDOAN'
                                    OR @chiBuoc = 0 AND (@da IS NULL OR (l.DoiTuongLoai = 'MAU_DUAN' AND l.DoiTuongId = @da) OR (l.DoiTuongLoai = 'MAU_LOAIDA' AND " + (CoNhieuLoai() ? "l.DoiTuongId IN (SELECT f.LoaiDuAnId FROM dbo.fn_DUAN_CacLoaiDuAn(@da) f)" : "l.DoiTuongId = p.LoaiDuAnId") + @") OR l.DoiTuongLoai = 'MAU_GIAIDOAN'))
                             ORDER BY CASE WHEN l.DoiTuongLoai = 'MAU_DUAN' THEN 0 WHEN l.DoiTuongLoai = 'MAU_GIAIDOAN' AND l.DoiTuongId = COALESCE(@buoc, p.GiaiDoanId) THEN 1 WHEN l.DoiTuongLoai = 'MAU_LOAIDA' THEN 2 ELSE 3 END, gd.Sort, ld.TenGoi, v.TenFile", ("@da", duAnId), ("@buoc", buoc), ("@chiBuoc", chiBuoc ? 1 : 0), ("@dungLoai", dungLoai), ("@dungId", dungId));
            }
            catch (Exception ex) when (ChuaCoBang(ex)) { return ds; }
            var boDuoc = new Lazy<bool>(() => LaQuanTri || DacQuyen());
            foreach (var r in rows)
            {
                var (ma, _) = Nguon(S(r, "Nguon"));
                var kieu = S(r, "KieuLuu"); var url = (S(r, "Url") ?? "").Trim().Replace('\\', '/').TrimStart('~');
                var goc = kieu == "DB" ? "DB" : kieu == "NGOAI" ? "LINK" : url.StartsWith("/uploads", StringComparison.OrdinalIgnoreCase) ? "FE" : null;
                if (goc == null || goc == "FE") url = url.TrimStart('/');
                var tepId = G(r, "TepId")!.Value; var gLoai = S(r, "GLoai"); var gId = G(r, "GId"); var tl = S(r, "TLoai");
                var mr = (S(r, "MoRong") ?? MoRong(S(r, "TenFile"))).Trim().ToLowerInvariant(); if (mr.Length > 0 && mr[0] != '.') mr = "." + mr;
                var ten = S(r, "TenFile") ?? "tep"; if (mr.Length > 0 && ten.EndsWith(mr, StringComparison.OrdinalIgnoreCase)) ten = ten[..^mr.Length];
                var hienTai = Convert.ToInt32(r["HienTai"]) == 1;
                var nhom = tl == "MAU_DUAN" ? "Mẫu riêng của dự án" + (duAnId == null ? ": " + (S(r, "TTen") ?? "").Replace("Mẫu riêng dự án: ", "") : "")
                         : tl == "MAU_LOAIDA" ? "Loại dự án: " + (S(r, "LoaiTen") ?? S(r, "TTen"))
                         : "Bước: " + (S(r, "BuocTen") ?? S(r, "TTen")) + (hienTai ? (congViecId != null ? " (bước của công việc này)" : " (bước hiện tại)") : "");
                ds.Add(new MODELTepMuc
                {
                    Id = tepId, Ten = ten, MoRong = mr, DoLon = L(r, "DoLon"), Url = goc == "DB" ? "db/" + ma + "/" + tepId : url, Nguon = ma, Goc = goc,
                    Thuoc = nhom + (string.IsNullOrWhiteSpace(S(r, "GhiChu")) ? "" : " · " + S(r, "GhiChu")),
                    ViecId = gLoai == "CONGVIEC" ? gId : null, DoiTuongId = gLoai == "DUAN" ? null : gId, DuAnId = G(r, "GDuAn"),
                    Ngay = D(r, "NgayTao"), Nguoi = S(r, "NguoiTao"), ChuSoHuu = S(r, "GNguoiTao"),
                    // nút «Bỏ khỏi hồ sơ mẫu» chỉ cho người bỏ được (quản trị, CEO/uỷ quyền, chủ tệp, người đặt mẫu) — người khác không thấy nút
                    LienKetId = boDuoc.Value || string.Equals(S(r, "GNguoiTao"), Nguoi, StringComparison.OrdinalIgnoreCase) || string.Equals(S(r, "NguoiTao"), Nguoi, StringComparison.OrdinalIgnoreCase) ? G(r, "LienKetId") : null,
                    MauLoai = tl, MauNhom = nhom, MauHienTai = hienTai, MauDaDung = Convert.ToInt32(r["DaDung"]) == 1, MauDung = true
                });
            }
            // Biểu mẫu nghiệp vụ sẵn có (Hồ sơ mẫu › NGHIEPVU_HOSOMAU_BIEUMAU, theo loại hồ sơ): cũng là hồ sơ mẫu → gộp vào cùng màn.
            // Theo dự án: loại hồ sơ ghi «[Dự án …]» chỉ hiện khi khớp loại của dự án (không phân biệt dấu); loại hồ sơ chung luôn hiện. Việc ngoài dự án: không kèm.
            if (!chiBuoc)
            {
                try
                {
                    // phase33b: view đã có nguồn BIEUMAU → biểu mẫu «Dùng mẫu» được (gắn vào dự án / công việc); chưa chạy (PROD) → chỉ xem / tải
                    var ck = Doc("SELECT CASE WHEN OBJECT_DEFINITION(OBJECT_ID('dbo.vw_HT_HOSO_TEP')) LIKE '%''BIEUMAU''%' THEN 1 ELSE 0 END Co, CASE WHEN OBJECT_ID('dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN','U') IS NOT NULL THEN 1 ELSE 0 END Pb").First();
                    var bmGan = dungId != null && Convert.ToInt32(ck["Co"]) == 1; var coPb = Convert.ToInt32(ck["Pb"]) == 1;   // phase33c: số phiên bản biểu mẫu
                    foreach (var r in Doc(@"SELECT b.Id, b.TenBieuMau, b.TenFile, b.TenMoRong, b.DoLon, b.Url, l.TenGoi LoaiHoSo, m.Id MauId, m.NgayTao, m.NguoiTao,
                                                   CASE WHEN @bm = 1 AND EXISTS (SELECT 1 FROM dbo.HT_HOSO_LIENKET u WHERE u.IsDeleted = 0 AND u.Nguon = 'BIEUMAU' AND u.TepId = b.Id AND u.DoiTuongLoai = @dungLoai AND u.DoiTuongId = @dungId) THEN 1 ELSE 0 END DaDung,
                                                   " + (coPb ? "1 + (SELECT COUNT(*) FROM dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN v WHERE v.BieuMauId = b.Id)" : "1") + @" PhienBan
                                            FROM dbo.NGHIEPVU_HOSOMAU_BIEUMAU b JOIN dbo.NGHIEPVU_HOSOMAU m ON m.Id = b.LienKetId AND ISNULL(m.IsDeleted, 0) = 0
                                            LEFT JOIN dbo.DM_LOAIHOSO l ON l.Id = m.LoaiHoSoId
                                            WHERE NULLIF(LTRIM(b.Url), '') IS NOT NULL
                                              AND (@da IS NULL OR ISNULL(l.TenGoi, N'') NOT LIKE N'[[]%' OR " + KhopLoaiBieuMau("l.TenGoi") + @")
                                            ORDER BY l.TenGoi, b.TenBieuMau", ("@da", duAnId), ("@bm", bmGan ? 1 : 0), ("@dungLoai", dungLoai), ("@dungId", dungId)))
                    {
                        var u = (S(r, "Url") ?? "").Trim().Replace('\\', '/').TrimStart('~').TrimStart('/');
                        var mr = (S(r, "TenMoRong") ?? MoRong(u)).Trim().ToLowerInvariant(); if (mr.Length > 0 && mr[0] != '.') mr = "." + mr;
                        var ten = (S(r, "TenFile") ?? System.IO.Path.GetFileNameWithoutExtension(u)).Trim(); if (mr.Length > 0 && ten.EndsWith(mr, StringComparison.OrdinalIgnoreCase)) ten = ten[..^mr.Length];
                        var nhom = "Biểu mẫu: " + (S(r, "LoaiHoSo") ?? "Hồ sơ").Trim();
                        ds.Add(new MODELTepMuc
                        {
                            Id = G(r, "Id")!.Value, Ten = ten, MoRong = mr, DoLon = L(r, "DoLon"), Url = u, Nguon = "BIEUMAU",
                            Thuoc = nhom + (string.IsNullOrWhiteSpace(S(r, "TenBieuMau")) ? "" : " · " + REPONSITORY.NGHIEPVU.HOSOMAU.HOSOMAUService.TenGiayTo(S(r, "TenBieuMau"))),
                            DoiTuongId = G(r, "MauId"), Ngay = D(r, "NgayTao"), Nguoi = S(r, "NguoiTao"), ChuSoHuu = S(r, "NguoiTao"), MauLoai = "BIEUMAU", MauNhom = nhom,
                            MauDung = bmGan, MauDaDung = Convert.ToInt32(r["DaDung"]) == 1, MauPhienBan = Convert.ToInt32(r["PhienBan"])
                        });
                    }
                    // 05/12/2026 — tệp KÈM của giấy tờ (đính kèm bổ sung ngoài tệp mẫu chính: hướng dẫn, ví dụ điền…), kho chung KT_DINHKEM RefType 'BMKEM', RefId = biểu mẫu
                    foreach (var r in Doc(@"SELECT k.Id, k.TenFile, k.KichThuoc, k.GhiChu, k.NgayTao, k.NguoiTao, b.TenBieuMau, l.TenGoi LoaiHoSo, m.Id MauId,
                                                   CASE WHEN @bm = 1 AND EXISTS (SELECT 1 FROM dbo.HT_HOSO_LIENKET u WHERE u.IsDeleted = 0 AND u.TepId = k.Id AND u.DoiTuongLoai = @dungLoai AND u.DoiTuongId = @dungId) THEN 1 ELSE 0 END DaDung
                                            FROM dbo.KT_DINHKEM k JOIN dbo.NGHIEPVU_HOSOMAU_BIEUMAU b ON b.Id = k.RefId JOIN dbo.NGHIEPVU_HOSOMAU m ON m.Id = b.LienKetId AND ISNULL(m.IsDeleted, 0) = 0
                                            LEFT JOIN dbo.DM_LOAIHOSO l ON l.Id = m.LoaiHoSoId
                                            WHERE k.IsDeleted = 0 AND k.RefType = 'BMKEM'
                                              AND (@da IS NULL OR ISNULL(l.TenGoi, N'') NOT LIKE N'[[]%' OR " + KhopLoaiBieuMau("l.TenGoi") + @")
                                            ORDER BY l.TenGoi, b.TenBieuMau, k.NgayTao", ("@da", duAnId), ("@bm", bmGan ? 1 : 0), ("@dungLoai", dungLoai), ("@dungId", dungId)))
                    {
                        var tf = S(r, "TenFile") ?? "tep"; var mr = MoRong(tf); var nhom = "Biểu mẫu: " + (S(r, "LoaiHoSo") ?? "Hồ sơ").Trim(); var id = G(r, "Id")!.Value;
                        ds.Add(new MODELTepMuc
                        {
                            Id = id, Ten = TenKhongDuoi(tf), MoRong = mr, DoLon = L(r, "KichThuoc"), Url = "db/KTDK/" + id, Nguon = "KTDK", Goc = "DB",
                            Thuoc = nhom + " · " + REPONSITORY.NGHIEPVU.HOSOMAU.HOSOMAUService.TenGiayTo(S(r, "TenBieuMau")) + " · tệp kèm" + (string.IsNullOrWhiteSpace(S(r, "GhiChu")) ? "" : " · " + S(r, "GhiChu")),
                            DoiTuongId = G(r, "MauId"), Ngay = D(r, "NgayTao"), Nguoi = S(r, "NguoiTao"), ChuSoHuu = S(r, "NguoiTao"), MauLoai = "BIEUMAU", MauNhom = nhom,
                            MauDung = bmGan, MauDaDung = Convert.ToInt32(r["DaDung"]) == 1
                        });
                    }
                }
                catch (Exception) { }   // biểu mẫu lỗi không làm mất hồ sơ mẫu
            }
            return ds;
        }
        private bool LaMau(Guid tepId)
        {
            try { return Doc(@"SELECT TOP 1 1 X FROM dbo.HT_HOSO_LIENKET l WHERE l.IsDeleted = 0 AND l.TepId = @t AND l.DoiTuongLoai LIKE 'MAU[_]%'
                                AND NOT EXISTS (SELECT 1 FROM dbo.HT_HOSO_LIENKET x WHERE x.IsDeleted = 0 AND x.DoiTuongLoai = 'XOA' AND x.TepId = l.TepId)
                               UNION ALL SELECT TOP 1 1 FROM dbo.KT_DINHKEM k WHERE k.Id = @t AND k.IsDeleted = 0 AND k.RefType = 'BMKEM'", ("@t", tepId)).Any(); }   // tệp kèm biểu mẫu = hồ sơ mẫu
            catch (Exception ex) when (ChuaCoBang(ex)) { return false; }
        }

        public Dictionary<Guid, string> GanVaoTheoTep()
        {
            var kq = new Dictionary<Guid, string>();
            try
            {
                foreach (var r in Doc(@"SELECT TepId, STRING_AGG(CAST(CASE WHEN DoiTuongLoai = 'NGUOIDUNG' THEN N'chia sẻ ' WHEN DoiTuongLoai = 'PHONGBAN' THEN N'chia sẻ phòng ' WHEN DoiTuongLoai LIKE 'MAU[_]%' THEN N'mẫu · ' ELSE N'' END + ISNULL(DoiTuongTen, DoiTuongLoai)" + (CoHetHan() ? " + ISNULL(N' (đến ' + CONVERT(nvarchar(10), HetHan, 103) + N')', N'')" : "") + @" AS nvarchar(max)), N'; ') Ten
                                        FROM dbo.HT_HOSO_LIENKET l WHERE l.IsDeleted = 0 AND l.DoiTuongLoai <> 'XOA'" + ConHan("l") + " GROUP BY TepId")) kq[G(r, "TepId")!.Value] = S(r, "Ten") ?? "";
            }
            catch (Exception ex) when (ChuaCoBang(ex)) { }
            return kq;
        }

        public List<Dictionary<string, object?>> TimDoiTuong(string loai, string? tuKhoa)
        {
            var l = (loai ?? "").ToUpperInvariant(); var k = "%" + (tuKhoa ?? "").Trim() + "%";
            if (l == "NGUOIDUNG") return Doc(@"SELECT TOP 30 'NGUOIDUNG' Loai, t.Id, CAST(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) + N' (' + t.UserName + N')' + ISNULL(N' · ' + p.TenGoi, N'') AS nvarchar(500)) Ten, CAST(NULL AS uniqueidentifier) DuAnId
                                              FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.UserName LIKE @k OR t.HoLot + N' ' + t.Ten LIKE @k OR t.Ten LIKE @k) ORDER BY t.Ten", ("@k", k));
            if (l == "PHONGBAN") return Doc(@"SELECT TOP 30 'PHONGBAN' Loai, p.Id, CAST(p.TenGoi AS nvarchar(500)) Ten, CAST(NULL AS uniqueidentifier) DuAnId FROM dbo.DM_PHONGBAN p WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.TenGoi LIKE @k ORDER BY p.TenGoi", ("@k", k));
            // hồ sơ mẫu: theo loại dự án / bước (giai đoạn) dự án / một dự án
            if (l == "MAU_LOAIDA") return Doc(@"SELECT TOP 30 'MAU_LOAIDA' Loai, x.Id, CAST(N'Loại dự án: ' + x.TenGoi AS nvarchar(500)) Ten, CAST(NULL AS uniqueidentifier) DuAnId FROM dbo.DM_LOAIDUAN x WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.TenGoi LIKE @k OR x.Ma LIKE @k) ORDER BY x.TenGoi", ("@k", k));
            if (l == "MAU_GIAIDOAN") return Doc(@"SELECT TOP 40 'MAU_GIAIDOAN' Loai, x.Id, CAST(N'Bước: ' + x.TenGoi AS nvarchar(500)) Ten, CAST(NULL AS uniqueidentifier) DuAnId FROM dbo.DM_GIAIDOANDUAN x WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.TenGoi LIKE @k OR x.Ma LIKE @k) ORDER BY x.Sort, x.TenGoi", ("@k", k));
            if (l == "MAU_DUAN")
            {
                var da = Doc("EXEC dbo.sp_HT_HoSoChung_TimDoiTuong @Loai = 'DUAN', @TuKhoa = @k, @Top = 30", ("@k", tuKhoa ?? ""));
                foreach (var d in da) { d["Loai"] = "MAU_DUAN"; d["Ten"] = "Mẫu riêng dự án: " + S(d, "Ten"); d["DuAnId"] = null; }
                return da;
            }
            return Doc("EXEC dbo.sp_HT_HoSoChung_TimDoiTuong @Loai = @l, @TuKhoa = @k, @Top = 30", ("@l", l), ("@k", tuKhoa ?? ""));
        }

        public object Gan(TepGanRequest r, Func<string, bool> xem)
        {
            if (!CoLienKet()) throw new Exception("Chức năng gắn tệp chưa bật trên máy chủ này (chờ chạy phase33 lên PROD).");
            var dat = 0; var loi = new List<string>(); var dacQuyen = new Lazy<bool>(DacQuyen); var duocChia = new Lazy<bool>(DuocChiaSe);
            var baoTin = new Dictionary<(string Loai, Guid Id), List<string>>();   // 05/12: người / phòng ban được chia sẻ → thông báo chuông
            var hetHan = r.HetHan?.Date;   // thời hạn chia sẻ (null = vĩnh viễn)
            if (hetHan != null && hetHan < DateTime.Today) throw new Exception("Thời hạn chia sẻ phải từ hôm nay trở đi.");
            if (hetHan != null && !CoHetHan()) throw new Exception("Máy chủ chưa bật thời hạn chia sẻ (chờ chạy phase33d) — hãy chọn «Vĩnh viễn».");
            if (!r.ChoSaoChep && !CoSaoChep()) throw new Exception("Máy chủ chưa bật tuỳ chọn «không cho sao chép» (chờ chạy phase33d).");
            string DatChiaSe() => "HetHan = @h" + (CoSaoChep() ? ", ChoSaoChep = @c" : "");
            foreach (var tep in r.Tep ?? new())
            {
                if (!NGUON_VIEW.TryGetValue(tep.Nguon ?? "", out var cands)) { loi.Add((tep.Ten ?? "Tệp") + ": nguồn này chưa gắn được"); continue; }
                var row = Doc("SELECT TOP 1 Nguon, NguoiTao FROM dbo.vw_HT_HOSO_TEP WHERE TepId = @id AND Nguon IN (SELECT value FROM STRING_SPLIT(@n, ','))", ("@id", tep.Id), ("@n", string.Join(",", cands))).FirstOrDefault();
                if (row == null) { loi.Add((tep.Ten ?? "Tệp") + ": không tìm thấy tệp gốc"); continue; }
                var nv = S(row, "Nguon")!; var (_, quyen) = Nguon(nv);
                // 07/12/2026: ảnh chấm công chỉ CEO / người được CEO uỷ quyền (HOSO_UYQUYEN) xem được trong hồ sơ dùng chung → người khác không gắn / chia sẻ / đặt mẫu
                if (nv == "CHAMCONG" && !dacQuyen.Value) { loi.Add((tep.Ten ?? "Tệp") + ": ảnh chấm công chỉ CEO hoặc người được CEO uỷ quyền mới gắn / chia sẻ được"); continue; }
                // 05/12: tệp đã đặt làm hồ sơ mẫu = công bố → ai có quyền gắn hồ sơ cũng «dùng mẫu» được (gắn vào dự án / công việc), không cần quyền màn gốc.
                var khongXem = nv != "KHO" && !quyen.Any(xem);
                if (khongXem && nv != "BIEUMAU" && !LaMau(tep.Id)) { loi.Add((tep.Ten ?? "Tệp") + ": bạn không có quyền xem tệp này"); continue; }
                var laChu = string.Equals(S(row!, "NguoiTao"), Nguoi, StringComparison.OrdinalIgnoreCase);
                foreach (var dt in r.DoiTuong ?? new())
                {
                    var lo = (dt.Loai ?? "").ToUpperInvariant();
                    if (lo == "XOA") { loi.Add("Không gắn được loại này."); continue; }
                    if ((lo == "NGUOIDUNG" || lo == "PHONGBAN") && !dacQuyen.Value && !duocChia.Value) { loi.Add((tep.Ten ?? "Tệp") + ": bạn chưa được CEO cho phép chia sẻ tài liệu (Hệ thống › Cấu hình › Uỷ quyền)"); continue; }
                    if ((lo == "NGUOIDUNG" || lo == "PHONGBAN") && !laChu && !dacQuyen.Value) { loi.Add((tep.Ten ?? "Tệp") + ": chỉ chia sẻ được tệp do chính bạn tải lên (CEO / người được CEO uỷ quyền chia sẻ mọi tệp)"); continue; }
                    if (khongXem && lo != "DUAN" && lo != "CONGVIEC") { loi.Add((tep.Ten ?? "Tệp") + ": tệp mẫu chỉ dùng (gắn) vào dự án hoặc công việc"); continue; }
                    if ((lo == "DUAN" || lo == "CONGVIEC") && dt.Id != Guid.Empty)
                    {   // tên + dự án lấy từ DB (không tin FE) — «Dùng mẫu» chỉ gửi Id
                        var g = Doc(lo == "DUAN" ? "SELECT CAST(ISNULL(MaDuAn + N' – ', N'') + TenDuAn AS nvarchar(500)) Ten, Id DuAnId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @i AND IsDeleted = 0"
                                                 : "SELECT CAST(v.TenCongViec + ISNULL(N' · ' + d.MaDuAn, N'') AS nvarchar(500)) Ten, v.DuAnId FROM dbo.DUAN_QUANLYCONGVIEC v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId WHERE v.Id = @i AND v.IsDeleted = 0", ("@i", dt.Id)).FirstOrDefault();
                        if (g == null) { loi.Add((lo == "DUAN" ? "Dự án" : "Công việc") + " không còn tồn tại"); continue; }
                        if (string.IsNullOrWhiteSpace(dt.Ten)) dt.Ten = S(g, "Ten");
                        dt.DuAnId = G(g, "DuAnId");
                    }
                    var laMau = lo.StartsWith("MAU_");
                    if (laMau && !laChu && !dacQuyen.Value) { loi.Add((tep.Ten ?? "Tệp") + ": chỉ người sở hữu tệp, CEO hoặc người được CEO uỷ quyền mới đặt làm hồ sơ mẫu"); continue; }
                    var chiaSe = lo == "NGUOIDUNG" || lo == "PHONGBAN";
                    try
                    {
                        var kq = Doc("EXEC dbo.sp_HT_HoSoChung_GanLienKet @Nguon = @n, @TepId = @t, @DoiTuongLoai = @l, @DoiTuongId = @d, @DoiTuongTen = @ten, @DuAnId = @da, @GhiChu = @g, @NguoiTao = @u",
                            ("@n", nv), ("@t", tep.Id), ("@l", (dt.Loai ?? "").ToUpperInvariant()), ("@d", dt.Id), ("@ten", dt.Ten), ("@da", laMau ? null : dt.DuAnId), ("@g", string.IsNullOrWhiteSpace(r.GhiChu) ? null : r.GhiChu.Trim()), ("@u", Nguoi));
                        if (chiaSe && (hetHan != null || !r.ChoSaoChep) && kq.FirstOrDefault()?["Id"] is object lkId)
                            Doc("UPDATE dbo.HT_HOSO_LIENKET SET " + DatChiaSe() + " WHERE Id = @id; SELECT @@ROWCOUNT N", ("@h", hetHan), ("@c", r.ChoSaoChep), ("@id", Guid.Parse(lkId.ToString()!)));
                        if (chiaSe) GhiBaoTin(baoTin, lo, dt.Id, tep.Ten);
                        dat++;
                    }
                    catch (SqlException ex) when (chiaSe && ex.Number == 51303 && CoHetHan())
                    {   // đã chia sẻ trước đó → chia sẻ lại = đặt thời hạn + quyền sao chép mới (gia hạn / đổi sang vĩnh viễn)
                        Doc("UPDATE dbo.HT_HOSO_LIENKET SET " + DatChiaSe() + " WHERE IsDeleted = 0 AND Nguon = @n AND TepId = @t AND DoiTuongLoai = @l AND DoiTuongId = @d; SELECT @@ROWCOUNT N",
                            ("@h", hetHan), ("@c", r.ChoSaoChep), ("@n", nv), ("@t", tep.Id), ("@l", lo), ("@d", dt.Id));
                        GhiBaoTin(baoTin, lo, dt.Id, tep.Ten);
                        dat++;
                    }
                    catch (SqlException ex) { loi.Add((tep.Ten ?? "Tệp") + " → " + (dt.Ten ?? dt.Loai) + ": " + ex.Message); }
                }
            }
            var baoDuoc = 0; try { baoDuoc = BaoChiaSe(baoTin, hetHan, r.ChoSaoChep); } catch (Exception) { }   // lỗi thông báo không chặn việc chia sẻ
            return new { Dat = dat, Loi = loi, DaBao = baoDuoc };
        }

        // 05/12/2026 — chia sẻ tệp → thông báo chuông (DUAN_THONGBAO_NHACVIEC, NHAC · info · MOTLAN, giống «Phân công › Người lao động»):
        // mỗi lần chia sẻ, mỗi người nhận một thông báo gộp các tệp; chia sẻ cho phòng ban → mọi tài khoản còn hoạt động của phòng; không báo cho chính người chia sẻ.
        private static void GhiBaoTin(Dictionary<(string Loai, Guid Id), List<string>> bao, string loai, Guid id, string? ten)
        {
            if (id == Guid.Empty) return; var k = (loai, id); if (!bao.TryGetValue(k, out var l)) bao[k] = l = new List<string>();
            var t = string.IsNullOrWhiteSpace(ten) ? "Tệp" : ten!.Trim(); if (!l.Contains(t)) l.Add(t);
        }
        private int BaoChiaSe(Dictionary<(string Loai, Guid Id), List<string>> bao, DateTime? hetHan, bool choSaoChep)
        {
            if (bao.Count == 0) return 0;
            var ai = Doc("SELECT TOP 1 ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) T FROM dbo.TAIKHOAN WHERE UserName = @u", ("@u", Nguoi)).FirstOrDefault()?["T"]?.ToString() ?? Nguoi;
            var tong = 0;
            foreach (var kv in bao)
            {
                var tep = kv.Value; var ds = string.Join(", ", tep.Take(5)) + (tep.Count > 5 ? " và " + (tep.Count - 5) + " tệp khác" : "");
                var nd = (kv.Key.Loai == "PHONGBAN" ? "Chia sẻ cho phòng ban của bạn. " : "") + "Tệp: " + ds + "."
                       + (hetHan != null ? " Xem được đến hết " + hetHan.Value.ToString("dd/MM/yyyy") + "." : "") + (choSaoChep ? "" : " Chỉ xem, không tải về / sao chép.")
                       + " Mở Hồ sơ dùng chung › «Được chia sẻ» để xem.";
                var td = ai + " đã chia sẻ " + (tep.Count == 1 ? "tệp «" + tep[0] + "»" : tep.Count + " tệp") + " cho " + (kv.Key.Loai == "PHONGBAN" ? "phòng ban của bạn" : "bạn");
                var n = Doc(@"DECLARE @nd nvarchar(max) = (SELECT Nd = LEFT(@nd0, 1000), Kieu = 'MOTLAN', Khoa = @khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                              INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                              SELECT NEWID(), '00000000-0000-0000-0000-000000000000', t.Id, N'NHAC', LEFT(@td, 300), @nd, N'/HoSoDuAn/HoSoChung?tab=tep&pv=chia', 'info', 0, 0, GETDATE(), @u, GETDATE()
                              FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.UserName, N'') <> @u
                                AND ((@l = 'NGUOIDUNG' AND t.Id = @d) OR (@l = 'PHONGBAN' AND t.PhongBanId = @d));
                              SELECT @@ROWCOUNT N",
                    ("@nd0", nd), ("@khoa", "CHIASE|" + kv.Key.Loai + "|" + kv.Key.Id + "|" + DateTime.Now.ToString("yyyyMMddHHmmss")), ("@td", td), ("@u", Nguoi), ("@l", kv.Key.Loai), ("@d", kv.Key.Id)).FirstOrDefault();
                tong += n == null ? 0 : Convert.ToInt32(n["N"]);
            }
            return tong;
        }

        public object BoGan(Guid id)
        {
            if (!CoLienKet()) throw new Exception("Chức năng gắn tệp chưa bật trên máy chủ này.");
            // người gắn (SP tự kiểm) · quản trị · CEO / người được uỷ quyền · chủ tệp (thu hồi chia sẻ tệp của mình)
            var qt = LaQuanTri || DacQuyen() || Doc("SELECT TOP 1 1 X FROM dbo.HT_HOSO_LIENKET l JOIN dbo.vw_HT_HOSO_TEP v ON v.Nguon = l.Nguon AND v.TepId = l.TepId WHERE l.Id = @id AND v.NguoiTao = @u", ("@id", id), ("@u", Nguoi)).Any();
            var r = Doc("EXEC dbo.sp_HT_HoSoChung_BoLienKet @Id = @id, @NguoiXoa = @u, @QuanTri = @qt", ("@id", id), ("@u", Nguoi), ("@qt", qt ? 1 : 0)).FirstOrDefault();
            return new { SoDong = r == null ? 0 : Convert.ToInt32(r["SoDong"]) };
        }

        // 05/12/2026 — các nơi một tệp đang được gắn / chia sẻ (để thu hồi). CEO / người được uỷ quyền / chủ tệp thấy và bỏ được tất cả; người khác chỉ thấy liên kết do mình gắn.
        public List<Dictionary<string, object?>> LienKetTep(Guid tepId)
        {
            if (!CoLienKet()) return new();
            var ds = Doc(@"SELECT l.Id, l.DoiTuongLoai, l.DoiTuongId, l.DoiTuongTen, l.GhiChu, l.NguoiTao, l.NgayTao, " + (CoHetHan() ? "l.HetHan" : "CAST(NULL AS date) HetHan") + ", " + (CoSaoChep() ? "l.ChoSaoChep" : "CAST(1 AS bit) ChoSaoChep") + @",
                                  CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_HT_HOSO_TEP v WHERE v.Nguon = l.Nguon AND v.TepId = l.TepId AND v.NguoiTao = @u) THEN 1 ELSE 0 END LaChu
                           FROM dbo.HT_HOSO_LIENKET l WHERE l.IsDeleted = 0 AND l.TepId = @t AND l.DoiTuongLoai <> 'XOA' ORDER BY l.NgayTao DESC", ("@t", tepId), ("@u", Nguoi));
            var tatCa = LaQuanTri || DacQuyen() || ds.Any(r => Convert.ToInt32(r["LaChu"]) == 1);
            var xem = XemTheoLienKet(tepId);
            return ds.Where(r => tatCa || string.Equals(S(r, "NguoiTao"), Nguoi, StringComparison.OrdinalIgnoreCase))
                     .Select(r => new Dictionary<string, object?> { ["Xem"] = G(r, "Id") is Guid lk && xem.TryGetValue(lk, out var dx) ? dx : null, ["Id"] = r["Id"], ["Loai"] = r["DoiTuongLoai"], ["DoiTuongId"] = r["DoiTuongId"], ["Ten"] = r["DoiTuongTen"], ["GhiChu"] = r["GhiChu"], ["Nguoi"] = r["NguoiTao"], ["Ngay"] = r["NgayTao"], ["HetHan"] = r["HetHan"], ["ChoSaoChep"] = r["ChoSaoChep"],
                                                                   ["HetHanQua"] = r["HetHan"] is DateTime h && h.Date < DateTime.Today }).ToList();
        }

        // 06/12/2026 — lịch sử chia sẻ đã THU HỒI (dòng HT_HOSO_LIENKET xoá mềm NGUOIDUNG / PHONGBAN): ai chia sẻ cho ai, lúc nào, hạn, ai thu hồi, khi nào.
        // Cùng quyền xem như LienKetTep: CEO / uỷ quyền / quản trị / chủ tệp thấy hết; người khác chỉ lượt do mình chia sẻ.
        public List<Dictionary<string, object?>> LichSuChiaSe(Guid tepId)
        {
            if (!CoLienKet()) return new();
            var tatCa = LaQuanTri || DacQuyen() || Doc("SELECT TOP 1 1 X FROM dbo.vw_HT_HOSO_TEP WHERE TepId = @t AND NguoiTao = @u", ("@t", tepId), ("@u", Nguoi)).Any();
            Func<string, string> ten = c => "ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(" + c + ".HoLot, N'') + N' ' + ISNULL(" + c + ".Ten, N''))), N''), ";
            return Doc(@"SELECT TOP 100 l.DoiTuongLoai Loai, l.DoiTuongTen Ten, " + ten("a") + "l.NguoiTao) Nguoi, l.NgayTao Ngay, " + ten("b") + "l.NguoiXoa) NguoiXoa, l.NgayXoa, " + (CoHetHan() ? "l.HetHan" : "CAST(NULL AS date) HetHan") + @"
                         FROM dbo.HT_HOSO_LIENKET l
                         LEFT JOIN dbo.TAIKHOAN a ON a.UserName = l.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0
                         LEFT JOIN dbo.TAIKHOAN b ON b.UserName = l.NguoiXoa AND ISNULL(b.IsDeleted, 0) = 0
                         WHERE l.IsDeleted = 1 AND l.TepId = @t AND l.DoiTuongLoai IN ('NGUOIDUNG', 'PHONGBAN') AND (@tc = 1 OR l.NguoiTao = @u)
                         ORDER BY l.NgayXoa DESC", ("@t", tepId), ("@u", Nguoi), ("@tc", tatCa ? 1 : 0));
        }

        // 06/12/2026 — danh sách lượt chia sẻ (người dùng / phòng ban) chưa thu hồi, để xuất Excel kiểm soát: tệp, chủ tệp, chia sẻ cho ai, ai chia sẻ, lúc nào, hạn, chỉ xem.
        // CEO / uỷ quyền / quản trị: toàn hệ thống; người khác: lượt do mình chia sẻ hoặc trên tệp của mình.
        public List<Dictionary<string, object?>> DsChiaSe()
        {
            if (!CoLienKet()) return new();
            var tatCa = LaQuanTri || DacQuyen();
            Func<string, string> ten = c => "ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(" + c + ".HoLot, N'') + N' ' + ISNULL(" + c + ".Ten, N''))), N''), ";
            return Doc(@"SELECT TOP 5000 v.TenFile + CASE WHEN ISNULL(v.MoRong, N'') = N'' OR RIGHT(v.TenFile, LEN(v.MoRong)) = v.MoRong THEN N'' ELSE v.MoRong END TenTep,
                                v.DoiTuongTen Thuoc, " + ten("c") + "v.NguoiTao) ChuTep, l.DoiTuongLoai Loai, l.DoiTuongTen Ten, " + ten("a") + "l.NguoiTao) Nguoi, l.NgayTao Ngay, " +
                         (CoHetHan() ? "l.HetHan" : "CAST(NULL AS date) HetHan") + ", " + (CoSaoChep() ? "l.ChoSaoChep" : "CAST(1 AS bit) ChoSaoChep") + @", xx.SoNguoiXem, xx.XemCuoi
                         FROM dbo.HT_HOSO_LIENKET l
                         OUTER APPLY (SELECT COUNT(*) SoNguoiXem, MAX(n.NgayDoc) XemCuoi FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.LoaiNhac = N'XEMTEP' AND n.CongViecId = l.Id) xx
                         CROSS APPLY (SELECT TOP 1 x.TenFile, x.MoRong, x.DoiTuongTen, x.NguoiTao FROM dbo.vw_HT_HOSO_TEP x WHERE x.Nguon = l.Nguon AND x.TepId = l.TepId) v
                         LEFT JOIN dbo.TAIKHOAN a ON a.UserName = l.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0
                         LEFT JOIN dbo.TAIKHOAN c ON c.UserName = v.NguoiTao AND ISNULL(c.IsDeleted, 0) = 0
                         WHERE l.IsDeleted = 0 AND l.DoiTuongLoai IN ('NGUOIDUNG', 'PHONGBAN') AND (@tc = 1 OR l.NguoiTao = @u OR v.NguoiTao = @u)
                         ORDER BY v.TenFile, l.NgayTao", ("@u", Nguoi), ("@tc", tatCa ? 1 : 0));
        }

        // 06/12/2026 — người được chia sẻ đã XEM / TẢI tệp chưa. Lưu ở bảng nhắc việc dùng chung (như TOADOTS, không thêm bảng):
        // LoaiNhac XEMTEP, CongViecId = Id lượt chia sẻ (HT_HOSO_LIENKET), NguoiTao = người xem, UserId rỗng + DaDoc/DaAn = 1 (không lên chuông của ai),
        // NgayTao = lần xem đầu, NgayDoc = lần gần nhất, NoiDung {Xem, Tai, Khoa}. Chỉ ghi khi người xem nhận tệp qua lượt chia sẻ còn hạn (không phải người chia sẻ).
        public int GhiXem(Guid tepId, string kieu)
        {
            if (!CoLienKet()) return 0; var (id, pb) = Toi(); if (id == null) return 0;
            var tai = string.Equals(kieu, "TAI", StringComparison.OrdinalIgnoreCase) ? 1 : 0;
            try
            {
                var r = Doc(@"DECLARE @lk TABLE (Id uniqueidentifier PRIMARY KEY);
                              INSERT @lk SELECT l.Id FROM dbo.HT_HOSO_LIENKET l WHERE l.IsDeleted = 0 AND l.TepId = @t AND ISNULL(l.NguoiTao, N'') <> @u
                                AND ((l.DoiTuongLoai = 'NGUOIDUNG' AND l.DoiTuongId = @id) OR (l.DoiTuongLoai = 'PHONGBAN' AND l.DoiTuongId = @pb))" + ConHan("l") + @";
                              UPDATE n SET NgayDoc = GETDATE(),
                                     NoiDung = JSON_MODIFY(JSON_MODIFY(ISNULL(NULLIF(n.NoiDung, N''), N'{}'), '$.Xem', ISNULL(TRY_CAST(JSON_VALUE(n.NoiDung, '$.Xem') AS int), 0) + 1 - @tai),
                                                                                                               '$.Tai', ISNULL(TRY_CAST(JSON_VALUE(n.NoiDung, '$.Tai') AS int), 0) + @tai)
                              FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @lk k ON k.Id = n.CongViecId WHERE n.LoaiNhac = N'XEMTEP' AND n.NguoiTao = @u;
                              INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
                              SELECT NEWID(), k.Id, '00000000-0000-0000-0000-000000000000', N'XEMTEP', N'Xem tệp được chia sẻ',
                                     (SELECT Xem = 1 - @tai, Tai = @tai, Khoa = N'XEMTEP|' + CAST(k.Id AS nvarchar(36)) + N'|' + @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                                     NULL, 'info', 1, 1, GETDATE(), GETDATE(), @u, GETDATE()
                              FROM @lk k WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.LoaiNhac = N'XEMTEP' AND n.CongViecId = k.Id AND n.NguoiTao = @u);
                              SELECT COUNT(*) N FROM @lk", ("@t", tepId), ("@u", Nguoi), ("@id", id), ("@pb", (object?)pb ?? DBNull.Value), ("@tai", tai)).FirstOrDefault();
                return r == null ? 0 : Convert.ToInt32(r["N"]);
            }
            catch (Exception ex) when (ChuaCoBang(ex)) { return 0; }
        }
        // 06/12/2026 — nhắc người nhận chưa xem: chỉ người chia sẻ / chủ tệp / CEO, người được uỷ quyền / quản trị; lượt chia sẻ còn hạn.
        // Thông báo chuông (NHAC · MOTLAN) cho người chưa có dòng XEMTEP của lượt này; Khoa NHACXEM|lượt|ngày → mỗi người tối đa một lần / ngày.
        public object NhacXem(Guid lienKetId)
        {
            if (!CoLienKet()) throw new Exception("Chức năng chia sẻ chưa bật trên máy chủ này.");
            var l = Doc(@"SELECT l.DoiTuongLoai, l.DoiTuongId, l.DoiTuongTen, l.NguoiTao, " + (CoHetHan() ? "l.HetHan" : "CAST(NULL AS date) HetHan") + @", v.NguoiTao Chu,
                                 v.TenFile + CASE WHEN ISNULL(v.MoRong, N'') = N'' OR RIGHT(v.TenFile, LEN(v.MoRong)) = v.MoRong THEN N'' ELSE v.MoRong END TenTep
                          FROM dbo.HT_HOSO_LIENKET l CROSS APPLY (SELECT TOP 1 x.TenFile, x.MoRong, x.NguoiTao FROM dbo.vw_HT_HOSO_TEP x WHERE x.Nguon = l.Nguon AND x.TepId = l.TepId) v
                          WHERE l.Id = @id AND l.IsDeleted = 0 AND l.DoiTuongLoai IN ('NGUOIDUNG', 'PHONGBAN')" + ConHan("l"), ("@id", lienKetId)).FirstOrDefault()
                    ?? throw new Exception("Lượt chia sẻ không còn hiệu lực (đã thu hồi hoặc hết hạn).");
            if (!(LaQuanTri || DacQuyen() || string.Equals(S(l, "NguoiTao"), Nguoi, StringComparison.OrdinalIgnoreCase) || string.Equals(S(l, "Chu"), Nguoi, StringComparison.OrdinalIgnoreCase)))
                throw new Exception("Chỉ người chia sẻ, chủ tệp hoặc CEO / người được uỷ quyền mới nhắc được.");
            var ai = Doc("SELECT TOP 1 ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) T FROM dbo.TAIKHOAN WHERE UserName = @u", ("@u", Nguoi)).FirstOrDefault()?["T"]?.ToString() ?? Nguoi;
            var ten = S(l, "TenTep") ?? "tệp"; var pb = S(l, "DoiTuongLoai") == "PHONGBAN";
            var nd = (pb ? "Tệp chia sẻ cho phòng ban của bạn: " : "Tệp chia sẻ cho bạn: ") + ten + "."
                   + (l["HetHan"] is DateTime h ? " Xem được đến hết " + h.ToString("dd/MM/yyyy") + "." : "") + " Mở Hồ sơ dùng chung › «Được chia sẻ» để xem.";
            var r = Doc(@"DECLARE @nd nvarchar(max) = (SELECT Nd = LEFT(@nd0, 1000), Kieu = 'MOTLAN', Khoa = @khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                          DECLARE @ng TABLE (Id uniqueidentifier PRIMARY KEY, DaNhac bit);
                          INSERT @ng SELECT t.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = t.Id AND n.LoaiNhac = N'NHAC' AND n.NgayTao >= CAST(GETDATE() AS date) AND JSON_VALUE(n.NoiDung, '$.Khoa') = @khoa) THEN 1 ELSE 0 END
                          FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.UserName, N'') <> @u
                            AND ((@lo = 'NGUOIDUNG' AND t.Id = @d) OR (@lo = 'PHONGBAN' AND t.PhongBanId = @d))
                            AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.LoaiNhac = N'XEMTEP' AND x.CongViecId = @id AND x.NguoiTao = t.UserName);
                          INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                          SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.Id, N'NHAC', LEFT(@td, 300), @nd, N'/HoSoDuAn/HoSoChung?tab=tep&pv=chia', 'info', 0, 0, GETDATE(), @u, GETDATE()
                          FROM @ng g WHERE g.DaNhac = 0;
                          SELECT @@ROWCOUNT DaNhac, (SELECT COUNT(*) FROM @ng) ChuaXem",
                ("@nd0", nd), ("@khoa", "NHACXEM|" + lienKetId + "|" + DateTime.Today.ToString("yyyyMMdd")), ("@td", ai + " nhắc bạn xem tệp «" + ten + "» đã chia sẻ"),
                ("@u", Nguoi), ("@lo", S(l, "DoiTuongLoai")), ("@d", G(l, "DoiTuongId")), ("@id", lienKetId)).FirstOrDefault();
            return new { DaNhac = r == null ? 0 : Convert.ToInt32(r["DaNhac"]), ChuaXem = r == null ? 0 : Convert.ToInt32(r["ChuaXem"]) };
        }
        // Ai đã xem từng lượt chia sẻ của một tệp: Id lượt → [{Ten, Dau, Cuoi, Xem, Tai}]
        private Dictionary<Guid, List<Dictionary<string, object?>>> XemTheoLienKet(Guid tepId)
        {
            var kq = new Dictionary<Guid, List<Dictionary<string, object?>>>();
            try
            {
                foreach (var r in Doc(@"SELECT n.CongViecId, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N''), n.NguoiTao) Ten, n.NgayTao, n.NgayDoc,
                                               ISNULL(TRY_CAST(JSON_VALUE(n.NoiDung, '$.Xem') AS int), 0) Xem, ISNULL(TRY_CAST(JSON_VALUE(n.NoiDung, '$.Tai') AS int), 0) Tai
                                        FROM dbo.DUAN_THONGBAO_NHACVIEC n LEFT JOIN dbo.TAIKHOAN a ON a.UserName = n.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0
                                        WHERE n.LoaiNhac = N'XEMTEP' AND n.CongViecId IN (SELECT l.Id FROM dbo.HT_HOSO_LIENKET l WHERE l.TepId = @t AND l.IsDeleted = 0)
                                        ORDER BY n.NgayDoc DESC", ("@t", tepId)))
                {
                    var lk = G(r, "CongViecId"); if (lk == null) continue;
                    if (!kq.TryGetValue(lk.Value, out var l)) kq[lk.Value] = l = new();
                    l.Add(new Dictionary<string, object?> { ["Ten"] = r["Ten"], ["Dau"] = r["NgayTao"], ["Cuoi"] = r["NgayDoc"], ["Xem"] = r["Xem"], ["Tai"] = r["Tai"] });
                }
            }
            catch (Exception) { }   // không đọc được lượt xem thì vẫn trả danh sách chia sẻ
            return kq;
        }

        // ===== Quyền hồ sơ dùng chung + chia sẻ + xoá mềm (05/12/2026) =====
        private (Guid? Id, Guid? PhongBan) Toi() { var r = Doc("SELECT TOP 1 Id, PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0", ("@u", Nguoi)).FirstOrDefault(); return r == null ? (null, null) : (G(r, "Id"), G(r, "PhongBanId")); }
        public bool DacQuyen()
        {
            if (global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(_ctx.HttpContext, "hosoduan_toanquyencontroller")) return true;   // 12/12/2026 P1-1 đợt 2
            try
            {
                var gt = Doc("SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'HOSO_UYQUYEN'").FirstOrDefault()?["GiaTri"]?.ToString(); if (string.IsNullOrWhiteSpace(gt)) return false;
                var ds = Newtonsoft.Json.Linq.JObject.Parse(gt)["NguoiDung"]?.Select(x => x.ToString().ToLowerInvariant()).ToHashSet() ?? new HashSet<string>();
                var toi = Toi().Id; return toi != null && ds.Contains(toi.Value.ToString().ToLowerInvariant());
            }
            catch (Exception) { return false; }
        }
        public bool SuaDuocTepDuongDan(string duong)
        {
            if (string.IsNullOrEmpty(Nguoi)) return false;
            if (LaQuanTri || DacQuyen()) return true;
            var d = (duong ?? "").Trim().Replace('\\', '/').TrimStart('~').TrimStart('/');
            if (d.StartsWith("wwwroot/", StringComparison.OrdinalIgnoreCase)) d = d.Substring(8);
            if (d.Length == 0) return false;
            try
            {   // đường dẫn trong DB có thể lưu «\», «~/», «/» đầu — so sau khi chuẩn hoá; chỉ tệp lưu theo đường dẫn (không phải tệp trong DB)
                return Doc("SELECT TOP 1 1 X FROM dbo.vw_HT_HOSO_TEP WHERE KieuLuu = 'DUONGDAN' AND NguoiTao = @u AND REPLACE(REPLACE(LTRIM(RTRIM(Url)), '\\', '/'), '~/', '') IN (@d, '/' + @d, 'wwwroot/' + @d)",
                    ("@u", Nguoi), ("@d", d)).Any();
            }
            catch (Exception) { return false; }   // view chưa có (DB cũ) → chỉ quản trị / CEO
        }
        public bool DuocChiaSe()
        {
            if (DacQuyen()) return true;
            try
            {
                var gt = Doc("SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'HOSO_UYQUYEN'").FirstOrDefault()?["GiaTri"]?.ToString(); if (string.IsNullOrWhiteSpace(gt)) return false;
                var ds = Newtonsoft.Json.Linq.JObject.Parse(gt)["ChiaSe"]?.Select(x => x.ToString().ToLowerInvariant()).ToHashSet() ?? new HashSet<string>();
                var toi = Toi().Id; return toi != null && ds.Contains(toi.Value.ToString().ToLowerInvariant());
            }
            catch (Exception) { return false; }
        }
        public HashSet<Guid> TepDuocChiaSe()
        {
            var kq = new HashSet<Guid>(); var (id, pb) = Toi(); if (id == null) return kq;
            try { foreach (var r in Doc("SELECT DISTINCT TepId FROM dbo.HT_HOSO_LIENKET WHERE IsDeleted = 0 AND ((DoiTuongLoai = 'NGUOIDUNG' AND DoiTuongId = @id) OR (DoiTuongLoai = 'PHONGBAN' AND DoiTuongId = @pb))" + ConHan("HT_HOSO_LIENKET"), ("@id", id), ("@pb", pb))) kq.Add(G(r, "TepId")!.Value); }
            catch (Exception ex) when (ChuaCoBang(ex)) { }
            return kq;
        }
        // 05/12/2026 — chia sẻ «không cho sao chép» (phase33d ChoSaoChep): tệp mà MỌI chia sẻ còn hạn tới tôi / phòng ban tôi đều không cho sao chép
        public HashSet<Guid> TepChiXem()
        {
            var kq = new HashSet<Guid>(); if (!CoSaoChep()) return kq; var (id, pb) = Toi(); if (id == null) return kq;
            try { foreach (var r in Doc("SELECT l.TepId FROM dbo.HT_HOSO_LIENKET l WHERE l.IsDeleted = 0 AND ((l.DoiTuongLoai = 'NGUOIDUNG' AND l.DoiTuongId = @id) OR (l.DoiTuongLoai = 'PHONGBAN' AND l.DoiTuongId = @pb))" + ConHan("l") + " GROUP BY l.TepId HAVING MAX(CAST(l.ChoSaoChep AS int)) = 0", ("@id", id), ("@pb", pb))) kq.Add(G(r, "TepId")!.Value); }
            catch (Exception ex) when (ChuaCoBang(ex)) { }
            return kq;
        }
        // 05/12/2026 — tệp được chia sẻ cho tôi / phòng ban tôi (còn hạn): AI chia sẻ (họ tên, nhiều người thì nối) + hạn xa nhất («vĩnh viễn» nếu có lượt không hạn)
        public Dictionary<Guid, DateTime> LucChiaSeChoToi { get; } = new();
        public Dictionary<Guid, DateTime> LucToiDaXem { get; } = new();
        public Dictionary<Guid, string> NguoiChiaSeChoToi()
        {
            var kq = new Dictionary<Guid, string>(); var (id, pb) = Toi(); if (id == null) return kq;
            try
            {
                var rows = Doc(@"SELECT l.TepId, l.NguoiTao, MAX(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N'')) HoTen, MAX(l.NgayTao) Luc, " +
                               (CoHetHan() ? "MAX(l.HetHan) HetHan, MIN(CASE WHEN l.HetHan IS NULL THEN 0 ELSE 1 END) CoHan" : "CAST(NULL AS date) HetHan, 0 CoHan") + @",
                                      MAX(CASE WHEN l.DoiTuongLoai = 'PHONGBAN' THEN 1 ELSE 0 END) QuaPhong
                                      , MAX(xv.X) XemLuc
                               FROM dbo.HT_HOSO_LIENKET l LEFT JOIN dbo.TAIKHOAN t ON t.UserName = l.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
                               OUTER APPLY (SELECT MAX(n.NgayDoc) X FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.LoaiNhac = N'XEMTEP' AND n.CongViecId = l.Id AND n.NguoiTao = @u) xv   -- 06/12: lúc tôi mở xem gần nhất
                               WHERE l.IsDeleted = 0 AND ((l.DoiTuongLoai = 'NGUOIDUNG' AND l.DoiTuongId = @id) OR (l.DoiTuongLoai = 'PHONGBAN' AND l.DoiTuongId = @pb))" + ConHan("l") + @"
                               GROUP BY l.TepId, l.NguoiTao", ("@id", id), ("@pb", pb), ("@u", Nguoi));
                foreach (var g in rows.GroupBy(r => G(r, "TepId")!.Value))
                {
                    var ten = string.Join(", ", g.Select(r => (S(r, "HoTen") ?? S(r, "NguoiTao") ?? "?") + (Convert.ToInt32(r["QuaPhong"]) == 1 ? " (cho phòng ban)" : "")).Distinct());
                    var coHan = g.All(r => Convert.ToInt32(r["CoHan"]) == 1); var han = g.Select(r => D(r, "HetHan")).Where(h => h != null).DefaultIfEmpty(null).Max();
                    kq[g.Key] = ten + (coHan && han != null ? " · đến hết " + han.Value.ToString("dd/MM/yyyy") : "");
                    var luc = g.Select(r => D(r, "Luc")).Where(h => h != null).DefaultIfEmpty(null).Max(); if (luc != null) LucChiaSeChoToi[g.Key] = luc.Value;
                    var xem = g.Select(r => D(r, "XemLuc")).Where(h => h != null).DefaultIfEmpty(null).Max(); if (xem != null) LucToiDaXem[g.Key] = xem.Value;
                }
            }
            catch (Exception ex) when (ChuaCoBang(ex)) { }
            return kq;
        }
        // tải về bị chặn khi: chỉ được xem qua chia sẻ, không phải chủ tệp, không phải CEO / người được uỷ quyền / quản trị
        public bool ChiDuocXem(Guid tepId)
        {
            if (LaQuanTri || DacQuyen() || !TepChiXem().Contains(tepId)) return false;
            return !Doc("SELECT TOP 1 1 X FROM dbo.vw_HT_HOSO_TEP WHERE TepId = @t AND NguoiTao = @u", ("@t", tepId), ("@u", Nguoi)).Any();
        }
        public HashSet<Guid> TepDaXoa()
        {
            var kq = new HashSet<Guid>();
            try { foreach (var r in Doc("SELECT DISTINCT TepId FROM dbo.HT_HOSO_LIENKET WHERE IsDeleted = 0 AND DoiTuongLoai = 'XOA'")) kq.Add(G(r, "TepId")!.Value); }
            catch (Exception ex) when (ChuaCoBang(ex)) { }
            return kq;
        }
        public List<MODELTepMuc> ThungRac(Func<string, bool> xem, Guid? duAnId)
        {
            var ds = new List<MODELTepMuc>(); if (!DacQuyen()) throw new UnauthorizedAccessException("Chỉ CEO hoặc người được CEO uỷ quyền xem thùng rác hồ sơ.");
            List<Dictionary<string, object?>> rows;
            try
            {
                rows = Doc(@"SELECT l.Id LienKetId, l.Nguon, l.TepId, l.DoiTuongTen LyDo, l.NgayTao, l.NguoiTao, v.TenFile, v.MoRong, v.DoLon, v.Url, v.KieuLuu, v.DoiTuongLoai GLoai, v.DoiTuongId GId, v.DoiTuongTen GTen, v.DuAnId GDuAn, v.NguoiTao GNguoiTao
                             FROM dbo.HT_HOSO_LIENKET l CROSS APPLY (SELECT TOP 1 * FROM dbo.vw_HT_HOSO_TEP v WHERE v.Nguon = l.Nguon AND v.TepId = l.TepId) v
                             WHERE l.IsDeleted = 0 AND l.DoiTuongLoai = 'XOA' AND (@da IS NULL OR v.DuAnId = @da) ORDER BY l.NgayTao DESC", ("@da", duAnId));
            }
            catch (Exception ex) when (ChuaCoBang(ex)) { rows = new(); }
            ds.AddRange(ThungRacXoaHan(duAnId));   // 06/12/2026: tệp bị xoá HẲN ở màn đính kèm cũ (nhật ký HT_TEP_DAXOA)
            foreach (var r in rows)
            {
                var (ma, _) = Nguon(S(r, "Nguon")); var kieu = S(r, "KieuLuu"); var url = (S(r, "Url") ?? "").Trim().Replace('\\', '/').TrimStart('~');
                var goc = kieu == "DB" ? "DB" : kieu == "NGOAI" ? "LINK" : url.StartsWith("/uploads", StringComparison.OrdinalIgnoreCase) ? "FE" : null; if (goc == null || goc == "FE") url = url.TrimStart('/');
                var tepId = G(r, "TepId")!.Value; var gLoai = S(r, "GLoai"); var gId = G(r, "GId");
                var mr = (S(r, "MoRong") ?? MoRong(S(r, "TenFile"))).Trim().ToLowerInvariant(); if (mr.Length > 0 && mr[0] != '.') mr = "." + mr;
                var ten = S(r, "TenFile") ?? "tep"; if (mr.Length > 0 && ten.EndsWith(mr, StringComparison.OrdinalIgnoreCase)) ten = ten[..^mr.Length];
                ds.Add(new MODELTepMuc
                {
                    Id = tepId, Ten = ten, MoRong = mr, DoLon = L(r, "DoLon"), Url = goc == "DB" ? "db/" + ma + "/" + tepId : url, Nguon = ma, Goc = goc,
                    Thuoc = "Đã xoá bởi " + S(r, "NguoiTao") + " · " + D(r, "NgayTao")?.ToString("dd/MM/yyyy HH:mm") + (string.IsNullOrWhiteSpace(S(r, "LyDo")) ? "" : " · lý do: " + S(r, "LyDo")) + " · gốc: " + (S(r, "GTen") ?? gLoai),
                    ViecId = gLoai == "CONGVIEC" ? gId : null, DoiTuongId = gLoai == "DUAN" ? null : gId, DuAnId = G(r, "GDuAn"), Ngay = D(r, "NgayTao"), Nguoi = S(r, "GNguoiTao"), ChuSoHuu = S(r, "GNguoiTao"),
                    LienKetId = G(r, "LienKetId"), DaXoa = true
                });
            }
            return ds;
        }
        // Xoá mềm: ghi dòng HT_HOSO_LIENKET loại XOA (lý do ở DoiTuongTen) — tệp gốc và bản ghi ở chức năng gốc giữ nguyên; phục hồi = bỏ dòng đó
        public object Xoa(TepGanRequest r, Func<string, bool> xem)
        {
            if (!CoLienKet()) throw new Exception("Chức năng xoá hồ sơ chưa bật trên máy chủ này (chờ chạy phase33 lên PROD).");
            if (!DacQuyen()) throw new UnauthorizedAccessException("Chỉ CEO hoặc người được CEO uỷ quyền mới xoá được hồ sơ dùng chung.");
            var dat = 0; var loi = new List<string>(); var lyDo = string.IsNullOrWhiteSpace(r.GhiChu) ? null : r.GhiChu.Trim();
            foreach (var tep in r.Tep ?? new())
            {
                if (!NGUON_VIEW.TryGetValue(tep.Nguon ?? "", out var cands)) { loi.Add((tep.Ten ?? "Tệp") + ": nguồn này chưa xoá được"); continue; }
                var row = Doc("SELECT TOP 1 Nguon FROM dbo.vw_HT_HOSO_TEP WHERE TepId = @id AND Nguon IN (SELECT value FROM STRING_SPLIT(@n, ','))", ("@id", tep.Id), ("@n", string.Join(",", cands))).FirstOrDefault();
                if (row == null) { loi.Add((tep.Ten ?? "Tệp") + ": không tìm thấy tệp gốc"); continue; }
                try
                {
                    Doc("EXEC dbo.sp_HT_HoSoChung_GanLienKet @Nguon = @n, @TepId = @t, @DoiTuongLoai = 'XOA', @DoiTuongId = @d, @DoiTuongTen = @ly, @DuAnId = NULL, @GhiChu = @ly, @NguoiTao = @u",
                        ("@n", S(row, "Nguon")), ("@t", tep.Id), ("@d", Guid.Empty), ("@ly", lyDo), ("@u", Nguoi));
                    dat++;
                }
                catch (SqlException ex) { loi.Add((tep.Ten ?? "Tệp") + ": " + (ex.Number == 51303 ? "đã ở thùng rác" : ex.Message)); }
            }
            return new { Dat = dat, Loi = loi };
        }
        // ===== 06/12/2026 — Tệp bị xoá HẲN ở các màn đính kèm cũ (DeleteRange + File.Delete) — nhật ký HT_TEP_DAXOA (BE TepDaXoaInterceptor),
        // tệp vật lý ở Files/_ThungRac (MODELS.COMMON.TepThungRac). Hiện trong Thùng rác (Hồ sơ chung, không lọc dự án); Phục hồi = chèn lại dòng gốc + trả tệp về chỗ cũ.
        private static readonly Dictionary<string, string> BANG_NGUON = new(StringComparer.OrdinalIgnoreCase)
        {
            ["DUAN_QUANLYCONGVIEC_TEPDINHKEM"] = "VIEC", ["DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM"] = "LOI", ["DUAN_NOIDUNGYEUCAU_TEPDINHKEM"] = "YEUCAU",
            ["DUAN_HOSODUAN_TEPDINHKEM"] = "HOSO", ["DUAN_QUANLYVANBAN_TEPDINHKEM"] = "VANBAN", ["DUAN_CHIPHI_TUCHI_DINHKEM"] = "CHIPHI",
            ["DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM"] = "CHIPHI", ["DUAN_CAYDUAN_CHIPHI_DINHKEM"] = "CHIPHI", ["TAICHINH_QUANLYCHI_DINHKEM"] = "PHIEUCHI",
            ["TAICHINH_QUANLYTHU_DINHKEM"] = "PHIEUTHU", ["QUANLYTAMUNG_DINHKEM"] = "TAMUNG", ["QUANLYTHANHTOANTAMUNG_DINHKEM"] = "TTTAMUNG",
            ["DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM"] = "TTTAMUNG", ["QUANLYDENGHITHANHTOAN_DINHKEM"] = "DENGHI", ["DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM"] = "DENGHI",
            ["DM_DEXUATMUAHANG_DINHKEM"] = "DEXUAT", ["CHAMCONG_DINHKEM"] = "CHAMCONG", ["DM_BAOCAOCONGTAC_TEPDINHKEM"] = "BAOCAO", ["DM_QUANLYCHUNGTU_TEPDINHKEM"] = "CHUNGTU",
            ["THONGTINTAISAN_TEPDINHKEM"] = "TAISAN", ["THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM"] = "TAISAN", ["TAISAN_TAISANCANXULY_TEPDINHKEM"] = "TAISAN",
            ["NGHIEPVU_HOSOMAU_BIEUMAU"] = "BIEUMAU", ["HETHONG_THONGBAO_TEPDINHKEM"] = "THONGBAO"
        };
        private List<MODELTepMuc> ThungRacXoaHan(Guid? duAnId)
        {
            var ds = new List<MODELTepMuc>();
            List<Dictionary<string, object?>> rows;
            try
            {
                // 06/12/2026: lọc dự án theo khoá «__DuAnId» trong JSON (BE ghi lúc xoá); tệp không xác định được dự án chỉ hiện khi xem toàn bộ
                rows = Doc(@"SELECT TOP 500 Id, Bang, TepId, TenFile, DuongDan, DuLieu, NguoiXoa, NgayXoa, TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(DuLieu, '$.__DuAnId')) DuAnId
                             FROM dbo.HT_TEP_DAXOA WHERE DaPhucHoi = 0 AND (@da IS NULL OR TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(DuLieu, '$.__DuAnId')) = @da) ORDER BY NgayXoa DESC", ("@da", duAnId));
            }
            catch (Exception ex) when (ChuaCoBang(ex)) { return ds; }
            foreach (var r in rows)
            {
                double doLon = 0; Guid? lienKet = null;
                try
                {
                    var j = Newtonsoft.Json.Linq.JObject.Parse(S(r, "DuLieu") ?? "{}");
                    var dl = j.Properties().FirstOrDefault(x => x.Name.Equals("DoLon", StringComparison.OrdinalIgnoreCase) || x.Name.Equals("KichThuoc", StringComparison.OrdinalIgnoreCase))?.Value;
                    if (dl != null && dl.Type != Newtonsoft.Json.Linq.JTokenType.Null) double.TryParse(dl.ToString(), System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out doLon);
                    var lk = j.Properties().FirstOrDefault(x => x.Name.Equals("LienKetId", StringComparison.OrdinalIgnoreCase))?.Value?.ToString();
                    if (Guid.TryParse(lk, out var g)) lienKet = g;
                }
                catch { }
                var tenDu = S(r, "TenFile") ?? "tep"; var mr = MoRong(tenDu).Trim().ToLowerInvariant(); if (mr.Length > 0 && mr[0] != '.') mr = "." + mr;
                var ten = mr.Length > 0 && tenDu.EndsWith(mr, StringComparison.OrdinalIgnoreCase) ? tenDu[..^mr.Length] : tenDu;
                var bang = S(r, "Bang") ?? "";
                ds.Add(new MODELTepMuc
                {
                    Id = G(r, "TepId") ?? G(r, "Id")!.Value, Ten = ten, MoRong = mr, DoLon = doLon,
                    Url = MODELS.COMMON.TepThungRac.UrlThungRac(S(r, "DuongDan")), Goc = null,
                    Nguon = BANG_NGUON.TryGetValue(bang, out var ng) ? ng : "XOAHAN",
                    Thuoc = "Đã xoá ở màn gốc bởi " + (S(r, "NguoiXoa") ?? "?") + " · " + D(r, "NgayXoa")?.ToString("dd/MM/yyyy HH:mm") + " · gốc: " + bang,
                    DoiTuongId = lienKet, DuAnId = G(r, "DuAnId"), Ngay = D(r, "NgayXoa"), Nguoi = S(r, "NguoiXoa"),
                    LienKetId = G(r, "Id"), DaXoa = true
                });
            }
            return ds;
        }

        // ===== 06/12/2026 — Phục hồi tại MÀN GỐC: khối đính kèm chung (Views/Shared/Components/UploadFileBase.cshtml) gọi theo Id chứng từ đang mở.
        // Tệp thuộc chứng từ = dòng nhật ký có một giá trị JSON bằng Id chứng từ (khoá cha: LienKetId / QuanLyTamUngId / ChamCongId…).
        // Phục hồi: CEO / người được uỷ quyền, hoặc CHÍNH người đã xoá.
        public List<Dictionary<string, object?>> TepDaXoaTheo(Guid chungTuId)
        {
            List<Dictionary<string, object?>> rows;
            try
            {
                rows = Doc(@"SELECT TOP 100 Id, Bang, TenFile, NguoiXoa, NgayXoa FROM dbo.HT_TEP_DAXOA
                             WHERE DaPhucHoi = 0 AND DuLieu LIKE N'%""' + LOWER(CAST(@id AS NVARCHAR(36))) + N'""%' ORDER BY NgayXoa DESC", ("@id", chungTuId));
            }
            catch (Exception ex) when (ChuaCoBang(ex)) { return new(); }
            var dq = DacQuyen();
            foreach (var r in rows) r["DuocPhucHoi"] = dq || string.Equals(S(r, "NguoiXoa"), Nguoi, StringComparison.OrdinalIgnoreCase);
            return rows;
        }
        public object PhucHoiTaiManGoc(Guid id)
        {
            var r = Doc("SELECT NguoiXoa, DuLieu FROM dbo.HT_TEP_DAXOA WHERE Id = @id AND DaPhucHoi = 0", ("@id", id)).FirstOrDefault()
                    ?? throw new Exception("Không tìm thấy tệp đã xoá (hoặc đã phục hồi rồi).");
            if (!DacQuyen() && !string.Equals(S(r, "NguoiXoa"), Nguoi, StringComparison.OrdinalIgnoreCase))
                throw new UnauthorizedAccessException("Chỉ người đã xoá tệp, CEO hoặc người được CEO uỷ quyền mới phục hồi được.");
            var k = Doc("EXEC dbo.sp_HT_TepDaXoa_PhucHoi @Id = @id, @Nguoi = @u", ("@id", id), ("@u", Nguoi)).FirstOrDefault();
            var env = _ctx.HttpContext?.RequestServices.GetService(typeof(Microsoft.AspNetCore.Hosting.IWebHostEnvironment)) as Microsoft.AspNetCore.Hosting.IWebHostEnvironment;
            var coTep = env != null && MODELS.COMMON.TepThungRac.TraLai(env.WebRootPath, S(k ?? new(), "DuongDan"));
            // trả dạng MODELTepDinhKem để màn gốc thêm lại vào lưới tệp (giữ khi bấm Lưu)
            var j = Newtonsoft.Json.Linq.JObject.Parse(S(r, "DuLieu") ?? "{}");
            string? V(params string[] ks) { foreach (var x in ks) { var p = j.Properties().FirstOrDefault(y => y.Name.Equals(x, StringComparison.OrdinalIgnoreCase)); if (p != null && p.Value.Type != Newtonsoft.Json.Linq.JTokenType.Null) return p.Value.ToString(); } return null; }
            var ten = V("TenFile", "TenTapTin", "TenTep", "TenBieuMau") ?? "tep"; var mr = V("TenMoRong", "MoRong") ?? "";
            return new { Id = V("Id"), TenFile = ten, TenMoRong = mr, Url = V("Url", "URL", "DuongDan"), TenTapTinFull = ten.EndsWith(mr, StringComparison.OrdinalIgnoreCase) ? ten : ten + mr, CoTep = coTep };
        }

        // ===== 06/12/2026 — HUỶ TÀI LIỆU VĨNH VIỄN (chủ dự án: «duy nhất tài khoản ceo có quyền xoá một hay nhiều file mà không cần phải lưu lịch sử»).
        // Chỉ ĐÚNG tài khoản «ceo» (không admin, không người được uỷ quyền). Tài khoản khác giữ nguyên tắc cũ: xoá mềm vào thùng rác / nhật ký HT_TEP_DAXOA, phục hồi được.
        // Xoá bằng ADO (không qua EF → TepDaXoaInterceptor KHÔNG ghi nhật ký); bảng gốc lấy từ danh sách cố định theo mã nguồn của vw_HT_HOSO_TEP (không ghép chuỗi người dùng).
        // Xoá kèm: dòng nhật ký xoá cùng tệp (HT_TEP_DAXOA), mọi liên kết / chia sẻ / dòng thùng rác (HT_HOSO_LIENKET), lượt xem (XEMTEP) + lời nhắc xem (NHACXEM),
        // tệp vật lý ở chỗ cũ và trong Files/_ThungRac. Biểu mẫu nghiệp vụ (BIEUMAU) không xoá ở đây — là mẫu dùng chung, quản lý ở Hồ sơ mẫu chung.
        private static readonly Dictionary<string, string> NGUON_BANG = new(StringComparer.OrdinalIgnoreCase)
        {
            ["VIEC"] = "DUAN_QUANLYCONGVIEC_TEPDINHKEM", ["VIECCT"] = "DUAN_QUANLYCONGVIEC_TEPDINHKEM", ["LOI"] = "DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM",
            ["YEUCAU"] = "DUAN_NOIDUNGYEUCAU_TEPDINHKEM", ["HOSO"] = "DUAN_HOSODUAN_TEPDINHKEM", ["VANBAN"] = "DUAN_QUANLYVANBAN_TEPDINHKEM",
            ["CPCAY"] = "DUAN_CAYDUAN_CHIPHI_DINHKEM", ["CPTUCHI"] = "DUAN_CHIPHI_TUCHI_DINHKEM", ["CPTHUCTE"] = "DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM",
            ["CHI"] = "TAICHINH_QUANLYCHI_DINHKEM", ["THU"] = "TAICHINH_QUANLYTHU_DINHKEM", ["TAMUNG"] = "QUANLYTAMUNG_DINHKEM",
            ["TTTU"] = "QUANLYTHANHTOANTAMUNG_DINHKEM", ["TTTUCT"] = "DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM", ["DNTT"] = "QUANLYDENGHITHANHTOAN_DINHKEM",
            ["DNTTCT"] = "DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM", ["CHUNGTU"] = "DM_QUANLYCHUNGTU_TEPDINHKEM", ["TAISAN"] = "THONGTINTAISAN_TEPDINHKEM",
            ["TAISANCG"] = "THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM", ["TAISANXL"] = "TAISAN_TAISANCANXULY_TEPDINHKEM", ["CHAMCONG"] = "CHAMCONG_DINHKEM",
            ["BAOCAOCT"] = "DM_BAOCAOCONGTAC_TEPDINHKEM", ["DEXUAT"] = "DM_DEXUATMUAHANG_DINHKEM", ["THONGBAO"] = "HETHONG_THONGBAO_TEPDINHKEM",
            ["KT"] = "KT_DINHKEM", ["KTHD"] = "KT_DINHKEM", ["KTLUONG"] = "KT_DINHKEM", ["DAUTHAU"] = "DUAN_DAUTHAU_TEP", ["KHO"] = "HT_TAILIEU",
            ["QDNS"] = "HR_QUYETDINH_NHANSU_DINHKEM", ["CCCD"] = "HR_HOSO_CCCD", ["LUONGCT"] = "HR_LUONG_TEPCHITRA"
        };
        private bool LaCeo => string.Equals(Nguoi, "ceo", StringComparison.OrdinalIgnoreCase);
        public object XoaVinhVien(TepGanRequest r)
        {
            if (!LaCeo) throw new UnauthorizedAccessException("Chỉ tài khoản CEO mới được huỷ tài liệu vĩnh viễn. Tài khoản khác xoá vào thùng rác như cũ.");
            var env = _ctx.HttpContext?.RequestServices.GetService(typeof(Microsoft.AspNetCore.Hosting.IWebHostEnvironment)) as Microsoft.AspNetCore.Hosting.IWebHostEnvironment;
            var dat = 0; var loi = new List<string>(); var tepFE = new List<string>();
            foreach (var tep in r.Tep ?? new())
            {
                var ten = string.IsNullOrWhiteSpace(tep.Ten) ? "Tệp" : tep.Ten!;
                try
                {
                    var duong = new List<string?>();
                    using (var cn = Mo())
                    using (var tx = cn.BeginTransaction())
                    {
                        List<Dictionary<string, object?>> C(string sql, params (string, object?)[] p)
                        {
                            using var cmd = new SqlCommand(sql, cn, tx) { CommandTimeout = 120 };
                            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
                            using var rd = cmd.ExecuteReader(); var l = new List<Dictionary<string, object?>>();
                            do { while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); l.Add(d); } } while (rd.NextResult());
                            return l;
                        }
                        bool CoBang(string b) => C("SELECT CASE WHEN OBJECT_ID(@b, 'U') IS NULL THEN 0 ELSE 1 END Co", ("@b", "dbo." + b)).First()["Co"] is int c && c == 1;
                        var coNhatKy = CoBang("HT_TEP_DAXOA"); var coLienKet = CoBang("HT_HOSO_LIENKET");
                        // 1) dòng Thùng rác là tệp đã bị xoá hẳn ở màn cũ (nhật ký HT_TEP_DAXOA): dòng gốc không còn, chỉ còn nhật ký + bản trong _ThungRac
                        var nk = tep.LienKetId != null && coNhatKy ? C("SELECT TepId, DuongDan FROM dbo.HT_TEP_DAXOA WHERE Id = @id", ("@id", tep.LienKetId)).FirstOrDefault() : null;
                        var tepId = tep.Id;
                        if (nk != null) { tepId = G(nk, "TepId") ?? tep.Id; duong.Add(S(nk, "DuongDan")); }
                        else
                        {
                            if (!NGUON_VIEW.TryGetValue(tep.Nguon ?? "", out var cands)) throw new Exception("nguồn này chưa huỷ được");
                            var v = C("SELECT TOP 1 Nguon, Url, KieuLuu FROM dbo.vw_HT_HOSO_TEP WHERE TepId = @id AND Nguon IN (SELECT value FROM STRING_SPLIT(@n, ','))",
                                      ("@id", tep.Id), ("@n", string.Join(",", cands))).FirstOrDefault() ?? throw new Exception("không tìm thấy tệp gốc (có thể đã huỷ)");
                            var ma = S(v, "Nguon") ?? "";
                            if (ma.Equals("BIEUMAU", StringComparison.OrdinalIgnoreCase)) throw new Exception("biểu mẫu nghiệp vụ là mẫu dùng chung — xoá ở Hồ sơ mẫu chung");
                            if (!NGUON_BANG.TryGetValue(ma, out var bang)) throw new Exception("nguồn " + ma + " chưa huỷ được");
                            if (S(v, "KieuLuu") == "DUONGDAN") duong.Add(S(v, "Url"));
                            if (bang == "HT_TAILIEU")   // Kho tài liệu: huỷ cả chuỗi phiên bản cũ (BanCuId)
                                C(@";WITH x AS (SELECT Id, BanCuId FROM dbo.HT_TAILIEU WHERE Id = @id
                                               UNION ALL SELECT t.Id, t.BanCuId FROM dbo.HT_TAILIEU t JOIN x ON t.Id = x.BanCuId)
                                    DELETE t FROM dbo.HT_TAILIEU t JOIN x ON x.Id = t.Id OPTION (MAXRECURSION 1000);", ("@id", tepId));
                            else C("DELETE FROM dbo.[" + bang + "] WHERE Id = @id;", ("@id", tepId));
                        }
                        // 2) xoá mọi dấu vết: nhật ký xoá của tệp, liên kết / chia sẻ / thùng rác, lượt xem + lời nhắc xem
                        if (coNhatKy)
                        {
                            duong.AddRange(C("SELECT DuongDan FROM dbo.HT_TEP_DAXOA WHERE TepId = @t OR Id = @lk", ("@t", tepId), ("@lk", tep.LienKetId)).Select(x => S(x, "DuongDan")));
                            C("DELETE FROM dbo.HT_TEP_DAXOA WHERE TepId = @t OR Id = @lk;", ("@t", tepId), ("@lk", tep.LienKetId));
                        }
                        if (coLienKet)
                            C(@"DECLARE @lk TABLE (Id uniqueidentifier PRIMARY KEY);
                                INSERT @lk SELECT Id FROM dbo.HT_HOSO_LIENKET WHERE TepId = @t;
                                DELETE n FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @lk k ON k.Id = n.CongViecId WHERE n.LoaiNhac = N'XEMTEP';
                                DELETE n FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @lk k ON n.NoiDung LIKE N'%""Khoa"":""NHACXEM|' + LOWER(CAST(k.Id AS nvarchar(36))) + N'|%' WHERE n.LoaiNhac = N'NHAC';
                                DELETE FROM dbo.HT_HOSO_LIENKET WHERE TepId = @t;", ("@t", tepId));
                        tx.Commit();
                    }
                    // 3) tệp vật lý — sau khi DB đã xoá xong
                    foreach (var d in duong.Distinct()) XoaTepVatLy(env?.WebRootPath, d, tepFE);
                    dat++;
                }
                catch (Exception ex) { loi.Add(ten + ": " + ex.Message); }
            }
            return new { Dat = dat, Loi = loi, TepFE = tepFE.Distinct().ToList() };
        }
        /// <summary>Xoá hẳn tệp vật lý ở chỗ cũ + bản trong _ThungRac (chỉ trong wwwroot của BE). Tệp ở wwwroot FE («uploads/…») trả về để FE xoá. Bỏ qua link ngoài / đường lạ.</summary>
        private static void XoaTepVatLy(string? goc, string? url, List<string> tepFE)
        {
            var u = (url ?? "").Trim().Replace('\\', '/').TrimStart('~').TrimStart('/');
            if (u.Length == 0 || u.Contains("://") || u.Contains("..")) return;
            if (u.StartsWith("uploads/", StringComparison.OrdinalIgnoreCase)) { tepFE.Add(u); return; }
            if (string.IsNullOrWhiteSpace(goc)) return;
            var goc0 = Path.GetFullPath(goc).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            var day = Path.GetFullPath(Path.Combine(goc0, u.Replace('/', Path.DirectorySeparatorChar)));
            if (!day.StartsWith(goc0, StringComparison.OrdinalIgnoreCase)) return;
            foreach (var f in new[] { day, MODELS.COMMON.TepThungRac.DuongThungRac(day) })
            {
                try { if (File.Exists(f)) File.Delete(f); } catch { }
                MODELS.COMMON.KhoTepDoc.XoaDau(f);   // 16/12/2026: tệp đã tối ưu (kho tệp thông minh) — khối do tiến trình tối ưu dọn khi không còn tham chiếu
            }
        }

        public object PhucHoi(Guid lienKetId)
        {
            if (!DacQuyen()) throw new UnauthorizedAccessException("Chỉ CEO hoặc người được CEO uỷ quyền mới phục hồi được.");
            // 06/12/2026: dòng nhật ký tệp xoá HẲN → chèn lại dòng gốc + trả tệp vật lý về chỗ cũ
            bool laXoaHan;
            try { laXoaHan = Doc("SELECT 1 X FROM dbo.HT_TEP_DAXOA WHERE Id = @id AND DaPhucHoi = 0", ("@id", lienKetId)).Count > 0; }
            catch (Exception ex) when (ChuaCoBang(ex)) { laXoaHan = false; }
            if (laXoaHan)
            {
                var k = Doc("EXEC dbo.sp_HT_TepDaXoa_PhucHoi @Id = @id, @Nguoi = @u", ("@id", lienKetId), ("@u", Nguoi)).FirstOrDefault();
                var env = _ctx.HttpContext?.RequestServices.GetService(typeof(Microsoft.AspNetCore.Hosting.IWebHostEnvironment)) as Microsoft.AspNetCore.Hosting.IWebHostEnvironment;
                var coTep = env != null && MODELS.COMMON.TepThungRac.TraLai(env.WebRootPath, S(k ?? new(), "DuongDan"));
                return new { SoDong = 1, CoTep = coTep };
            }
            var r = Doc("EXEC dbo.sp_HT_HoSoChung_BoLienKet @Id = @id, @NguoiXoa = @u, @QuanTri = 1", ("@id", lienKetId), ("@u", Nguoi)).FirstOrDefault();
            return new { SoDong = r == null ? 0 : Convert.ToInt32(r["SoDong"]) };
        }

        public (string TenFile, string LoaiFile, byte[] NoiDung)? Tai(string nguon, Guid id, Func<string, bool> xem)
        {
            Dictionary<string, object?>? r = null;
            var mau = LaMau(id); if (mau) xem = _ => true;   // hồ sơ mẫu đã công bố: ai cũng tải được
            switch ((nguon ?? "").ToUpperInvariant())
            {
                case "KHO":
                    r = Doc($@"SELECT f.TenFile, f.LoaiFile, f.NoiDung FROM dbo.HT_TAILIEU f JOIN dbo.HT_TAILIEU_THUMUC t ON t.Id = f.ThuMucId
                               WHERE f.Id = @id AND f.IsDeleted = 0 AND t.IsDeleted = 0 AND {DK_KHO}", PKho().Select(x => mau && x.Item1 == "@qt" ? ("@qt", (object?)1) : x).Append(("@id", (object?)id)).ToArray()).FirstOrDefault();
                    break;
                case "KTDK":
                    r = Doc("SELECT TenFile, LoaiFile, NoiDung, RefType FROM dbo.KT_DINHKEM WHERE Id = @id AND IsDeleted = 0", ("@id", id)).FirstOrDefault();
                    if (r != null && !LoaiKt(S(r, "RefType")).Quyen.Any(xem)) throw new UnauthorizedAccessException("Bạn không có quyền xem tệp này.");
                    break;
                case "QDNS":
                    if (!xem("thongtinnhansucontroller")) throw new UnauthorizedAccessException("Bạn không có quyền xem tệp này.");
                    r = Doc("SELECT TenFile, LoaiFile, NoiDung FROM dbo.HR_QUYETDINH_NHANSU_DINHKEM WHERE Id = @id AND IsDeleted = 0", ("@id", id)).FirstOrDefault();
                    break;
                case "CHITRA":
                    if (!Q_LUONG.Any(xem)) throw new UnauthorizedAccessException("Bạn không có quyền xem tệp này.");
                    r = Doc("SELECT TenFile, CAST(NULL AS nvarchar(200)) LoaiFile, NoiDung FROM dbo.HR_LUONG_TEPCHITRA WHERE Id = @id AND IsDeleted = 0 AND NoiDung IS NOT NULL", ("@id", id)).FirstOrDefault();
                    break;
                default: throw new Exception("Nguồn tệp không hợp lệ.");
            }
            if (r == null || r["NoiDung"] is not byte[] b) return null;
            var loai = S(r, "LoaiFile");
            if (string.IsNullOrWhiteSpace(loai)) loai = MoRong(S(r, "TenFile")) switch { ".pdf" => "application/pdf", ".png" => "image/png", ".jpg" or ".jpeg" => "image/jpeg", ".xlsx" => "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", ".docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document", _ => "application/octet-stream" };
            return (S(r, "TenFile") ?? "tep", loai!, b);
        }
    }
}
